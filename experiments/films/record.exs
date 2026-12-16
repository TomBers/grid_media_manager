# Invoked only by narration.py --record. Never retry a paid response automatically.
Code.require_file("realtime_narrator.exs", __DIR__)
{:ok, _} = Application.ensure_all_started(:websockex)
[path] = System.argv()
request = IO.read(:stdio, :eof) |> Jason.decode!()

case RealtimeNarrator.record(request) do
  {:ok, pcm, usage} ->
    File.write!(path, pcm, [:exclusive])
    File.write!(Path.rootname(path) <> ".usage.json", Jason.encode!(usage))

  {:error, reason} ->
    raise "Narration failed (#{inspect(reason)}). No take was accepted."
end
