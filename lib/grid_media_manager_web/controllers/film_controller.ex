defmodule GridMediaManagerWeb.FilmController do
  use GridMediaManagerWeb, :controller

  # Keep review copies outside the public static tree. Plug.Static handles byte ranges.
  @media [
    from: {:grid_media_manager, "priv/experiments/films"},
    cache_control_for_etags: "private, no-cache",
    cache_control_for_vsn_requests: "private, no-cache"
  ]
  plug Plug.Static,
       @media ++
         [
           at: "/experiments/borges/media",
           only: ~w(diary.mp4 proof.mp4 original.mp4 diary.jpg proof.jpg original.jpg)
         ]

  plug Plug.Static,
       @media ++
         [
           at: "/experiments/essays/media",
           only: ~w(waiter.mp4 waiter-cedar.mp4 proof.mp4 waiter.jpg proof.jpg)
         ]

  def media(conn, _params), do: send_resp(conn, 404, "Film unavailable")
end
