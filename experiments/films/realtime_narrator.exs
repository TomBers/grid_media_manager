defmodule RealtimeNarrator do
  @moduledoc "One audio response per connection. Accept only a complete reading of the submitted script."
  use WebSockex

  def record(%{"model" => model, "response" => response}) do
    [%{"content" => [%{"text" => script}]}] = response["input"]
    request = Jason.encode!(%{type: "response.create", response: response})
    state = %{owner: self(), request: request, script: script, audio: [], text: []}

    options = [
      extra_headers: [{"Authorization", "Bearer " <> System.fetch_env!("OPENAI_API_KEY")}],
      ssl_options: [
        verify: :verify_peer,
        cacerts: :public_key.cacerts_get(),
        server_name_indication: ~c"api.openai.com",
        customize_hostname_check: [match_fun: :public_key.pkix_verify_hostname_match_fun(:https)]
      ]
    ]

    url = "wss://api.openai.com/v1/realtime?model=" <> URI.encode_www_form(model)

    case WebSockex.start(url, __MODULE__, state, options) do
      {:ok, pid} ->
        ref = Process.monitor(pid)

        receive do
          {:narration, ^pid, result} ->
            Process.demonitor(ref, [:flush])
            result

          {:DOWN, ^ref, _, _, _} ->
            {:error, :disconnected}
        after
          55_000 ->
            Process.exit(pid, :kill)
            {:error, :timeout}
        end

      {:error, _} ->
        {:error, :connection_failed}
    end
  end

  @impl true
  def handle_frame({:text, body}, state) do
    case Jason.decode!(body) do
      %{"type" => "session.created"} ->
        {:reply, {:text, state.request}, state}

      %{"type" => "response.output_audio.delta", "delta" => data} ->
        {:ok, %{state | audio: [Base.decode64!(data) | state.audio]}}

      %{"type" => "response.output_audio_transcript.delta", "delta" => text} ->
        {:ok, %{state | text: [text | state.text]}}

      %{"type" => "response.done", "response" => response} ->
        audio = state.audio |> Enum.reverse() |> IO.iodata_to_binary()
        transcript = state.text |> Enum.reverse() |> IO.iodata_to_binary()

        result =
          cond do
            response["status"] != "completed" -> {:error, :incomplete}
            audio == "" or rem(byte_size(audio), 2) != 0 -> {:error, :invalid_audio}
            words(transcript) != words(state.script) -> {:error, :transcript_mismatch}
            true -> {:ok, audio, response["usage"]}
          end

        finish(state, result)

      %{"type" => "error", "error" => error} ->
        finish(state, {:error, error["code"]})

      _ ->
        {:ok, state}
    end
  end

  defp words(text) do
    text
    |> String.downcase()
    |> String.replace(~r/[’']/u, "")
    |> String.split(~r/[^\p{L}\p{N}]+/u, trim: true)
  end

  defp finish(state, result) do
    send(state.owner, {:narration, self(), result})
    {:close, state}
  end
end
