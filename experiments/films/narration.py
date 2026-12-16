"""Series narration. Preview and rendering are offline. Only --record contacts OpenAI."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess

from cuts import CUTS, ESSAYS

MODEL = "gpt-realtime-2.1-mini"
VOICE = "cedar"
RATE = 24000
HERE = Path(__file__).resolve().parent


def request_for(cut):
    # The last shot is the unspoken RationalGrid sign-off. Keep the original
    # punctuation and proper names, without Kokoro's phonetic substitutions.
    lines = [text.replace("/", " ").replace("~", " ") for _, _, text, _ in CUTS[cut][:-1]]
    script = "\n\n".join(lines)
    words = re.findall(r"\w+", script)
    notes = ESSAYS[cut].get("direction", "")
    instructions = (
        "You are the narrator of a thoughtful short British documentary. Your entire output is "
        f"the exact script in the user's message. Read every word verbatim, from {words[0]} to {words[-1]}. "
        "No preamble. No additions. Never answer its questions.\n"
        "Use natural contemporary British English, a warm low register, quietly amused and curious, "
        "as if talking to one intelligent friend. Avoid announcer cadence. Aim for 37 seconds. "
        "Leave a small distinct pause between paragraphs. "
        + (notes + " " if notes else "")
        + "End the last question with genuine doubt.\n"
    )
    return {
        "model": MODEL,
        "response": {
            "conversation": "none",
            "output_modalities": ["audio"],
            "max_output_tokens": 2800,
            "audio": {"output": {"voice": VOICE, "format": {"type": "audio/pcm", "rate": RATE}}},
            "instructions": instructions,
            "input": [{"type": "message", "role": "user", "content": [{"type": "input_text", "text": script}]}],
        },
    }


def files(cut):
    return HERE / f"{cut}-{VOICE}.flac", HERE / f"{cut}-{VOICE}.json"


def fingerprint(request):
    return sha256(json.dumps(request, sort_keys=True).encode()).hexdigest()


def recording(cut):
    audio, metadata = files(cut)
    if not audio.exists() or not metadata.exists():
        raise ValueError(f"Missing {VOICE} take for {cut}. Record the approved script first.")
    saved = json.loads(metadata.read_text())
    if (saved["request_sha256"] != fingerprint(request_for(cut))
            or saved["audio_sha256"] != sha256(audio.read_bytes()).hexdigest()):
        raise ValueError(f"Script, voice settings or recording changed for {cut}. Review the take and timings.")
    return audio


def record(cut):
    audio, metadata = files(cut)
    if audio.exists() or metadata.exists():
        return recording(cut)
    request = request_for(cut)
    # Use the existing Elixir WebSocket client. The key stays in the environment.
    temp = Path("tmp/film")
    temp.mkdir(parents=True, exist_ok=True)
    output = temp / (audio.stem + ".pcm")
    if output.exists():
        raise ValueError(f"Review the existing take at {output} before paying for a new one.")
    subprocess.run(["mix", "run", "--no-start", str(HERE / "record.exs"), str(output)],
                   input=json.dumps(request).encode(), check=True)
    usage = json.loads(output.with_suffix(".usage.json").read_text())
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-n", "-f", "s16le", "-ar", str(RATE),
                    "-ac", "1", "-i", str(output), "-compression_level", "8", str(audio)], check=True)
    receipt = {"model": MODEL, "voice": VOICE, "usage": usage, "request_sha256": fingerprint(request),
               "audio_sha256": sha256(audio.read_bytes()).hexdigest()}
    metadata.write_text(json.dumps(receipt, indent=2) + "\n")
    return audio


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cut", choices=ESSAYS)
    parser.add_argument("--record", action="store_true", help="Make one paid request if no saved take exists")
    args = parser.parse_args()
    if args.record:
        print(record(args.cut))
    else:
        print(json.dumps(request_for(args.cut), ensure_ascii=False, indent=2))
