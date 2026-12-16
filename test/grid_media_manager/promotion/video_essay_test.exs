defmodule GridMediaManager.Promotion.VideoEssayTest do
  use ExUnit.Case, async: false

  alias GridMediaManager.Campaigns.{Campaign, MediaAsset}
  alias GridMediaManager.Promotion.{ArtifactStore, AssetRenderer, CarouselVideo, ShortVideo}

  setup do
    bytes = :crypto.strong_rand_bytes(64)
    sha = :crypto.hash(:sha256, bytes) |> Base.encode16(case: :lower)
    path = Path.join([ArtifactStore.root(), "essays", sha <> ".mp4"])
    File.mkdir_p!(Path.dirname(path))
    File.write!(path, bytes)
    on_exit(fn -> File.rm(path) end)

    film = %{
      "source_slug" => "art",
      "node" => "5",
      "voice" => "cedar",
      "model" => "gpt-realtime-2.1-mini",
      "sha256" => sha,
      "seconds" => 27.7,
      "transcript" => [
        "Two critics disagree.",
        "One excludes the painting.",
        "Is it art?",
        "Question it. Edit the grid."
      ]
    }

    asset = %MediaAsset{
      mime_type: "video/mp4",
      kind: "curated_carousel_video",
      metadata: %{
        "video_essay" => film,
        "caption_link" => "https://rationalgrid.ai/g/art?node=5",
        "selected_slide_indexes" => [1, 2, 3]
      }
    }

    %{asset: asset, bytes: bytes, path: path}
  end

  test "preview and publication use the same reviewed bytes and duration", %{
    asset: asset,
    bytes: bytes,
    path: path
  } do
    assert :ok = ShortVideo.validate_asset(asset)
    assert {:ok, ^path} = CarouselVideo.render_artifacts(asset, [1, 2, 3])
    assert CarouselVideo.asset_duration_seconds(asset, [1, 2, 3]) == 27.7
    assert {:ok, [^bytes]} = AssetRenderer.render_all(%Campaign{}, asset)
  end

  test "a changed or missing master blocks publication without a slideshow fallback", %{
    asset: asset,
    path: path
  } do
    File.write!(path, "replacement")
    assert {:error, _} = ShortVideo.validate_asset(asset)
    assert {:error, _} = AssetRenderer.render_all(%Campaign{}, asset)
    File.rm!(path)
    assert {:error, _} = CarouselVideo.render_artifacts(asset, [1, 2, 3])
  end

  test "rejects a different destination, upload digest, voice, runtime or missing sign-off", %{
    asset: asset
  } do
    for invalid <- [
          put_in(asset.metadata["caption_link"], "https://rationalgrid.ai/g/art?node=6"),
          put_in(asset.metadata["sha256"], "unrelated-upload"),
          put_in(asset.metadata["video_essay"]["voice"], "different"),
          put_in(asset.metadata["video_essay"]["seconds"], 46),
          put_in(asset.metadata["video_essay"]["transcript"], ~w(one two three four))
        ] do
      assert {:error, _} = ShortVideo.validate_asset(invalid)
    end
  end
end
