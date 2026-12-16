# Philosophy in a minute

[Watch the video essays in Studio](http://localhost:4001/experiments/essays). This series continues the approach of the Borges B cut. The episodes use monochrome moving footage, bold captions with a lime accent, British English narration and an original score. Choose an opening frame that makes the dilemma personal. Let a change in the images or their meaning do part of the reasoning. Finish with a question the viewer can argue with.

**02 · Just a waiter?** The [RationalGrid discussion of Sartre’s waiter](https://rationalgrid.ai/g/in-being-and-nothingness-why-is-sartres-waiter-i-afdd57?node=2) distinguishes the facts of a situation from the possibilities still open to a person. Replay the same action with two invented inner monologues, then ask what the observer can actually know. The words about rent are imagined for this film.

**01 · Truth by accident.** See cut B below. The point of comparison is what makes a true statement good evidence.

## December release

The [December comparison](../../docs/december-2026-video-test.md) links to the six scheduled masters. The scripts and cut timings are in [december.py](december.py). Render them with the final command below by replacing `waiter` with `art bread memory ruins dinner letter`. The saved recordings let you rebuild without another speech request. The six receipts together imply about $0.067 for narration at the rates below.

To prepare a new release, set `source_slug` and `node` on the essay. Render and review the finished movie, including its first frame and disclosure. In Studio, prepare a fresh campaign video and matching captions for that answer. After saving the storyboard, use `GridMediaManager.Promotion.VideoEssay.attach(asset_id, name)` before approval or upload. The name is the file stem. The attachment verifies the master, records the source, transcript, duration and digest, and saves a copy under the artifact root. Review the resulting `/media-assets/ID/artifact.mp4` and follow the [publishing runbook](../../FUTURE_SESSION_GUIDANCE.md#operational-runbook-for-a-live-publishing-session). Rendering and attaching alone never schedule a post.

## Series voice

Use **Cedar on GPT-Realtime-2.1 mini** for new essays. The reference is the approved Sartre recording. Keep the warmth, low register, natural contemporary British English, quiet curiosity and short pauses. Read the whole script in one take at the original speed, with a gentle change of register for private thoughts. Aim for 37 seconds of narration, with a separate silent sign-off. Keep the AI narration disclosure visible.

The [request builder](narration.py) fixes the model, voice, audio format and shared instructions. The episode’s first and last words come from the script. Use the optional `direction` in [cuts.py](cuts.py) for its own pronunciations and emphases. Model performances can vary, so retain the approved FLAC and its JSON receipt together.

1. Add the new episode to `ESSAYS` and its cues to `CUTS`. Preview the exact request offline with `python3 experiments/films/narration.py EPISODE`.
2. For a new take, `python3 experiments/films/narration.py EPISODE --record` sends the script and instructions to OpenAI using the project's `OPENAI_API_KEY`. This is the only paid step. It checks the returned transcript, saves the performance and records usage. A matching take is reused. Archive the existing take, receipt and corresponding temporary PCM before deliberately replacing a take.
3. Set `shot_starts` in the episode’s `ESSAYS` entry to the start times in seconds of each spoken shot, beginning at zero. The continuous performance supplies the pauses. The last sign-off starts when the audio ends. Run `render.py EPISODE` in the environment below. Check the timing, words and mix against the script.

Replaying and rendering never contact OpenAI. A missing or changed recording stops the new essay render. The existing Borges archive keeps its original voices, and the Sartre comparison keeps George available alongside the approved take.

## Production costs

Both original Kokoro cuts used zero paid media API calls. [Pexels search is free](https://help.pexels.com/hc/en-us/articles/47677890260761-Is-the-Pexels-API-free-to-use). The renderer reads local clips, uses Kokoro for speech, synthesises music and effects, and builds the captions, posters and MP4 files with Pillow and FFmpeg. There is no per-render service charge. Editorial work, any assistant subscription or metered coding usage, storage, network and electricity are separate. These are individually scripted review copies. The estimates do not cover the application's automated campaign writing or scheduling.

## Comparing the Sartre narrators

In Studio, switch between OpenAI’s Cedar and Kokoro’s George under the Sartre video. The download follows the selected voice. Both files have the same 1,253 video frames and the same score. Both measure −16.1 LUFS integrated. Cedar was directed to read the script verbatim in a quietly amused, conversational British voice and to soften the two imagined thoughts. The final card is silent apart from the score.

One authorised `gpt-realtime-2.1-mini` request produced 32.25 seconds of audio. Its returned transcript matched the spoken script after ignoring punctuation, spaces and case. The [published rates](https://developers.openai.com/api/docs/models/gpt-realtime-2.1-mini) and the response’s usage counters give the following **estimate** for this take on 16 December 2026.

| Token category | Tokens | USD per million | Estimated USD |
| --- | ---: | ---: | ---: |
| Text input | 272 | 0.60 | 0.0001632 |
| Audio input, uncached | 32 | 10.00 | 0.0003200 |
| Audio input, cached | 128 | 0.30 | 0.0000384 |
| Text output, including reasoning | 255 | 2.40 | 0.0006120 |
| Audio output | 645 | 20.00 | 0.0129000 |
| **Total** | **1,332** | | **0.0140336** |

Only the spoken script and performance instructions were sent. The service reported audio input tokens even though the request contained only text. Replaying, switching and rebuilding from the saved performance make no further API calls.

## Borges in three cuts

Open [the comparison in Studio](http://localhost:4001/experiments/borges). Everything needed to watch is in `priv/experiments/films`. No media service, model or Python installation is needed for playback. The films are independent of campaign records, publishing checks and the queue.

The [source passage](https://rationalgrid.ai/g/borges-and-infinity-9d9c28?node=12) asks how anyone can pick out reliable information in a library containing every possible book of a fixed format. The diaries are our thought experiment. The train, witness and typewriter are invented.

- **A · Who wrote tomorrow?** Start with a reader's eyes and a private memory. Let the viewer make a decision. The existence of a book with a perfect past tells you little about tomorrow when every continuation is on the shelf.
- **B · Truth by accident.** Start with a paradox. Give the viewer two ways of producing an identical true sentence. A witness can be mistaken, but a random typewriter would produce the same distribution of sentences whatever happened.
- **C · Original.** The unchanged export of Studio asset 899, included so the comparison works without the original database. Its cover photograph is by [jc Qi](https://www.pexels.com/photo/modern-library-bookshelves-perspective-37700271/).

Watch the openings muted, then play each once with sound. Ask viewers to recount the dilemma and say what evidence would change their answer. The cuts vary the writing, voice, footage, duration and cover together. A preference here cannot tell us which individual change caused it.

## Rebuilding the films

Run from the project root on macOS with FFmpeg including libx264, uv and the system fonts listed in `picture.py`. The optional fetch step uses the project's Req client, checks SHA-256 digests and caches roughly 860 MB in ignored `tmp/film`. It needs no API key. Only source files and model weights are downloaded. Kokoro narration and editing run locally. The default Sartre mix uses the saved lossless performance.

```sh
mix run --no-start experiments/films/fetch.exs
uv run --no-project --python 3.12 --with kokoro-onnx==0.6.1 --with soundfile==0.14.0 --with pillow==13.0.0 --with numpy==2.5.5 python experiments/films/voice.py
uv run --no-project --python 3.12 --with kokoro-onnx==0.6.1 --with soundfile==0.14.0 --with pillow==13.0.0 --with numpy==2.5.5 python experiments/films/render.py --local
uv run --no-project --python 3.12 --with kokoro-onnx==0.6.1 --with soundfile==0.14.0 --with pillow==13.0.0 --with numpy==2.5.5 python experiments/films/render.py waiter
```

The `--local` option rebuilds only the original Kokoro comparisons. The Sartre master uses [the approved take’s edit marks](cedar.py) to match the original frames exactly. A different performance needs new marks. The original comparison MP4 is already included, so the last command alone can rebuild the approved mix.

The [Pexels manifest](../../priv/experiments/films/sources.json) credits every clip, including 18972213 for train audio. Cut B uses [Grete Stern’s 1951 portrait](https://commons.wikimedia.org/wiki/File:Jorge_Luis_Borges_1951,_by_Grete_Stern.jpg) as a still. The local narrators are Kokoro's bf_emma and bm_george. Neither voice represents Borges. Review media rights and platform disclosure requirements before any public use.
