Code.require_file("../../experiments/films/realtime_narrator.exs", __DIR__)

defmodule GridMediaManager.RealtimeNarratorTest do
  use ExUnit.Case, async: true

  test "only accepts a complete verbatim reading, ignoring punctuation and case" do
    for {transcript, status, result} <- [
          {"It's 8.", "completed", {:ok, <<1, 2, 3, 4>>, %{"total_tokens" => 42}}},
          {"It's 9.", "completed", {:error, :transcript_mismatch}},
          {"It's 8.", "incomplete", {:error, :incomplete}}
        ] do
      state = %{owner: self(), script: "IT’S 8!", audio: [], text: []}

      state =
        Enum.reduce([<<1, 2>>, <<3, 4>>], state, fn chunk, state ->
          {:ok, next} =
            event(state, %{type: "response.output_audio.delta", delta: Base.encode64(chunk)})

          next
        end)

      {:ok, state} =
        event(state, %{type: "response.output_audio_transcript.delta", delta: transcript})

      assert {:close, _} =
               event(state, %{
                 type: "response.done",
                 response: %{status: status, usage: %{total_tokens: 42}}
               })

      assert_received {:narration, _, ^result}
    end
  end

  defp event(state, data), do: RealtimeNarrator.handle_frame({:text, Jason.encode!(data)}, state)
end
