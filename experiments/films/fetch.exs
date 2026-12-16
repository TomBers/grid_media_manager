# Optional rebuild only. Verify the exact media and voice models used for these edits.
{:ok, _} = Application.ensure_all_started(:req)
work = "tmp/film"
File.mkdir_p!(work)

release = "https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0"

inputs = [
  {"borges.jpg",
   "https://upload.wikimedia.org/wikipedia/commons/c/cf/Jorge_Luis_Borges_1951%2C_by_Grete_Stern.jpg",
   "4cbac7022260e3feacf3bd4a5989b61739d6a091906e744a55af272cddda608d"},
  {"kokoro-v1.0.onnx", "#{release}/kokoro-v1.0.onnx",
   "7d5df8ecf7d4b1878015a32686053fd0eebe2bc377234608764cc0ef3636a6c5"},
  {"voices-v1.0.bin", "#{release}/voices-v1.0.bin",
   "bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d"}
]

sources = File.read!("priv/experiments/borges/sources.json") |> Jason.decode!()
clips = for {id, asset} <- sources, do: {"#{id}.mp4", asset["file"], asset["sha256"]}

for {name, url, expected} <- inputs ++ clips do
  path = Path.join(work, name)
  cached? = File.regular?(path)
  file = if cached?, do: path, else: path <> ".part"

  unless cached? do
    IO.puts("Fetching #{name}")

    %Req.Response{status: 200} =
      Req.get!(url, into: File.stream!(file), receive_timeout: 120_000, decode_body: false)
  end

  actual =
    file
    |> File.stream!(1_048_576)
    |> Enum.reduce(:crypto.hash_init(:sha256), fn chunk, hash ->
      :crypto.hash_update(hash, chunk)
    end)
    |> :crypto.hash_final()
    |> Base.encode16(case: :lower)

  if actual != expected, do: raise("Unexpected checksum for #{file}")
  unless cached?, do: File.rename!(file, path)
end

:ok
