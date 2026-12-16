#!/usr/bin/env python3
"""Records the heroes' spoken lines (src/sim/voice_lines.gd) with a text-to-speech model.

Uses Kokoro-82M (Apache-2.0) through the kokoro-onnx package:

    pip install kokoro-onnx soundfile
    # model files, from https://github.com/thewh1teagle/kokoro-onnx/releases (model-files-v1.0):
    #   kokoro-v1.0.onnx and voices-v1.0.bin, in the folder given by --models (default ~/kokoro)
    python3 tools/gen_voices.py [--models DIR] [--force] [--only CLASS]

Each class has two voices, one masculine and one feminine; the game picks by the hero's
first name. Output: assets/audio/voices/<class>/<m|f>/<key>.ogg (Vorbis, via ffmpeg).
A manifest remembers which text each file was recorded from, so only changed lines are redone.
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, "..")
OUT = os.path.join(REPO, "assets", "audio", "voices")
LINES_GD = os.path.join(REPO, "src", "sim", "voice_lines.gd")

# class -> (masculine voice, feminine voice, speed). "b" voices are British English.
VOICES = {
    "myrmidon": ("bm_lewis", "bf_isabella", 1.08),
    "cavalier": ("bm_george", "bf_emma", 1.0),
    "fighter": ("am_fenrir", "af_kore", 1.0),
    "knight": ("bm_daniel", "bf_alice", 0.95),
    "archer": ("am_liam", "af_river", 1.0),
    "mage": ("bm_fable", "bf_lily", 1.05),
    "monk": ("am_echo", "af_aoede", 0.92),
    "shaman": ("am_onyx", "af_nova", 0.9),
    "cleric": ("am_michael", "af_heart", 1.0),
    "troubadour": ("am_puck", "af_bella", 1.05),
    "thief": ("am_eric", "af_jessica", 1.1),
    "pegasus_knight": ("am_adam", "af_sky", 1.05),
    "wyvern_rider": ("am_onyx", "af_kore", 1.0),
    "pirate": ("am_fenrir", "af_jessica", 1.0),
    "brigand": ("am_santa", "af_kore", 0.92),
    "dancer": ("am_puck", "af_sky", 1.08),
    "recruit": ("am_liam", "bf_emma", 1.12),
    "journeyman": ("am_eric", "af_nicole", 1.1),
    "pupil": ("bm_fable", "bf_lily", 1.15),
}


def read_lines():
    s = open(LINES_GD, encoding="utf-8").read()
    start = s.index("const LINES := ") + len("const LINES := ")
    end = s.index("\n}\n\n##", start) + 2
    return json.loads(s[start:end])


def clips(lines):
    """(class, key, text) for every line."""
    for cls, d in lines.items():
        for i, text in enumerate(d["hired"]):
            yield cls, f"hired_{i + 1}", text
        for tier, events in d.items():
            if tier == "hired":
                continue
            for event, opts in events.items():
                for i, text in enumerate(opts):
                    yield cls, f"{tier}_{event}_{i + 1}", text


def trim(x, sr, floor=0.01):
    idx = np.where(np.abs(x) > floor)[0]
    if len(idx) == 0:
        return x
    a = max(0, idx[0] - int(0.02 * sr))
    b = min(len(x), idx[-1] + int(0.06 * sr))
    return x[a:b]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--models", default=os.path.expanduser("~/kokoro"))
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--only", default="")
    args = ap.parse_args()
    import soundfile as sf
    from kokoro_onnx import Kokoro
    k = Kokoro(os.path.join(args.models, "kokoro-v1.0.onnx"), os.path.join(args.models, "voices-v1.0.bin"))
    manifest_path = os.path.join(HERE, "voices_manifest.json")
    manifest = json.load(open(manifest_path)) if os.path.exists(manifest_path) else {}
    lines = read_lines()
    missing = [c for c in lines if c not in VOICES]
    if missing:
        sys.exit(f"no voices for {missing}")
    todo = [c for c in clips(lines) if not args.only or c[0] == args.only]
    done = 0
    for cls, key, text in todo:
        m_voice, f_voice, speed = VOICES[cls]
        for sex, voice in (("m", m_voice), ("f", f_voice)):
            rel = f"{cls}/{sex}/{key}.ogg"
            path = os.path.join(OUT, rel)
            stamp = f"{voice}|{speed}|{text}"
            if not args.force and manifest.get(rel) == stamp and os.path.exists(path):
                continue
            lang = "en-gb" if voice.startswith("b") else "en-us"
            audio, sr = k.create(text, voice=voice, speed=speed, lang=lang)
            audio = trim(np.asarray(audio, dtype=np.float32), sr)
            peak = float(np.max(np.abs(audio))) or 1.0
            audio = audio / peak * 0.9
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
                sf.write(tmp.name, audio, sr)
                subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmp.name, "-ac", "1", "-c:a", "libvorbis", "-q:a", "1", path], check=True)
            manifest[rel] = stamp
            done += 1
            if done % 25 == 0:
                print(f"{done} recorded, last: {rel}", flush=True)
                json.dump(manifest, open(manifest_path, "w"), indent=0, sort_keys=True)
    # Forget files for lines that no longer exist.
    live = {f"{c}/{s}/{key}.ogg" for c, key, _ in clips(lines) for s in ("m", "f")}
    for rel in list(manifest):
        if rel not in live:
            del manifest[rel]
            if os.path.exists(os.path.join(OUT, rel)):
                os.remove(os.path.join(OUT, rel))
    json.dump(manifest, open(manifest_path, "w"), indent=0, sort_keys=True)
    print(f"done: {done} recorded, {len(live)} lines in all")


if __name__ == "__main__":
    main()
