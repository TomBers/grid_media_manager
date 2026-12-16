defmodule GridMediaManager.Promotion.VideoEssay do
  @moduledoc """
  Binds an independently reviewed film to a fresh Studio video and its grid passage.
  The browser frames remain the storyboard. Only the pinned MP4 can be published.
  """

  alias GridMediaManager.{Campaigns, Repo}
  alias GridMediaManager.Campaigns.MediaAsset
  alias GridMediaManager.Promotion.{ArtifactStore, ShortVideo}
  alias GridMediaManager.Social.Templates

  def attach(asset_id, name) when is_binary(name) do
    asset = Campaigns.get_media_asset!(asset_id)
    campaign = Campaigns.get_campaign!(asset.campaign_id)
    dir = Application.app_dir(:grid_media_manager, "priv/experiments/films")

    with true <- Regex.match?(~r/\A[a-z0-9_-]+\z/, name),
         true <- asset.kind == "curated_carousel_video" and asset.mime_type == "video/mp4",
         true <- String.starts_with?(asset.url, "/client-assets/"),
         nil <- asset.metadata["video_essay"],
         nil <- asset.metadata["published_url"],
         true <- asset.metadata["published_urls"] in [nil, []],
         true <-
           Enum.all?(
             Campaigns.list_post_drafts_for_assets(campaign, [asset.id]),
             &(&1.status == "draft")
           ),
         {:ok, json} <- File.read(Path.join(dir, name <> ".json")),
         {:ok, film} <- Jason.decode(json),
         true <- valid_manifest?(film, asset),
         true <- film["source_slug"] == campaign.slug,
         true <-
           Templates.node_url(campaign.grid_url, film["node"]) == asset.metadata["caption_link"],
         {:ok, body} <- File.read(Path.join(dir, name <> ".mp4")),
         true <- digest(body) == film["sha256"],
         path = master_path(film["sha256"]),
         :ok <- File.mkdir_p(Path.dirname(path)),
         :ok <- File.write(path, body),
         :ok <- check_streams(path, film["seconds"]) do
      metadata =
        Map.merge(asset.metadata, %{
          "video_essay" => Map.put(film, "name", name),
          "duration_seconds" => film["seconds"]
        })

      asset |> MediaAsset.changeset(%{metadata: metadata}) |> Repo.update()
    else
      {:error, _} = error -> error
      _ -> {:error, :incompatible_video_essay}
    end
  end

  def verified_path(%MediaAsset{metadata: %{"video_essay" => film}} = asset) do
    with true <- valid_manifest?(film, asset),
         true <- asset.metadata["sha256"] in [nil, film["sha256"]],
         path = master_path(film["sha256"]),
         {:ok, bytes} <- File.read(path),
         true <- digest(bytes) == film["sha256"] do
      {:ok, path}
    else
      _ -> {:error, "The reviewed video essay is missing, changed or incompatible."}
    end
  end

  defp valid_manifest?(
         %{
           "source_slug" => slug,
           "node" => node,
           "sha256" => sha,
           "model" => "gpt-realtime-2.1-mini",
           "voice" => "cedar",
           "seconds" => seconds,
           "transcript" => lines
         },
         asset
       )
       when is_binary(slug) and is_binary(node) and is_binary(sha) and is_number(seconds) and
              seconds > 0 and seconds <= 45 and is_list(lines) and length(lines) >= 4 do
    asset.metadata["caption_link"] == "https://rationalgrid.ai/g/#{slug}?node=#{node}" and
      Regex.match?(~r/\A[0-9a-f]{64}\z/, sha) and
      List.last(lines) == "Question it. Edit the grid." and
      Enum.all?(lines, &(is_binary(&1) and ShortVideo.word_count(&1) in 1..25))
  end

  defp valid_manifest?(_, _), do: false

  defp master_path(sha), do: Path.join([ArtifactStore.root(), "essays", sha <> ".mp4"])
  defp digest(bytes), do: :crypto.hash(:sha256, bytes) |> Base.encode16(case: :lower)

  defp check_streams(path, seconds) do
    with bin when is_binary(bin) <- System.find_executable("ffprobe"),
         {json, 0} <-
           System.cmd(bin, [
             "-v",
             "error",
             "-show_entries",
             "stream=codec_name,width,height,duration",
             "-of",
             "json",
             path
           ]),
         {:ok,
          %{
            "streams" => [
              %{"codec_name" => "h264", "width" => 1080, "height" => 1920, "duration" => video},
              %{"codec_name" => "aac", "duration" => audio}
            ]
          }} <- Jason.decode(json),
         true <- Enum.all?([video, audio], &duration_matches?(&1, seconds)) do
      :ok
    else
      _ -> {:error, :invalid_essay_streams}
    end
  end

  defp duration_matches?(duration, seconds) when is_binary(duration) do
    case Float.parse(duration) do
      {n, ""} when n > 0 and n <= 45 -> abs(n - seconds) < 0.15
      _ -> false
    end
  end

  defp duration_matches?(_, _), do: false
end
