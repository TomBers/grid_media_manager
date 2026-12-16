"""Offline experiment. Render selected cuts from local sources, never touch the queue."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from hashlib import sha256
import json
import subprocess
import sys
import numpy as np
import soundfile as sf
from cuts import CUTS, ESSAYS, LOCAL_VOICES
from narration import RATE, recording
from voice import WORK, take
from picture import matte, caption, make_poster

OUT = Path("priv/experiments/films")
FPS = 30


def ff(*args):
    subprocess.run(["ffmpeg", "-nostdin", "-y", "-v", "error", *map(str, args)], check=True)


def cues_for(cut, performance=None):
    lines = CUTS[cut]
    if performance:
        # Edit the picture around one continuous reading. Preserve the natural
        # pauses and relative levels of the narrator throughout the essay.
        info = sf.info(performance)
        starts = ESSAYS[cut].get("shot_starts", [])
        if info.samplerate != RATE or info.channels != 1:
            raise ValueError("Expected 24 kHz mono narration")
        if len(starts) != len(lines) - 1 or starts[0] != 0:
            raise ValueError("Set shot_starts in seconds for each spoken cue, beginning at zero")
        edges = [round(t * FPS) for t in starts] + [int(np.ceil(info.duration * FPS))]
        if any(b <= a for a, b in zip(edges, edges[1:])):
            raise ValueError("Shot starts must increase and fall within the recording")
    timeline = []
    frame = 0
    for i, (source, offset, text, pause) in enumerate(lines):
        end = i == len(lines) - 1
        samples = None
        if performance and not end:
            count = edges[i+1] - edges[i]
            length = count / FPS
        else:
            samples = None if end else take(LOCAL_VOICES[cut], text)
            length = sf.info(samples).duration if samples else 0
            count = round((length + pause) * FPS)
        parts = text.split("~")
        weights = [max(10, len(part)) for part in parts]
        starts = [length * sum(weights[:j]) / sum(weights) for j in range(len(parts))]
        timeline.append(dict(cut=cut, source=source, offset=offset, end=end, start=frame,
                             samples=samples, count=count, parts=parts, starts=starts))
        frame += count
    if frame > 45 * FPS:
        raise ValueError("Film exceeds 45 seconds including the sign-off")
    return timeline


def shot(cue):
    cut, src = cue["cut"], cue["source"]
    base = WORK / f'{cut}-{cue["start"]}'
    movie = WORK / f"{src}.mp4"
    if src == "borges":
        movie = WORK / "borges.jpg"
    # Include the renderer and art direction in the cache key.
    key = sha256(str((cue, movie.stat().st_mtime_ns)).encode())
    key.update(str(ESSAYS.get(cut)).encode())
    for path in [Path(__file__), Path(__file__).with_name("picture.py")]:
        key.update(path.read_bytes())
    target = base.with_suffix("." + key.hexdigest()[:12] + ".mp4")
    if target.exists():
        return target
    args = (["-loop", "1", "-framerate", FPS] if src == "borges" else ["-ss", cue["offset"]])
    args += ["-i", movie]
    layer = base.with_suffix(".png")
    matte(cut, cue["end"]).save(layer)
    args += ["-i", layer]
    grade = ("eq=contrast=1.05:saturation=0.86,colorbalance=rs=.025:bs=.028:rh=.045:bh=-.03"
             if cut == "diary" else "hue=s=0,eq=contrast=1.10:brightness=-0.015")
    graph = [f"[0:v]setpts=PTS-STARTPTS,fps={FPS},scale=1080:1920:force_original_aspect_ratio=increase:out_color_matrix=bt709,"
             f"crop=1080:1920,setsar=1,{grade},tpad=stop_mode=clone:stop_duration=1[pic]",
             "[pic][1:v]overlay[v0]"]
    for j, (words, start) in enumerate(zip(cue["parts"], cue["starts"])):
        title = base.with_suffix(f".{j}.png")
        caption(cut, words, cue["end"]).save(title)
        args += ["-loop", "1", "-framerate", FPS, "-i", title]
        stop = (cue["starts"] + [cue["count"] / FPS])[j+1]
        graph.append(f"[{j+2}:v]format=rgba,fade=in:st={start}:d=0.095:alpha=1,"
                     f"fade=out:st={stop-.075}:d=0.075:alpha=1[t{j}]")
        graph.append(f"[v{j}][t{j}]overlay=y='max(0,14-110*(t-{start}))':"
                     f"enable='between(t,{start},{stop})'[v{j+1}]")
    ff(*args, "-filter_complex", ";".join(graph), "-map", f"[v{j+1}]", "-an",
       "-frames:v", cue["count"], "-pix_fmt", "yuv420p", "-c:v", "libx264",
       "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709", "-threads", 3, "-preset", "veryfast", "-crf", 20, target)
    return target


def mix(cut, cues, performance=None):
    from score import score
    length = sum(c["count"] for c in cues) * RATE // FPS
    voice = np.zeros(length)
    if performance:
        reading, _ = sf.read(performance)
        voice[:len(reading)] = reading * (.112 / max(.01, np.sqrt(np.mean(reading**2))))
    else:
        for cue in cues[:-1]:
            x, rate = sf.read(cue["samples"])
            assert rate == RATE
            # Match the level of individually directed readings. Soften the edits.
            x *= .112 / max(.01, np.sqrt(np.mean(x*x)))
            x[:120] *= np.linspace(0, 1, 120)
            x[-240:] *= np.linspace(1, 0, 240)
            start = cue["start"] * RATE // FPS
            voice[start:start+len(x)] += x
    bed = score(cut, cues, length, RATE, FPS)
    dest = WORK / (cut + "-mix.wav")
    sf.write(dest, np.tanh(voice[:, None] + bed), RATE)
    return dest


def render(cut, local=False):
    WORK.mkdir(parents=True, exist_ok=True)
    # Existing Borges masters are the archive. A new essay has no implicit
    # local fallback. Only the separate recording step can incur a charge.
    if cut == "waiter" and not local:
        from cedar import render_comparison
        return render_comparison()
    performance = None if local or cut in ("diary", "proof") else recording(cut)
    timeline = cues_for(cut, performance)
    print(cut, [(round(c["start"]/FPS, 2), c["parts"][0]) for c in timeline], flush=True)
    with ThreadPoolExecutor(2) as pool:
        clips = list(pool.map(shot, timeline))
    portrait = ESSAYS[cut]["portrait"] if cut in ESSAYS else (7198937, 2.65)
    if isinstance(portrait, str):
        thumb = WORK / portrait
    else:
        source, offset = portrait
        thumb = WORK / f"{cut}-cover.png"
        ff("-ss", offset, "-i", WORK / f"{source}.mp4", "-frames:v", 1, thumb)
    make_poster(cut, thumb, OUT / f"{cut}.jpg")
    release = performance and ESSAYS[cut].get("source_slug")
    delay = ""
    if release:
        # Embed a poster for channels that select the first frame as the cover.
        if sum(c["count"] for c in timeline) > 44 * FPS:
            raise ValueError("Allow one second for the embedded cover")
        cover = WORK / f"{cut}-intro.mp4"
        ff("-loop", 1, "-framerate", FPS, "-i", OUT / f"{cut}.jpg",
           "-vf", "scale=1080:1920:out_color_matrix=bt709,setsar=1", "-frames:v", FPS,
           "-pix_fmt", "yuv420p", "-c:v", "libx264", "-color_primaries", "bt709",
           "-color_trc", "bt709", "-colorspace", "bt709", "-preset", "veryfast", "-crf", 20, cover)
        clips.insert(0, cover)
        delay = "adelay=1000:all=1,"
    manifest = WORK / (cut + ".txt")
    manifest.write_text("".join(f"file '{clip.name}'\n" for clip in clips))
    audio = mix(cut, timeline, performance)
    ff("-f", "concat", "-safe", 0, "-i", manifest, "-i", audio, "-c:v", "copy",
       "-af", delay + "loudnorm=I=-16:LRA=8:TP=-1.7", "-ar", 48000, "-c:a", "aac",
       "-b:a", "160k", "-movflags", "+faststart", OUT / f"{cut}.mp4")
    data = {"seconds": round(sum(c["count"] for c in timeline)/FPS, 1),
            "transcript": [" ".join(c["parts"]).replace("/", " ") for c in timeline],
            "footage": sorted(set(c["source"] for c in timeline if isinstance(c["source"], int)))}
    if release:
        receipt = json.loads(Path(performance).with_suffix(".json").read_text())
        data.update(source_slug=release, node=ESSAYS[cut]["node"], seconds=round(data["seconds"] + 1, 1),
                    model=receipt["model"], voice=receipt["voice"],
                    sha256=sha256((OUT / f"{cut}.mp4").read_bytes()).hexdigest())
    (OUT / f"{cut}.json").write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    if sys.argv[1:] == ["--local"]:
        for name in LOCAL_VOICES:
            render(name, local=True)
    else:
        for name in sys.argv[1:] or CUTS:
            render(name)
