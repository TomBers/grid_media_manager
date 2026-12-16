defmodule GridMediaManagerWeb.FilmLabLiveTest do
  use GridMediaManagerWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "the essay series pairs each film and caption with its own source", %{conn: conn} do
    {:ok, view, _} = live(conn, ~p"/experiments/essays")
    assert has_element?(view, "#original-comparison[href='/experiments/borges']")
    refute has_element?(view, "#film-diary")
    assert has_element?(view, "#source-6816195 a")
    assert has_element?(view, "#voice-cedar[aria-pressed='true'][data-src$='/waiter-cedar.mp4']")
    assert has_element?(view, "#voice-george[aria-pressed='false'][data-src$='/waiter.mp4']")
    assert has_element?(view, "#download-waiter[href$='/waiter-cedar.mp4']")

    assert conn
           |> put_req_header("range", "bytes=0-31")
           |> get(~p"/experiments/essays/media/waiter.mp4")
           |> response(206)
           |> byte_size() == 32

    for {id, node} <- [{"waiter", "2"}, {"proof", "12"}] do
      base = "/experiments/essays/media/#{id}"
      movie = if id == "waiter", do: base <> "-cedar.mp4", else: base <> ".mp4"
      assert has_element?(view, "#film-#{id}[src='#{movie}'][poster='#{base}.jpg']")
      assert has_element?(view, "#grid-#{id}[href$='?node=#{node}']")
      assert has_element?(view, "#caption-#{id} p", "?node=#{node}")
      assert has_element?(view, "#transcript-#{id} p", "Question it. Edit the grid.")
      assert conn |> get(base <> ".jpg") |> response(200) |> byte_size() > 0
      range = conn |> put_req_header("range", "bytes=0-31") |> get(movie)
      assert byte_size(response(range, 206)) == 32
    end

    assert conn |> get(~p"/experiments/essays/media/diary.mp4") |> response(404)
  end

  test "the two new cuts and original have posters, transcripts and downloadable media", %{
    conn: conn
  } do
    {:ok, view, _} = live(conn, ~p"/experiments/borges")

    for id <- ~w(diary proof original) do
      base = "/experiments/borges/media/#{id}"

      assert has_element?(
               view,
               "#film-#{id}[controls][playsinline][poster='#{base}.jpg'][src='#{base}.mp4']"
             )

      assert has_element?(view, "#download-#{id}[download][href='#{base}.mp4']")
      assert has_element?(view, "#transcript-#{id} p", "Question it. Edit the grid.")
      assert get(conn, base <> ".jpg") |> response(200) |> byte_size() > 0
      range = conn |> put_req_header("range", "bytes=0-31") |> get(base <> ".mp4")
      assert byte_size(response(range, 206)) == 32
      assert ["bytes 0-31/" <> _] = get_resp_header(range, "content-range")
      assert ["video/mp4"] = get_resp_header(range, "content-type")
    end

    assert has_element?(view, "#borges-grid[href$='?node=12']")

    for id <- ~w(diary proof) do
      assert has_element?(
               view,
               "#caption-#{id} p",
               "https://rationalgrid.ai/g/borges-and-infinity-9d9c28?node=12"
             )

      assert has_element?(view, "#copy-caption-#{id}[data-copy-text]")
    end

    refute has_element?(view, "#caption-original")
    assert has_element?(view, "#film-sources #source-18972213 a")
  end

  test "the review route does not expose source manifests", %{conn: conn} do
    assert conn |> get(~p"/experiments/borges/media/sources.json") |> response(404)
  end
end
