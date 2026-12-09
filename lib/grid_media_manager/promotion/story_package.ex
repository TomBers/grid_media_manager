defmodule GridMediaManager.Promotion.StoryPackage do
  @moduledoc """
  Defines the single canonical frame sequence for visual stories.

  Stories normally start with a thumbnail-ready cover, contain one or more
  editorial cards, and end with the same conversion-focused CTA. The X
  destination contract uses a cover, one content card, and the CTA. Image
  carousels and videos render these sequences at their target dimensions.
  """

  def build(title, content_slides, opts \\ [])
      when is_binary(title) and is_list(content_slides) and is_list(opts) do
    cover = %{
      "kind" => "cover",
      "label" => Keyword.get(opts, :cover_label, "RationalGrid story"),
      "title" => compact_cover_title(title),
      "body" => Keyword.get(opts, :cover_body, "")
    }

    content_slides =
      Enum.reject(content_slides, &(Map.get(&1, "kind") in ["cover", "node_title", "cta"]))

    if Keyword.get(opts, :include_cover, true) do
      [cover | content_slides] ++ [cta_slide()]
    else
      content_slides ++ [cta_slide()]
    end
  end

  def cta_slide do
    %{
      "kind" => "cta",
      "design" => "participation",
      "label" => "RationalGrid",
      "title" => "Question it. Edit the grid.",
      "body" => "rationalgrid.ai"
    }
  end

  def participation_signoff?(%{metadata: %{"slides" => slides}}) when is_list(slides) do
    Enum.any?(slides, &match?(%{"kind" => "cta", "design" => "participation"}, &1))
  end

  def participation_signoff?(_asset), do: false

  def compact_cover_title(title) when is_binary(title) do
    String.trim(title)
  end
end
