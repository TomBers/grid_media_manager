# Borges in three cuts

Open [the comparison in Studio](http://localhost:4001/experiments/borges). Everything needed to watch is in `priv/experiments/borges`. No media service, model or Python installation is needed for playback. The films are independent of campaign records, publishing checks and the queue.

The [source passage](https://rationalgrid.ai/g/borges-and-infinity-9d9c28?node=12) asks how anyone can pick out reliable information in a library containing every possible book of a fixed format. The diaries are our thought experiment. The train, witness and typewriter are invented.

- **A · Who wrote tomorrow?** Start with a reader's eyes and a private memory. Let the viewer make a decision. The existence of a book with a perfect past tells you little about tomorrow when every continuation is on the shelf.
- **B · Truth by accident.** Start with a paradox. Give the viewer two ways of producing an identical true sentence. A witness can be mistaken, but a random typewriter would produce the same distribution of sentences whatever happened.
- **C · Original.** The unchanged export of Studio asset 899, included so the comparison works without the original database. Its cover photograph is by [jc Qi](https://www.pexels.com/photo/modern-library-bookshelves-perspective-37700271/).

Watch the openings muted, then play each once with sound. Ask viewers to recount the dilemma and say what evidence would change their answer. The cuts vary the writing, voice, footage, duration and cover together. A preference here cannot tell us which individual change caused it.

## Rebuilding the two experiments

Run from the project root on macOS with FFmpeg including libx264, uv and the system fonts listed in `picture.py`. The optional fetch step uses the project's Req client, checks SHA-256 digests and caches roughly 470 MB in ignored `tmp/film`. It needs no API key. Only source files and model weights are downloaded. Narration and editing run locally.

```sh
mix run --no-start experiments/borges/fetch.exs
uv run --no-project --python 3.12 --with kokoro-onnx==0.6.1 --with soundfile==0.14.0 --with pillow==13.0.0 --with numpy==2.5.5 python experiments/borges/voice.py
uv run --no-project --python 3.12 --with kokoro-onnx==0.6.1 --with soundfile==0.14.0 --with pillow==13.0.0 --with numpy==2.5.5 python experiments/borges/render.py
```

Edit `cuts.py` to change narration, in-points, caption breaks or pauses. The last cue is the unspoken sign-off. Run both Python commands after script edits. Pass `diary` or `proof` to the render command to replace only that cut, poster and transcript. The score in `score.py` is composed for these specific cuts. Check timing and levels again after editing.

The [Pexels manifest](../../priv/experiments/borges/sources.json) credits every clip, including 18972213 for train audio. Cut B uses [Grete Stern’s 1951 portrait](https://commons.wikimedia.org/wiki/File:Jorge_Luis_Borges_1951,_by_Grete_Stern.jpg) as a still. The narrators are Kokoro's bf_emma and bm_george. Neither voice represents Borges. Review media rights and platform disclosure requirements before any public use.
