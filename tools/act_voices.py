#!/usr/bin/env python3
"""Records the heroes' spoken lines with acted, emotional delivery.

Two models: Kokoro (tools/gen_voices.py) gives every class its voice, and Chatterbox
(Resemble AI, MIT licence) performs each line in that voice with an emotion-intensity
setting chosen by the moment and by how far the hero has come. A Whisper check listens to
each take and re-records any that came out garbled.

    python3 -m venv ~/cb && ~/cb/bin/pip install chatterbox-tts "setuptools<81" kokoro-onnx soundfile faster-whisper "av<14"
    ~/cb/bin/python tools/act_voices.py [--models DIR] [--only CLASS[,CLASS]] [--force]

Model files download from Hugging Face on first use (Kokoro's from the kokoro-onnx releases,
see gen_voices.py). Chatterbox runs on the CPU at roughly 15 to 25 seconds a line.
Output and manifest are the same as gen_voices.py; a line recorded here is marked "acted".
Chatterbox adds Resemble's inaudible Perth watermark to everything it makes.
"""
import argparse
import difflib
import json
import os
import re
import subprocess
import sys
import tempfile

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_voices as gv  # noqa: E402

ACT_VERSION = 1
# A neutral passage each voice reads once, for Chatterbox to learn the voice from.
REFERENCE = ("I have walked these roads for many years, and I have seen my share of trouble. "
             "Pay me fairly, and I will stand beside you until the job is done.")
# Emotion intensity (exaggeration) and pacing (cfg weight: lower is faster, looser) by moment.
MOMENT_ACTING = {"hired": (0.6, 0.5), "fight": (1.05, 0.3), "flee": (1.25, 0.3), "die": (0.75, 0.45)}
# Greenhorns overreact, promoted heroes keep their composure.
TIER_ACTING = {"green": 0.12, "seasoned": 0.0, "promoted": -0.12}
# What is left of the old studio treatment: the class's room and grit, a fade on last words,
# a little hall around the promoted, and even loudness.
MOMENT_FILTERS = {"hired": "", "fight": "acompressor=threshold=0.1:ratio=4:attack=5:release=90:makeup=2", "flee": "",
                  "die": "afade=t=out:st={fade}:d={fade_d}"}
TIER_FILTERS = {"green": "", "seasoned": "", "promoted": "aecho=0.85:0.6:45|90:0.15|0.08"}


def words(t):
    return re.findall(r"[a-z']+", t.lower())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--models", default=os.path.expanduser("~/kokoro"))
    ap.add_argument("--only", default="")
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--manifest-out", default="", help="also write just this run's manifest entries here (for CI)")
    args = ap.parse_args()
    import soundfile as sf
    import torch
    from chatterbox.tts import ChatterboxTTS
    from faster_whisper import WhisperModel
    from kokoro_onnx import Kokoro
    torch.set_num_threads(os.cpu_count() or 4)
    k = Kokoro(os.path.join(args.models, "kokoro-v1.0.onnx"), os.path.join(args.models, "voices-v1.0.bin"))
    actor = ChatterboxTTS.from_pretrained(device="cpu")
    ear = WhisperModel("base.en", device="cpu", compute_type="int8")
    manifest_path = os.path.join(gv.HERE, "voices_manifest.json")
    manifest = json.load(open(manifest_path)) if os.path.exists(manifest_path) else {}
    only = set(c for c in args.only.split(",") if c)
    lines = gv.read_lines()
    refdir = tempfile.mkdtemp(prefix="voice_refs_")
    done = 0
    for cls, key, text in gv.clips(lines):
        if only and cls not in only:
            continue
        m_voice, f_voice, speed = gv.VOICES[cls]
        tier, moment = gv.moment_of(key)
        for sex, voice in (("m", m_voice), ("f", f_voice)):
            rel = f"{cls}/{sex}/{key}.ogg"
            path = os.path.join(gv.OUT, rel)
            stamp = f"acted{ACT_VERSION}|{voice}|{speed}|{text}"
            if not args.force and manifest.get(rel) == stamp and os.path.exists(path):
                continue
            ref = os.path.join(refdir, f"{cls}_{sex}_{tier}.wav")
            if not os.path.exists(ref):
                t_speed, _ = gv.TIER_DELIVERY[tier]
                lang = "en-gb" if voice.startswith("b") else "en-us"
                a, sr = k.create(REFERENCE, voice=gv.style_for(k, cls, sex, tier), speed=speed * t_speed, lang=lang)
                sf.write(ref, a, sr)
            ex, cfg = MOMENT_ACTING[moment]
            ex = max(0.25, ex + TIER_ACTING[tier])
            line = gv.perform(text, moment)
            best, best_score = None, -1.0
            for attempt in range(3):
                wav = actor.generate(line, audio_prompt_path=ref, exaggeration=ex, cfg_weight=cfg)
                audio = wav.squeeze(0).numpy().astype(np.float32)
                with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
                    sf.write(tmp.name, audio, actor.sr)
                    heard = " ".join(s.text for s in ear.transcribe(tmp.name, language="en")[0])
                score = difflib.SequenceMatcher(None, words(text), words(heard)).ratio()
                dur = len(audio) / actor.sr
                if dur > 1.5 + 0.12 * len(text):   # rambling take
                    score -= 0.5
                if score > best_score:
                    best, best_score = audio, score
                if score >= 0.6:
                    break
            if best_score < 0.45:
                # Three garbled takes: keep whatever recording is there (the plain Kokoro one).
                print(f"  kept the old take for {rel} (best {best_score:.2f}): {text!r}", flush=True)
                continue
            if best_score < 0.6:
                print(f"  weak take ({best_score:.2f}) for {rel}: {text!r}", flush=True)
            audio = gv.trim(best, actor.sr)
            dur = len(audio) / actor.sr
            chain = [MOMENT_FILTERS[moment].format(fade=max(0.0, dur * 0.6), fade_d=max(0.2, dur * 0.4)),
                     TIER_FILTERS[tier] if moment != "hired" else "", gv.CLASS_FILTERS.get(cls, ""),
                     "apad=pad_dur=0.1" if tier == "promoted" or cls in ("monk", "cleric", "shaman") else "",
                     "loudnorm=I=-16:TP=-1.5:LRA=7"]
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
                peak = float(np.max(np.abs(audio))) or 1.0
                sf.write(tmp.name, audio / peak * 0.8, actor.sr)
                subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmp.name, "-af", ",".join(c for c in chain if c),
                                "-ar", "24000", "-ac", "1", "-c:a", "libvorbis", "-q:a", "1", path], check=True)
            manifest[rel] = stamp
            done += 1
            print(f"{done} {rel} ({best_score:.2f})", flush=True)
            json.dump(manifest, open(manifest_path, "w"), indent=0, sort_keys=True)
    if args.manifest_out:
        mine = {r: v for r, v in manifest.items() if not only or r.split("/")[0] in only}
        json.dump(mine, open(args.manifest_out, "w"), indent=0, sort_keys=True)
    print(f"done: {done} acted")


if __name__ == "__main__":
    main()
