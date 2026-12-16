defmodule GridMediaManager.Promotion.StoryPackageTest do
  use ExUnit.Case, async: true

  alias GridMediaManager.Promotion.StoryPackage

  test "wraps every story with exactly one thumbnail cover and one canonical CTA" do
    content = [
      %{"kind" => "cover", "title" => "Old cover"},
      %{"kind" => "quote", "title" => "A useful question"},
      %{"kind" => "cta", "title" => "Old CTA"}
    ]

    slides = StoryPackage.build("Canonical title", content)

    assert [cover, card, cta] = slides

    assert cover == %{
             "kind" => "cover",
             "label" => "RationalGrid story",
             "title" => "Canonical title",
             "body" => ""
           }

    assert card["kind"] == "quote"
    assert cta["kind"] == "cta"
    assert cta["label"] == "RationalGrid"
    assert cta["design"] == "participation"
    assert cta["title"] == "Question it. Edit the grid."
    assert cta["body"] == "rationalgrid.ai"
  end
end
