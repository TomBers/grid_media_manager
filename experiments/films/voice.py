"""Create edit-ready narration locally. No network calls."""
from pathlib import Path
from hashlib import sha256
import soundfile as sf
from kokoro_onnx import Kokoro
from cuts import CUTS

WORK = Path("tmp/film")
def spoken(caption):
    return caption.replace("/", " ").replace("~", " ").replace("8.15", "eight fifteen").replace("1941", "nineteen forty-one").replace("Borges ", "Bor-hess ").replace("Borges’s", "Bor-hess's")

def take(voice, line):
    key = sha256((voice + spoken(line)).encode()).hexdigest()[:14]
    return WORK / f"{voice}-{key}.wav"

if __name__ == "__main__":
    synth = Kokoro(str(WORK / "kokoro-v1.0.onnx"), str(WORK / "voices-v1.0.bin"))
    for cut, (voice, cues) in CUTS.items():
        for _, _, line, _ in cues[:-1]:
            path = take(voice, line)
            if not path.exists():
                data, rate = synth.create(spoken(line), voice, lang="en-gb", speed=1.01)
                sf.write(path, data, rate)
            print(cut, round(sf.info(path).duration, 2), path, spoken(line), flush=True)
