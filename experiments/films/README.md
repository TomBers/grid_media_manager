# Philosophy in a minute

[Watch the video essays in Studio](http://localhost:4001/experiments/essays). This series continues the approach of the Borges B cut. Both episodes use monochrome moving footage, bold captions with a lime accent, the same local British narrator and an original score. Choose an opening frame that makes the dilemma personal. Let a change in the images or their meaning do part of the reasoning. Finish with a question the viewer can argue with.

**02 · Just a waiter?** The [RationalGrid discussion of Sartre’s waiter](https://rationalgrid.ai/g/in-being-and-nothingness-why-is-sartres-waiter-i-afdd57?node=2) distinguishes the facts of a situation from the possibilities still open to a person. Replay the same action with two invented inner monologues, then ask what the observer can actually know. The words about rent are imagined for this film.

**01 · Truth by accident.** See cut B below. The point of comparison is what makes a true statement good evidence.

## Production costs

Both essays used zero paid media API calls. [Pexels search is free](https://help.pexels.com/hc/en-us/articles/47677890260761-Is-the-Pexels-API-free-to-use). The renderer reads local clips, uses Kokoro for speech, synthesises music and effects, and builds the captions, posters and MP4 files with Pillow and FFmpeg. There is no per-render service charge. Editorial work, any assistant subscription or metered coding usage, storage, network and electricity are separate. These are individually scripted review copies. The estimates do not cover the application's automated campaign writing or scheduling.

## Borges in three cuts

Open [the comparison in Studio](http://localhost:4001/experiments/borges). Everything needed to watch is in `priv/experiments/films`. No media service, model or Python installation is needed for playback. The films are independent of campaign records, publishing checks and the queue.

The [source passage](https://rationalgrid.ai/g/borges-and-infinity-9d9c28?node=12) asks how anyone can pick out reliable information in a library containing every possible book of a fixed format. The diaries are our thought experiment. The train, witness and typewriter are invented.

- **A · Who wrote tomorrow?** Start with a reader's eyes and a private memory. Let the viewer make a decision. The existence of a book with a perfect past tells you little about tomorrow when every continuation is on the shelf.
- **B · Truth by accident.** Start with a paradox. Give the viewer two ways of producing an identical true sentence. A witness can be mistaken, but a random typewriter would produce the same distribution of sentences whatever happened.
- **C · Original.** The unchanged export of Studio asset 899, included so the comparison works without the original database. Its cover photograph is by [jc Qi](https://www.pexels.com/photo/modern-library-bookshelves-perspective-37700271/).

Watch the openings muted, then play each once with sound. Ask viewers to recount the dilemma and say what evidence would change their answer. The cuts vary the writing, voice, footage, duration and cover together. A preference here cannot tell us which individual change caused it.

## Rebuilding the films

Run from the project root on macOS with FFmpeg including libx264, uv and the system fonts listed in `picture.py`. The optional fetch step uses the project's Req client, checks SHA-256 digests and caches roughly 530 MB in ignored `tmp/film`. It needs no API key. Only source files and model weights are downloaded. Narration and editing run locally.

```sh
mix run --no-start experiments/films/fetch.exs
uv run --no-project --python 3.12 --with kokoro-onnx==0.6.1 --with soundfile==0.14.0 --with pillow==13.0.0 --with numpy==2.5.5 python experiments/films/voice.py
uv run --no-project --python 3.12 --with kokoro-onnx==0.6.1 --with soundfile==0.14.0 --with pillow==13.0.0 --with numpy==2.5.5 python experiments/films/render.py
```

Edit `cuts.py` to change narration, in-points, caption breaks or pauses. The last cue is the unspoken sign-off. Run both Python commands after script edits. Pass `waiter`, `diary` or `proof` to the render command to replace only that cut, poster and transcript. The score in `score.py` is composed for these specific cuts. Check timing and levels again after editing.

The [Pexels manifest](../../priv/experiments/films/sources.json) credits every clip, including 18972213 for train audio. Cut B uses [Grete Stern’s 1951 portrait](https://commons.wikimedia.org/wiki/File:Jorge_Luis_Borges_1951,_by_Grete_Stern.jpg) as a still. The narrators are Kokoro's bf_emma and bm_george. Neither voice represents Borges. Review media rights and platform disclosure requirements before any public use.
