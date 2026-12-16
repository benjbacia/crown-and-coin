#!/usr/bin/env python3
"""Records the heroes' spoken lines (src/sim/voice_lines.gd) with a text-to-speech model.

Uses Kokoro-82M (Apache-2.0) through the kokoro-onnx package:

    pip install kokoro-onnx soundfile
    # model files, from https://github.com/thewh1teagle/kokoro-onnx/releases (model-files-v1.0):
    #   kokoro-v1.0.onnx and voices-v1.0.bin, in the folder given by --models (default ~/kokoro)
    python3 tools/gen_voices.py [--models DIR] [--force] [--only CLASS]

Each class has two voices, one masculine and one feminine; the game picks by the hero's
first name. Output: assets/audio/voices/<class>/<m|f>/<key>.ogg (Vorbis, via ffmpeg).

Delivery: the same voice is performed differently by moment and by how far the hero has come.
- Tier: greenhorns sound younger and quicker (a little of a younger voice is blended into the
  class voice, pitched up); veterans are the plain class voice; promoted heroes are slower,
  lower and weightier, with a little hall around them.
- Moment: battle cries are pushed, quicker and compressed like a shout; running away is fast,
  high and shaky; last words are slow, low, quivering and fading; hiring is bright and easy.
- Class: temple and spirit classes carry a touch of echo, rough trades a little grit.
Needs ffmpeg with the rubberband filter (formant-preserving pitch shift).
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
    "myrmidon": ("bm_lewis", "bf_isabella", 1.02),
    "cavalier": ("bm_george", "bf_emma", 1.0),
    "fighter": ("am_fenrir", "af_kore", 1.0),
    "knight": ("bm_daniel", "bf_alice", 0.95),
    "archer": ("am_liam", "af_river", 1.0),
    "mage": ("bm_fable", "bf_lily", 0.98),
    "monk": ("am_echo", "af_aoede", 0.92),
    "shaman": ("am_onyx", "af_nova", 0.9),
    "cleric": ("am_michael", "af_heart", 1.0),
    "troubadour": ("am_puck", "af_bella", 1.05),
    "thief": ("am_eric", "af_jessica", 0.97),
    "pegasus_knight": ("am_adam", "af_sky", 1.05),
    "wyvern_rider": ("am_onyx", "af_kore", 1.0),
    "pirate": ("am_fenrir", "af_jessica", 1.0),
    "brigand": ("am_santa", "af_kore", 0.92),
    "dancer": ("am_puck", "af_sky", 1.08),
    "recruit": ("am_liam", "bf_emma", 1.12),
    "journeyman": ("am_eric", "af_nicole", 1.1),
    "pupil": ("bm_fable", "bf_lily", 1.15),
}


ACTED = 2   # tools/act_voices.py's ACT_VERSION: its takes are kept unless --force

# Bump when the delivery below changes, so every line is re-recorded.
DELIVERY_VERSION = 2

# Voices blended in by tier: (masculine, feminine, share).
TIER_BLEND = {"green": ("am_puck", "af_sky", 0.3), "seasoned": None, "promoted": ("am_onyx", "bf_alice", 0.25)}
# (speed, semitones) by tier and by moment; they multiply and add.
TIER_DELIVERY = {"green": (1.05, 0.8), "seasoned": (1.0, 0.0), "promoted": (0.93, -0.9)}
MOMENT_DELIVERY = {"hired": (1.0, 0.3), "fight": (1.08, 0.7), "flee": (1.2, 1.8), "die": (0.82, -1.4)}
MOMENT_FILTERS = {
    "hired": "",
    "fight": "acompressor=threshold=0.08:ratio=6:attack=3:release=80:makeup=3,asoftclip=type=tanh",
    "flee": "tremolo=f=7:d=0.22",
    "die": "lowpass=f=3200,tremolo=f=5:d=0.18,afade=t=out:st={fade}:d={fade_d}",
}
TIER_FILTERS = {"green": "", "seasoned": "", "promoted": "aecho=0.85:0.6:45|90:0.18|0.1,equalizer=f=180:t=q:w=1:g=2"}
CLASS_FILTERS = {
    "monk": "aecho=0.8:0.7:70|140:0.22|0.12", "cleric": "aecho=0.8:0.7:70|140:0.18|0.1",
    "shaman": "aecho=0.8:0.75:110|230:0.25|0.15,lowpass=f=5200", "troubadour": "aecho=0.85:0.7:55:0.15",
    "brigand": "asoftclip=type=tanh,equalizer=f=250:t=q:w=1:g=3", "pirate": "asoftclip=type=atan",
    "fighter": "equalizer=f=220:t=q:w=1:g=2", "wyvern_rider": "equalizer=f=200:t=q:w=1:g=2",
}


def style_for(k, cls, sex, tier):
    base = VOICES[cls][0 if sex == "m" else 1]
    blend = TIER_BLEND.get(tier)
    if not blend:
        return base
    other = blend[0 if sex == "m" else 1]
    if other == base:
        return base
    share = blend[2]
    return k.get_voice_style(base) * (1 - share) + k.get_voice_style(other) * share


def moment_of(key):
    """("green", "fight") from "green_fight_2"; ("seasoned", "hired") for hires."""
    parts = key.split("_")
    if parts[0] == "hired":
        return "green", "hired"
    return parts[0], parts[1]


def perform(text, moment):
    """Punctuation steers the model's intonation: shouts end in '!', last words trail off."""
    t = text.strip()
    if moment in ("fight", "flee") and not t.endswith(("!", "?")):
        t = t.rstrip(".") + "!"
    return t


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
            tier, moment = moment_of(key)
            t_speed, t_semi = TIER_DELIVERY[tier]
            m_speed, m_semi = MOMENT_DELIVERY[moment]
            stamp = f"v{DELIVERY_VERSION}|{voice}|{speed}|{text}"
            if not args.force and os.path.exists(path) and (manifest.get(rel) == stamp or
                    manifest.get(rel, "") == f"acted{ACTED}|{voice}|{speed}|{text}"):
                continue   # up to date, or performed by tools/act_voices.py: keep it
            lang = "en-gb" if voice.startswith("b") else "en-us"
            style = style_for(k, cls, sex, tier)
            audio, sr = k.create(perform(text, moment), voice=style, speed=speed * t_speed * m_speed, lang=lang)
            audio = trim(np.asarray(audio, dtype=np.float32), sr)
            dur = len(audio) / sr
            semis = t_semi + m_semi
            chain = [f"rubberband=pitch={2 ** (semis / 12):.4f}:formant=preserved" if abs(semis) > 0.05 else ""]
            chain.append(MOMENT_FILTERS[moment].format(fade=max(0.0, dur * 0.55), fade_d=max(0.2, dur * 0.45)))
            chain.append(TIER_FILTERS[tier] if moment != "hired" else "")
            chain.append(CLASS_FILTERS.get(cls, ""))
            chain.append("apad=pad_dur=0.12" if tier == "promoted" or cls in ("monk", "cleric", "shaman") else "")
            chain.append("loudnorm=I=-16:TP=-1.5:LRA=7")
            filters = ",".join(c for c in chain if c)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
                peak = float(np.max(np.abs(audio))) or 1.0
                sf.write(tmp.name, audio / peak * 0.8, sr)
                subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmp.name, "-af", filters, "-ar", str(sr), "-ac", "1",
                    "-c:a", "libvorbis", "-q:a", "1", path], check=True)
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
