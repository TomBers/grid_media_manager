defmodule GridMediaManager.Social.Performance do
  @moduledoc "Persists Buffer's reported metrics for posts created by this studio."

  import Ecto.Query
  alias GridMediaManager.Repo
  alias GridMediaManager.Campaigns.PostDraft
  alias GridMediaManager.Social.{Buffer, Platforms, PostMetric}

  def sync(opts \\ []) do
    buffer = Keyword.get(opts, :buffer, Buffer)

    with {:ok, snapshot} <- buffer.performance_snapshot(Platforms.ids(), []) do
      ingest(snapshot)
    end
  end

  def stale? do
    latest = latest_sync()
    is_nil(latest) or DateTime.diff(DateTime.utc_now(), latest, :hour) >= 6
  end

  def refresh_if_stale do
    if stale?() do
      sync()
    else
      {:ok, :current}
    end
  end

  def ingest(snapshot) do
    fetched_at = DateTime.truncate(snapshot.fetched_at, :second)

    Repo.transact(fn ->
      drafts =
        Repo.all(from d in PostDraft, where: not is_nil(d.external_post_id))
        |> Map.new(&{{&1.platform, &1.external_post_id}, &1})

      matched =
        for {platform, channel} <- snapshot.platforms,
            post <- channel.posts,
            post.status == "sent",
            draft = drafts[{platform, post.id}],
            not is_nil(draft),
            sent_at = datetime(post.sent_at),
            not is_nil(sent_at) do
          metrics = Map.new(post.metrics, &{&1.type, Map.take(&1, [:value, :unit, :name])})

          row = %{
            post_draft_id: draft.id,
            external_post_id: post.id,
            platform: platform,
            metrics: metrics,
            sent_at: sent_at,
            metrics_updated_at: datetime(post.metrics_updated_at),
            fetched_at: fetched_at
          }

          # A missing metric remains missing. Never add counters across refreshes.
          Repo.insert_all(PostMetric, [row],
            conflict_target: [:post_draft_id],
            on_conflict:
              {:replace,
               [:external_post_id, :metrics, :sent_at, :metrics_updated_at, :fetched_at]}
          )

          # Only an explicit sent response reconciles status. No media cleanup is triggered.
          Repo.update_all(
            from(d in PostDraft,
              where:
                d.id == ^draft.id and d.external_post_id == ^post.id and d.status == "scheduled"
            ),
            set: [status: "published", published_at: sent_at, error_message: nil]
          )

          draft.id
        end

      {:ok, %{matched: length(matched), fetched_at: fetched_at}}
    end)
  end

  def results(platform, opts \\ []) do
    now = Keyword.get(opts, :now, DateTime.utc_now())
    cutoff = DateTime.add(now, -72, :hour)
    since = DateTime.add(now, -90, :day)

    Repo.all(
      from m in PostMetric,
        where: m.platform == ^platform and m.sent_at <= ^cutoff and m.sent_at >= ^since,
        preload: [post_draft: [:campaign, :media_asset]],
        order_by: [desc: m.sent_at]
    )
    |> Enum.map(fn metric ->
      asset = metric.post_draft.media_asset
      duration = asset && asset.metadata["duration_seconds"]
      watch = value(metric, "averageTimeWatched")

      row = %{
        id: metric.id,
        campaign_id: metric.post_draft.campaign_id,
        source_grid_id:
          metric.post_draft.campaign.raw_payload["metadata"]["id"] ||
            metric.post_draft.campaign.slug,
        platform: platform,
        post_draft_id: metric.post_draft_id,
        post_age_hours: DateTime.diff(now, metric.sent_at, :hour),
        metric_age_hours:
          DateTime.diff(now, metric.metrics_updated_at || metric.fetched_at, :hour),
        title: metric.post_draft.campaign.title,
        hook: metric.post_draft.body |> String.split("\n") |> List.first(),
        sent_at: metric.sent_at,
        fetched_at: metric.fetched_at,
        metrics_updated_at: metric.metrics_updated_at,
        exposure: value(metric, "impressions") || value(metric, "views"),
        exposure_label:
          if(is_nil(value(metric, "impressions")), do: "views", else: "impressions"),
        clicks: value(metric, "clicks"),
        saves: value(metric, "saves"),
        shares: value(metric, "shares") || value(metric, "reposts"),
        comments: value(metric, "comments"),
        reactions: value(metric, "reactions"),
        watch_seconds: watch,
        duration_seconds: duration,
        watch_ratio:
          if(is_number(duration) and duration > 0 and is_number(watch),
            do: Float.round(watch / duration, 3)
          )
      }

      rate =
        if is_number(row.exposure) and row.exposure > 0 and measured?(row),
          do: Float.round(1000 * actions(row) / row.exposure, 2)

      Map.put(row, :actions_per_thousand, rate)
    end)
    |> Enum.sort_by(&{&1.actions_per_thousand || -1, &1.exposure || -1}, :desc)
  end

  @actions [:clicks, :saves, :shares, :comments]

  defp measured?(row), do: Enum.any?(@actions, &is_number(row[&1]))
  def actions(row), do: Enum.sum(for key <- @actions, is_number(row[key]), do: row[key])

  def latest_sync, do: Repo.one(from m in PostMetric, select: max(m.fetched_at))

  def editorial_feedback(opts \\ []) do
    Map.new(Platforms.ids(), fn platform ->
      {platform, summarise(results(platform, opts))}
    end)
  end

  def summarise(rows) do
    comparable = Enum.filter(rows, &is_number(&1.actions_per_thousand))
    strong = comparable |> Enum.filter(&(&1.actions_per_thousand > 0)) |> Enum.take(3)
    # An unreported or undistributed post cannot be a negative example.
    weaker =
      case List.last(strong) do
        nil ->
          []

        last ->
          comparable
          |> Enum.filter(&(&1.actions_per_thousand < last.actions_per_thousand))
          |> Enum.sort_by(&{&1.actions_per_thousand, -&1.exposure})
          |> Enum.take(3)
      end

    %{
      sample_size: length(rows),
      comparable_posts: length(comparable),
      zero_exposure: Enum.count(rows, &(&1.exposure == 0)),
      coverage:
        Map.new([:exposure, :watch_seconds, :watch_ratio | @actions], fn key ->
          {key, Enum.count(rows, &is_number(&1[key]))}
        end),
      note:
        "Cumulative observations at 72h–90d. Compare reported actions per 1,000 exposures within a channel only. Coverage counts measured posts. Small denominators are unstable. Watch ratio is mean seconds divided by runtime, not a completion rate.",
      examples: Enum.map(strong, &evidence_row/1),
      weaker_examples: Enum.map(weaker, &evidence_row/1),
      watch_examples:
        rows
        |> Enum.filter(
          &(is_number(&1.watch_ratio) and is_number(&1.exposure) and &1.exposure > 0)
        )
        |> Enum.sort_by(& &1.watch_ratio, :desc)
        |> Enum.take(3)
        |> Enum.map(&evidence_row/1)
    }
  end

  defp evidence_row(row) do
    Map.take(row, [
      :id,
      :campaign_id,
      :source_grid_id,
      :platform,
      :post_draft_id,
      :title,
      :hook,
      :sent_at,
      :post_age_hours,
      :fetched_at,
      :metrics_updated_at,
      :metric_age_hours,
      :exposure,
      :actions_per_thousand,
      :watch_seconds,
      :duration_seconds,
      :watch_ratio,
      :reactions,
      :clicks,
      :saves,
      :shares,
      :comments
    ])
  end

  defp value(metric, type) do
    case metric.metrics[type] do
      %{"value" => value} when is_number(value) and value >= 0 -> value
      _ -> nil
    end
  end

  defp datetime(%DateTime{} = value), do: DateTime.truncate(value, :second)

  defp datetime(value) when is_binary(value) do
    case DateTime.from_iso8601(value) do
      {:ok, value, _} -> DateTime.truncate(value, :second)
      _ -> nil
    end
  end

  defp datetime(_), do: nil
end
