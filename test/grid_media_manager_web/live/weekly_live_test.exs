defmodule GridMediaManagerWeb.WeeklyLiveTest do
  use GridMediaManagerWeb.ConnCase
  import Phoenix.LiveViewTest
  alias GridMediaManager.Weekly

  test "weekly desk starts and resumes one saved run", %{conn: conn} do
    {:ok, view, _} = live(conn, "/weekly")
    assert has_element?(view, "#weekly-run-form")
    attrs = Weekly.default_attrs() |> Map.new(fn {k, v} -> {k, to_string(v)} end)
    view |> form("#weekly-run-form", run: attrs) |> render_submit()
    [r] = Weekly.list()
    assert_redirect(view, "/weekly/#{r.id}")
    {:ok, view, _} = live(conn, "/weekly/#{r.id}")
    assert has_element?(view, "#weekly-status", "analysing")
    assert has_element?(view, "#weekly-evidence")
    refute has_element?(view, "#schedule-weekly-run")
  end

  test "review shows the saved caption with its link and the selected answer", %{conn: conn} do
    alias GridMediaManager.{Campaigns, Repo}
    alias GridMediaManager.Campaigns.PostDraft
    alias GridMediaManager.Weekly.Story

    {:ok, run} = Weekly.create(Weekly.default_attrs())
    url = "https://rationalgrid.ai/g/knowledge"

    {:ok, campaign} =
      Campaigns.import_payload(
        %{"metadata" => %{"title" => "Knowledge", "url" => url}},
        "knowledge"
      )

    draft =
      Repo.insert!(%PostDraft{
        campaign_id: campaign.id,
        platform: "x",
        angle: "visual",
        body: "Saved copy. #{url}?node=2&utm_source=x"
      })

    story =
      Repo.insert!(%Story{
        run_id: run.id,
        question: "How do we know?",
        rationale: "Test",
        position: 1,
        copy: %{"x" => "First version."},
        review: %{"draft_ids" => [draft.id], "destination_url" => url <> "?node=2"}
      })

    {:ok, view, _} = live(conn, "/weekly/#{run.id}")
    assert has_element?(view, "#weekly-caption-#{story.id}-x", draft.body)
    assert has_element?(view, "#weekly-destination-#{story.id}[href='#{url}?node=2']")
  end

  test "completed full-queue run shows no generation or schedule action", %{conn: conn} do
    {:ok, r} = Weekly.create(Weekly.default_attrs())
    Weekly.save(r, %{status: "completed"})
    {:ok, view, _} = live(conn, "/weekly/#{r.id}")
    assert has_element?(view, "#weekly-completed")
    refute has_element?(view, "#schedule-weekly-run")
    refute has_element?(view, "#render-weekly-media")
  end
end
