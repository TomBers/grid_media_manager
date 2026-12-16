defmodule GridMediaManager.Weekly.Services do
  @moduledoc false
  import Ecto.Query
  alias GridMediaManager.Campaigns.Campaign
  alias GridMediaManager.{Automation, Campaigns, Repo}
  alias GridMediaManager.Automation.EditorialPlan

  alias GridMediaManager.RationalGrid.{
    MCP,
    Explorations,
    Accounts,
    GridIndex,
    ImportAdapter,
    Client,
    Slug
  }

  alias GridMediaManager.Social.{Buffer, Performance, Platforms, Templates, Tracking}
  alias GridMediaManager.Weekly.{Editor, Evidence, Validation, SourceSelector}
  alias GridMediaManager.Studio.VisualDirection

  def snapshot do
    with {:ok, queue} <- queue() do
      if Enum.all?(queue.platforms, fn {_, c} -> c.vacancies == 0 end) do
        {:ok,
         %{
           queue: queue,
           evidence: %{
             "note" => "Queues are full; no new generation or metrics refresh was needed."
           }
         }}
      else
        with %{status: "connected"} <-
               Accounts.connection() || {:error, :reauthorization_required},
             true <-
               GridMediaManager.Automation.LLMSelector.configured?() ||
                 {:error, :openai_not_configured},
             {:ok, _} <- Performance.refresh_if_stale() do
          {:ok, %{queue: queue, evidence: Evidence.snapshot()}}
        else
          %{status: _} -> {:error, :reauthorization_required}
          error -> error
        end
      end
    end
  end

  def queue(platforms \\ Platforms.ids()), do: Buffer.queue_snapshot(platforms)

  def library(theme, grids \\ GridIndex.list()) do
    imported = Repo.all(from c in Campaign, select: c.slug) |> MapSet.new()

    available =
      grids
      |> Enum.reject(&(MapSet.member?(imported, &1.slug) or &1.node_count in [0, 1]))

    Automation.discovery_sources(theme, available)
    |> Enum.map(&Map.take(&1, [:slug, :title, :tags, :node_count]))
  end

  def proposals(run) do
    sources =
      case Client.fetch_grid_index() do
        {:ok, [_ | _] = grids} -> library(run.theme, grids)
        _ -> library(run.theme)
      end

    previous = Enum.map(Explorations.list(), & &1.question)

    with {:ok, %{"stories" => stories} = result} <-
           Editor.proposals(run.story_count, run.theme, run.evidence, previous, sources) do
      slugs = for s <- stories, s["source_slug"] != "", do: s["source_slug"]
      allowed = MapSet.new(sources, & &1.slug)

      if Enum.uniq(slugs) == slugs and Enum.all?(slugs, &MapSet.member?(allowed, &1)),
        do: {:ok, result},
        else: {:error, :invalid_source_selection}
    end
  end

  def plan(run, story) do
    with {:ok, campaign} <- source_campaign(story) do
      Automation.plan_campaign(run.batch_id, campaign.id, story.position,
        topic: story.question,
        selector: SourceSelector,
        cover_search: false
      )
    end
  end

  defp source_campaign(%{review: %{"source_slug" => slug}} = story) do
    # A saved proposal is never permission to read a private library grid.
    with {:ok, true} <- public?(story),
         {:ok, %{"grid" => %{"id" => ^slug, "visibility" => "public", "url" => url}} = read} <-
           MCP.read_all(slug),
         true <- Client.trusted_url?(url),
         {:ok, ^slug} <- Slug.normalize(url),
         [_ | _] <- Validation.destination_ids(read["nodes"]) do
      case Campaigns.get_campaign_by_slug(slug) do
        nil -> Campaigns.import_payload(ImportAdapter.payload(read), slug)
        campaign -> {:ok, campaign}
      end
    else
      _ -> {:error, :library_source_unavailable}
    end
  end

  defp source_campaign(story), do: Explorations.create_campaign(story.exploration_id)

  def copy(run, story) do
    plan = Automation.get_plan(story.plan_id)

    with {:ok, copy} <-
           Editor.copy(plan, Campaigns.get_campaign!(plan.campaign_id), run.theme, story.error) do
      {:ok, Validation.normalise(copy)}
    end
  end

  def apply_copy(run, story) do
    plan = Automation.get_plan(story.plan_id)
    c = Campaigns.get_campaign!(plan.campaign_id)
    copy = story.copy

    ids = Validation.destination_ids(get_in(c.raw_payload, ["graph", "nodes"]) || [])
    # A saved pre-upgrade draft can resume with its first available answer.
    node = Map.get(copy, "destination_node_id", List.first(ids, ""))

    with :ok <- check_destination(c),
         [] <- Validation.copy_issues(copy, run.theme),
         true <- node in ids or (ids == [] and node == "") do
      cover = get_in(plan.selection_details, ["cover"])

      cover =
        if cover["status"] == "not_searched",
          do: search_cover(copy["cover_search_query"]),
          else: cover

      details =
        Map.merge(plan.selection_details, %{
          "video_script" => copy["video_script"],
          "cover" => cover,
          "weekly_copy_version" => 2,
          "destination_node_id" => node
        })

      {:ok, plan} =
        plan
        |> EditorialPlan.changeset(%{hook: copy["hook"], selection_details: details})
        |> Repo.update()

      result = Automation.generate_plan_package(plan.id)

      if result.errors != [] do
        {:error, :package_generation_failed}
      else
        with {:ok, details} <- apply_assets(c, result.assets, copy, node),
             {:ok, _} <-
               Automation.remember_plan_assets(
                 plan.id,
                 Enum.map(details.asset_ids, &Campaigns.get_media_asset!/1)
               ) do
          {:ok, details}
        end
      end
    else
      {:error, _} = error -> error
      false -> {:error, {:copy_issues, ["Select an available answer in this grid."]}}
      issues when is_list(issues) -> {:error, {:copy_issues, issues}}
    end
  end

  defp check_destination(campaign) do
    with true <- Client.trusted_url?(campaign.grid_url),
         {:ok, slug} when slug == campaign.slug <- Slug.normalize(campaign.grid_url) do
      :ok
    else
      _ -> {:error, :invalid_grid_url}
    end
  end

  defp apply_assets(c, assets, copy, node) do
    destination_url = Templates.node_url(c.grid_url, node)
    x = Enum.find(assets, &(&1.kind == "curated_carousel"))
    index = Enum.find_index(x.metadata["slides"], &(&1["kind"] not in ["cover", "cta"]))

    {:ok, x} =
      Campaigns.update_media_asset_slide(x, index + 1, %{
        "title" => copy["idea_card"],
        "body" => ""
      })

    slides =
      List.update_at(
        x.metadata["slides"],
        index,
        &Map.merge(&1, %{"kind" => "node_text", "label" => "The tension"})
      )

    x |> Ecto.Changeset.change(metadata: Map.put(x.metadata, "slides", slides)) |> Repo.update!()

    Enum.each(assets, fn a ->
      a = Campaigns.get_media_asset!(a.id)

      indexes =
        case a.kind do
          "long_form_post" ->
            [1, length(a.metadata["slides"])]

          "curated_carousel" ->
            [1, index + 1, length(a.metadata["slides"])]

          _ ->
            Campaigns.media_asset_slide_indexes(a)
        end

      a
      |> Ecto.Changeset.change(
        metadata:
          Map.merge(a.metadata, %{
            "selected_slide_indexes" => indexes,
            "caption_link" => destination_url
          })
      )
      |> Repo.update!()
    end)

    drafts = Campaigns.list_post_drafts_for_assets(c, Enum.map(assets, & &1.id))

    changes =
      for platform <- Platforms.ids() do
        asset = destination(assets, platform)
        draft = Enum.find(drafts, &(&1.platform == platform and &1.media_asset_id == asset.id))
        url = Tracking.url(destination_url, platform, c.id, "asset-#{asset.id}-#{draft.angle}")
        {draft, String.trim(copy[platform]) <> "\n\n" <> Templates.invitation(platform, url)}
      end

    if Enum.all?(changes, fn {d, body} -> Platforms.within_limit?(body, d.platform) end) do
      Repo.transaction(fn ->
        Enum.each(changes, fn {d, body} ->
          {:ok, _} = Campaigns.update_post_draft_body(d, body)
        end)

        %{
          destination_url: destination_url,
          asset_ids: Enum.map(assets, & &1.id),
          draft_ids: Enum.map(changes, fn {d, _} -> d.id end)
        }
      end)
    else
      {:error,
       {:copy_issues, ["A caption exceeds its platform allowance after adding the link."]}}
    end
  end

  defp search_cover(query) do
    case VisualDirection.search(query, per_page: 1, orientation: "portrait") do
      {:ok, [photo | _]} -> VisualDirection.cover("pexels", photo)
      _ -> %{"mode" => "text", "status" => "no_photo_available"}
    end
  end

  def destination(assets, p) do
    kind =
      cond do
        p in ["linkedin", "facebook"] -> "long_form_post"
        p == "x" -> "curated_carousel"
        true -> "curated_carousel_video"
      end

    Enum.find(assets, &(&1.kind == kind))
  end

  def assets(story), do: Enum.map(story.review["asset_ids"] || [], &Campaigns.get_media_asset!/1)

  def render_path(story, return_to) do
    p = Automation.get_plan(story.plan_id)
    ids = Enum.join(story.review["asset_ids"] || [], ",")

    "/campaigns/#{p.campaign_id}/render-assets?" <>
      URI.encode_query(%{assets: ids, asset: "all", step: "review", return_to: return_to})
  end

  def frames_ready?(story),
    do:
      Enum.all?(
        assets(story),
        &GridMediaManager.Promotion.ArtifactStore.ready?(
          &1,
          Campaigns.media_asset_slide_indexes(&1)
        )
      )

  def finish_media(story) do
    p = Automation.get_plan(story.plan_id)
    c = Campaigns.get_campaign!(p.campaign_id)

    Enum.reduce_while(assets(story), :ok, fn a, :ok ->
      with :ok <- GridMediaManager.Promotion.ShortVideo.validate_asset(a),
           {:ok, _} <- GridMediaManager.Automation.BrowserRenderer.render(c, a, []),
           {:ok, _} <- Campaigns.publish_media_assets(c, Campaigns.get_media_asset!(a.id)) do
        {:cont, :ok}
      else
        _ -> {:halt, {:error, :media_not_ready}}
      end
    end)
  end

  def public?(%{review: %{"source_slug" => slug}}), do: public_grid?(slug)

  def public?(story) do
    e = Explorations.get!(story.exploration_id)
    public_grid?(e.result["grid"]["id"])
  end

  defp public_grid?(grid_id) do
    case MCP.read_public_grid(grid_id) do
      {:ok, %{"grid" => %{"id" => ^grid_id, "visibility" => "public"}}} ->
        {:ok, true}

      {:error, reason} when reason in [:transport_unavailable, :invalid_tool_response] ->
        {:error, :publication_check_unavailable}

      _ ->
        {:ok, false}
    end
  end

  def drafts(story), do: Enum.map(story.review["draft_ids"] || [], &Campaigns.get_post_draft!/1)

  def media_fingerprint(story) do
    assets(story)
    |> Enum.map(fn a ->
      {a.id,
       Map.take(
         a.metadata,
         ~w(slides selected_slide_indexes render_signature published_urls sha256s)
       )}
    end)
    |> Validation.hash()
  end

  def send(delivery),
    do: Campaigns.schedule_post_draft(delivery.post_draft_id, delivery.scheduled_for)

  def restore(delivery, post) do
    d = Campaigns.get_post_draft!(delivery.post_draft_id)

    Campaigns.update_post_draft(d, %{
      status: "scheduled",
      external_post_id: post.id,
      scheduled_for: delivery.scheduled_for,
      error_message: nil
    })
  end
end
