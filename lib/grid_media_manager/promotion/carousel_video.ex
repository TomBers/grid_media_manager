defmodule GridMediaManager.Promotion.CarouselVideo do
  @moduledoc """
  Packages finished browser-rendered PNG frames and the RationalGrid theme into an H.264 MP4.

  This module does not lay out text or draw visuals. Its only media operation is
  transcoding the exact frames saved by the client canvas with a looped, faded soundtrack.
  """

  require Logger

  alias GridMediaManager.Campaigns.Campaign
  alias GridMediaManager.Campaigns.MediaAsset
  alias GridMediaManager.Promotion.ArtifactStore
  alias GridMediaManager.Promotion.StoryPackage
  alias GridMediaManager.Social.Platforms

  @width 1080
  @height 1920
  @minimum_frame_seconds 3.0
  @maximum_frame_seconds 14.0
  @words_per_second 3.0
  @reading_buffer_seconds 0.75
  @frame_rate 30
  @render_timeout 300_000
  @render_timeout_per_second 5_000
  @cache_version 30
  @video_design "editorial"
  @style "editorial_dark"

  def available?, do: is_binary(ffmpeg_path())

  def style, do: @style

  def editorial?(%{mime_type: "video/mp4", metadata: %{"video_design" => @video_design}}),
    do: true

  def editorial?(_asset), do: false

  def curated_asset_attr(%Campaign{} = campaign, token, slides, opts \\ [])
      when is_list(slides) and is_list(opts) do
    token = "#{token}-#{@video_design}"
    slides = Enum.map(slides, &video_slide/1)
    selection = Keyword.get(opts, :selected_slide_indexes)
    indexes = selected_slide_indexes(slides, selection)

    metadata =
      slides
      |> video_metadata()
      |> Map.put("video_design", @video_design)
      |> Map.put("selected_slide_indexes", indexes)
      |> Map.put("duration_seconds", slides |> slide_durations(indexes) |> duration_seconds())

    %{
      title: "#{campaign.title} · Story Short",
      kind: "curated_carousel_video",
      url: identity_url(campaign, "story", token, @style),
      mime_type: "video/mp4",
      text: campaign.title,
      node_id: nil,
      highlight_id: nil,
      recommended_platforms: Platforms.video_ids(),
      style: @style,
      source_type: "curated_carousel_video",
      source_id: token,
      metadata: metadata
    }
  end

  defp video_slide(%{"kind" => "cta"}), do: StoryPackage.cta_slide()

  defp video_slide(slide), do: slide

  def duration_seconds(durations) when is_list(durations) and durations != [] do
    durations |> Enum.sum() |> Float.round(2)
  end

  def duration_seconds(_value), do: 0.0

  @doc """
  Gives a slide enough screen time for its visible text to be read comfortably.

  Durations grow with the word count and are bounded so very short slides do not
  flash past while unusually long slides cannot make a video unreasonably long.
  """
  def slide_duration(slide) when is_map(slide) do
    kind = value(slide, "kind")

    visible_values =
      if kind in ["quote", "highlight"] do
        [value(slide, "label"), value(slide, "title")]
      else
        [value(slide, "label"), value(slide, "title"), value(slide, "body")]
      end

    word_count =
      visible_values
      |> Enum.filter(&is_binary/1)
      |> Enum.join(" ")
      |> String.split(~r/\s+/u, trim: true)
      |> length()

    (@reading_buffer_seconds + word_count / @words_per_second)
    |> max(@minimum_frame_seconds)
    |> min(@maximum_frame_seconds)
    |> Float.round(2)
  end

  def slide_duration(_slide), do: @minimum_frame_seconds

  def slide_durations(slides) when is_list(slides), do: Enum.map(slides, &slide_duration/1)

  def slide_durations(slides, indexes) when is_list(slides) and is_list(indexes) do
    Enum.map(indexes, fn index ->
      slides
      |> Enum.at(index - 1)
      |> slide_duration()
    end)
  end

  def asset_duration_seconds(
        %MediaAsset{metadata: %{"video_essay" => %{"seconds" => seconds}}},
        _indexes
      ),
      do: seconds

  def asset_duration_seconds(%MediaAsset{metadata: metadata}, indexes) when is_list(indexes) do
    (metadata || %{})
    |> Map.get("slides", [])
    |> slide_durations(indexes)
    |> duration_seconds()
  end

  @doc """
  Encodes finished client artifacts without changing their visual content.
  """
  def render_artifacts(%MediaAsset{metadata: %{"video_essay" => _}} = asset, _indexes),
    do: GridMediaManager.Promotion.VideoEssay.verified_path(asset)

  def render_artifacts(%MediaAsset{} = asset, indexes) when is_list(indexes) and indexes != [] do
    artifacts = Enum.map(indexes, &ArtifactStore.artifact(asset, &1))

    with true <- Enum.all?(artifacts, &valid_artifact?/1),
         ffmpeg when is_binary(ffmpeg) <- ffmpeg_path(),
         {:ok, cache_dir} <- ensure_cache_dir(),
         {:ok, soundtrack} <- theme_soundtrack() do
      durations = asset_frame_durations(asset, indexes)

      output_path =
        Path.join(cache_dir, cache_filename(asset, indexes, artifacts, durations, soundtrack))

      if valid_video_file?(output_path) do
        {:ok, output_path}
      else
        encode_frames(ffmpeg, durations, cache_dir, output_path, soundtrack, fn position ->
          artifacts
          |> Enum.at(position - 1)
          |> Map.fetch!("path")
          |> File.read!()
        end)
      end
    else
      false -> {:error, :artifact_not_ready}
      nil -> {:error, :ffmpeg_not_found}
      {:error, reason} -> {:error, reason}
    end
  end

  def render_artifacts(%MediaAsset{}, _indexes), do: {:error, :artifact_not_ready}

  defp video_metadata(slides) do
    frame_durations = slide_durations(slides)

    %{
      "format" => "short_video",
      "width" => @width,
      "height" => @height,
      "slide_count" => length(slides),
      "duration_seconds" => duration_seconds(frame_durations),
      "frame_durations" => frame_durations,
      "slides" => slides
    }
  end

  defp identity_url(%Campaign{id: campaign_id}, kind, source_id, style) do
    source_id = URI.encode(to_string(source_id), &URI.char_unreserved?/1)
    query = URI.encode_query(%{style: style})
    "/client-assets/campaigns/#{campaign_id}/videos/#{kind}/#{source_id}?#{query}"
  end

  defp selected_slide_indexes(slides, nil), do: Enum.to_list(1..length(slides))

  defp selected_slide_indexes(slides, selection) when is_list(selection) do
    last_index = length(slides)

    selection
    |> Enum.filter(&is_integer/1)
    |> Enum.uniq()
    |> Enum.filter(&(&1 >= 1 and &1 < last_index))
    |> then(&(&1 ++ [last_index]))
  end

  defp encode_frames(ffmpeg, durations, cache_dir, output_path, soundtrack, frame_fun) do
    work_dir = Path.join(cache_dir, "work-#{System.unique_integer([:positive, :monotonic])}")

    with :ok <- File.mkdir_p(work_dir) do
      try do
        slide_paths = write_frames!(length(durations), frame_fun, work_dir)
        manifest_path = write_concat_manifest!(slide_paths, durations, work_dir)
        temporary_output = Path.join(work_dir, "artifact.mp4")
        args = ffmpeg_args(manifest_path, temporary_output, durations, soundtrack.path)

        case run_ffmpeg(ffmpeg, args, duration_seconds(durations)) do
          {:ok, _output} ->
            with true <- valid_video_file?(temporary_output),
                 :ok <- move_video(temporary_output, output_path) do
              {:ok, output_path}
            else
              false -> {:error, :empty_video}
              {:error, reason} -> {:error, reason}
            end

          {:error, reason, output} ->
            Logger.warning(
              "Client artifact video encoding failed: #{String.slice(output, 0, 1_000)}"
            )

            {:error, reason}
        end
      rescue
        error ->
          Logger.warning("Client artifact video encoding failed: #{Exception.message(error)}")
          {:error, :encoding_failed}
      after
        File.rm_rf(work_dir)
      end
    end
  end

  defp write_frames!(frame_count, frame_fun, work_dir) do
    Enum.map(1..frame_count, fn index ->
      path = Path.join(work_dir, "slide-#{index}.png")
      File.write!(path, frame_fun.(index))
      path
    end)
  end

  defp write_concat_manifest!(slide_paths, durations, work_dir) do
    manifest_path = Path.join(work_dir, "slides.concat.txt")

    entries =
      Enum.zip(slide_paths, durations)
      |> Enum.map_join("\n", fn {path, duration} ->
        "file '#{escape_concat_path(path)}'\nduration #{decimal(duration)}"
      end)

    contents = entries <> "\nfile '#{escape_concat_path(List.last(slide_paths))}'\n"
    File.write!(manifest_path, contents)
    manifest_path
  end

  defp escape_concat_path(path), do: String.replace(path, "'", "'\\''")

  defp ffmpeg_args(manifest_path, output_path, durations, soundtrack_path) do
    duration = duration_seconds(durations)

    [
      "-y",
      "-hide_banner",
      "-loglevel",
      "error",
      "-f",
      "concat",
      "-safe",
      "0",
      "-i",
      manifest_path,
      "-stream_loop",
      "-1",
      "-i",
      soundtrack_path,
      "-vf",
      video_filter(),
      "-map",
      "0:v:0",
      "-map",
      "1:a:0",
      "-af",
      audio_filter(duration),
      "-c:a",
      "aac",
      "-b:a",
      "128k",
      "-ar",
      "48000",
      "-ac",
      "2",
      "-c:v",
      "libx264",
      "-preset",
      "veryfast",
      "-crf",
      "20",
      "-pix_fmt",
      "yuv420p",
      "-r",
      Integer.to_string(@frame_rate),
      "-t",
      decimal(duration),
      "-movflags",
      "+faststart",
      "-f",
      "mp4",
      output_path
    ]
  end

  defp video_filter do
    "scale=#{@width}:#{@height}:force_original_aspect_ratio=decrease," <>
      "pad=#{@width}:#{@height}:(ow-iw)/2:(oh-ih)/2," <>
      "setsar=1,format=yuv420p,fps=#{@frame_rate}"
  end

  defp audio_filter(duration) do
    fade_out_start = max(duration - 1.5, 0.0)

    "asetpts=PTS-STARTPTS,volume=0.65,afade=t=in:st=0:d=0.35," <>
      "afade=t=out:st=#{decimal(fade_out_start)}:d=1.5"
  end

  defp theme_soundtrack do
    path = Application.app_dir(:grid_media_manager, "priv/static/sounds/rationalgrid_theme.mp4")

    case File.read(path) do
      {:ok, bytes} -> {:ok, %{path: path, sha256: :crypto.hash(:sha256, bytes)}}
      {:error, reason} -> {:error, {:soundtrack_unavailable, reason}}
    end
  end

  defp run_ffmpeg(executable, args, expected_duration) do
    task = Task.async(fn -> System.cmd(executable, args, stderr_to_stdout: true) end)
    timeout = ffmpeg_timeout(expected_duration)

    case Task.yield(task, timeout) do
      {:ok, {output, 0}} ->
        {:ok, output}

      {:ok, {output, status}} ->
        {:error, {:ffmpeg_exit, status}, output}

      {:exit, reason} ->
        {:error, {:ffmpeg_exit, reason}, inspect(reason)}

      nil ->
        Task.shutdown(task, :brutal_kill)
        {:error, :timeout, "FFmpeg exceeded #{timeout}ms"}
    end
  end

  defp move_video(source, destination) do
    case File.rename(source, destination) do
      :ok ->
        :ok

      {:error, :eexist} ->
        if(valid_video_file?(destination), do: :ok, else: {:error, :cache_write_failed})

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp asset_frame_durations(%MediaAsset{metadata: metadata}, indexes) do
    (metadata || %{})
    |> Map.get("slides", [])
    |> slide_durations(indexes)
  end

  defp cache_filename(asset, indexes, artifacts, durations, soundtrack) do
    signature = Enum.map(artifacts, &Map.take(&1, ["sha256", "byte_size"]))

    digest =
      {@cache_version, asset.id, indexes, signature, durations, video_filter(), soundtrack.sha256,
       audio_filter(duration_seconds(durations))}
      |> :erlang.term_to_binary()
      |> then(&:crypto.hash(:sha256, &1))
      |> Base.url_encode64(padding: false)

    "client-#{digest}.mp4"
  end

  defp valid_artifact?(%{"path" => path}) when is_binary(path), do: File.regular?(path)
  defp valid_artifact?(_artifact), do: false

  defp ensure_cache_dir do
    cache_dir = Path.join(System.tmp_dir!(), "grid_media_manager/client_videos")

    case File.mkdir_p(cache_dir),
      do: (
        :ok -> {:ok, cache_dir}
        {:error, reason} -> {:error, reason}
      )
  end

  defp valid_video_file?(path) do
    case File.stat(path) do
      {:ok, %{type: :regular, size: size}} when size > 0 -> true
      _result -> false
    end
  end

  defp ffmpeg_timeout(expected_duration) do
    case Application.get_env(:grid_media_manager, :ffmpeg_render_timeout) do
      :infinity ->
        :infinity

      timeout when is_integer(timeout) and timeout > 0 ->
        timeout

      _value ->
        max(@render_timeout, trunc(max(expected_duration, 1.0) * @render_timeout_per_second))
    end
  end

  defp ffmpeg_path do
    Application.get_env(:grid_media_manager, :ffmpeg_path) || System.find_executable("ffmpeg")
  end

  defp decimal(value) when is_float(value), do: :erlang.float_to_binary(value, decimals: 2)

  defp value(map, key), do: Map.get(map, key) || Map.get(map, String.to_existing_atom(key))
end
