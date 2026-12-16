defmodule GridMediaManager.Weekly.Evidence do
  @moduledoc "Channel-specific observations, with explicit age and sample-size limitations."
  alias GridMediaManager.Social.{Performance, Platforms}

  @defaults %{
    "x" => ["19:00"],
    "linkedin" => ["15:30"],
    "facebook" => ["09:00"],
    "instagram" => ["15:30"],
    "tiktok" => ["18:00"],
    "youtube" => ["16:00"]
  }
  def defaults, do: @defaults

  def snapshot do
    Map.new(Platforms.ids(), fn platform ->
      rows = Performance.results(platform)

      bins =
        rows
        |> Enum.group_by(&div(&1.sent_at.hour, 3))
        |> Enum.map(fn {bin, rs} ->
          measured = Enum.filter(rs, &is_number(&1.actions_per_thousand))

          %{
            utc_start_hour: bin * 3,
            sample_size: length(rs),
            median_exposure: median(Enum.map(measured, & &1.exposure)),
            measured_posts: length(measured),
            engaged_posts: Enum.count(measured, &(&1.actions_per_thousand > 0)),
            actions: Enum.sum(Enum.map(measured, &Performance.actions/1)),
            median_post_age_hours: median(Enum.map(rs, & &1.post_age_hours)),
            median_metric_age_hours: median(Enum.map(rs, & &1.metric_age_hours))
          }
        end)
        |> Enum.sort_by(& &1.utc_start_hour)

      {platform, Map.put(Performance.summarise(rows), :time_bins, bins)}
    end)
  end

  # Prefer an observed window only when it has at least five measured posts and repeat engagement.
  def windows(evidence) do
    Map.new(@defaults, fn {platform, [default]} ->
      data = evidence[platform] || %{}
      bins = data["time_bins"] || data[:time_bins] || []

      eligible =
        Enum.filter(bins, fn b ->
          field(b, :measured_posts) >= 5 and field(b, :engaged_posts) >= 2
        end)

      time =
        case Enum.max_by(
               eligible,
               fn b -> field(b, :engaged_posts) / field(b, :measured_posts) end,
               fn ->
                 nil
               end
             ) do
          nil ->
            default

          best ->
            hour = field(best, :utc_start_hour) + 1
            String.pad_leading(to_string(hour), 2, "0") <> ":00"
        end

      {platform, [time]}
    end)
  end

  defp field(b, key), do: Map.get(b, key, Map.get(b, Atom.to_string(key), 0))
  defp median([]), do: nil

  defp median(values) do
    sorted = Enum.sort(values)
    n = length(sorted)

    if rem(n, 2) == 1,
      do: Enum.at(sorted, div(n, 2)),
      else: (Enum.at(sorted, div(n, 2) - 1) + Enum.at(sorted, div(n, 2))) / 2
  end
end
