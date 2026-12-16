defmodule GridMediaManagerWeb.FilmController do
  use GridMediaManagerWeb, :controller

  # Keep review copies outside the public static tree. Plug.Static handles byte ranges.
  plug Plug.Static,
    at: "/experiments/borges/media",
    from: {:grid_media_manager, "priv/experiments/borges"},
    only: ~w(diary.mp4 proof.mp4 original.mp4 diary.jpg proof.jpg original.jpg),
    cache_control_for_etags: "private, no-cache",
    cache_control_for_vsn_requests: "private, no-cache"

  def media(conn, _params), do: send_resp(conn, 404, "Film unavailable")
end
