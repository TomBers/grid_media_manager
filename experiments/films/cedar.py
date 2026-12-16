"""Offline audio-only edit of Sartre. No API calls, no changes to the local cut."""
import numpy as np
import soundfile as sf
from narration import RATE, recording
from cuts import CUTS
from score import score

# These marks belong to this specific continuous take. Cut in quiet gaps.
# Source in, source out, destination in (seconds). Retain the original pitch
# and speed. Preserve the two different readings of the same gesture.
EDITS = [
    (0, 3.48, .07),
    (3.56, 5.50, 4.36),
    (5.60, 8.46, 7.14),
    (8.67, 10.81, 10.77),
    (11.05, 13.56, 13.75),
    (13.82, 14.83, 16.79),
    (15.03, 17.50, 18.29),
    (17.88, 19.46, 21.58),
    (19.55, 21.33, 23.74),
    (21.51, 26.58, 26.32),
    (27.52, 29.42, 32.31),
    (29.55, 32.25, 35.10),
]


def render_comparison():
    from render import OUT, WORK, FPS, ff
    WORK.mkdir(parents=True, exist_ok=True)
    original = OUT / "waiter.mp4"
    take, rate = sf.read(recording("waiter"))
    # Frame boundaries of the locked comparison picture, including the sign-off.
    edges = [0, 133, 216, 320, 415, 505, 550, 650, 714, 792, 972, 1053, 1169, 1253]
    cues = [dict(source=source, start=a, count=b-a, end=i == len(EDITS))
            for i, ((source, *_), a, b) in enumerate(
                zip(CUTS["waiter"], edges[:-1], edges[1:], strict=True))]
    frames = sum(c["count"] for c in cues)
    if rate != RATE or frames != 1253 or len(cues) != len(EDITS) + 1:
        raise ValueError("Recheck the narration marks against the new edit")

    voice = np.zeros(frames * RATE // FPS)
    for (start, stop, dest), cue in zip(EDITS, cues):
        piece = take[round(start * RATE):round(stop * RATE)].copy()
        if abs(dest - cue["start"] / FPS) > .2 or dest + len(piece) / RATE > (cue["start"] + cue["count"]) / FPS:
            raise ValueError("Narration falls outside the shot")
        fade = np.linspace(0, 1, 120)
        piece[:120] *= fade
        piece[-120:] *= fade[::-1]
        at = round(dest * RATE)
        voice[at:at + len(piece)] = piece

    # A single gain for the whole performance preserves the quieter inner monologues.
    voice *= .112 / np.sqrt(np.mean(voice**2))
    bed = score("waiter", cues, len(voice), RATE, FPS)
    mix = WORK / "waiter-cedar-mix.wav"
    sf.write(mix, np.tanh(voice[:, None] + bed), RATE)
    ff("-i", original, "-i", mix, "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy",
       "-af", "loudnorm=I=-16:LRA=8:TP=-1.7,volume=0.3dB", "-ar", 48000, "-c:a", "aac",
       "-b:a", "160k", "-movflags", "+faststart", OUT / "waiter-cedar.mp4")


if __name__ == "__main__":
    render_comparison()
