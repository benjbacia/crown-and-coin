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

ACT_VERSION = 2
# How each class is played (see VoiceLines.PERSONAS). The actor copies its voice and manner from
# a passage the class's Kokoro voice reads first, so each class has its own passage, in character,
# read at its own pace. Then: "ex" pushes the emotion up or down, "cfg" is how deliberate the
# delivery is (high: slow and measured; low: quick and loose), "cap" keeps cool heads from ever
# sounding panicked, and "semis" shifts the finished take's pitch in semitones.
CLASS_ACTING = {
    "myrmidon": {"ex": 0.0, "cfg": 0.5, "pace": 1.0, "semis": 0.0, "cap": 0.95,
        "ref": "Watch the wrist, not the blade. Everyone watches the blade. That is why I win, and why I look so very good doing it."},
    "cavalier": {"ex": 0.15, "cfg": 0.4, "pace": 1.0, "semis": 0.3,
        "ref": "Ha! You should have seen me at the tourney. Three knights unhorsed before breakfast, and I never once spilled my wine!"},
    "fighter": {"ex": -0.15, "cfg": 0.5, "pace": 0.92, "semis": -1.2, "cap": 1.0,
        "ref": "I don't talk much. I get paid, I hit things, I go home. Anyone who wants more than that can find some other axe."},
    "knight": {"ex": -0.2, "cfg": 0.6, "pace": 0.9, "semis": -0.8, "cap": 0.9,
        "ref": "My orders are to hold this gate. I have held it for nine years. I will hold it tomorrow. Nothing else needs saying."},
    "archer": {"ex": -0.3, "cfg": 0.55, "pace": 0.95, "semis": 0.0, "cap": 0.85,
        "ref": "Quiet. Listen. Wind from the east, two hundred paces, one deer. You talk too much to be a hunter."},
    "mage": {"ex": -0.1, "cfg": 0.6, "pace": 0.95, "semis": 0.0, "cap": 0.9,
        "ref": "I studied for eleven years at the Collegium, my dear. I do not expect you to follow the theory. Simply stand well back."},
    "monk": {"ex": -0.25, "cfg": 0.6, "pace": 0.88, "semis": 0.0, "cap": 0.85,
        "ref": "Be at peace. The light asks nothing of you but patience, and it forgives a great deal. I am somewhat less forgiving."},
    "shaman": {"ex": -0.1, "cfg": 0.7, "pace": 0.8, "semis": -1.8, "cap": 0.8,
        "ref": "Come closer. The dark has been whispering about you. It knows your name, and where you sleep, and what you fear."},
    "cleric": {"ex": 0.0, "cfg": 0.5, "pace": 1.0, "semis": 0.0,
        "ref": "Sit down and let me look at that. Honestly, you heroes. Hold still, it only stings for a moment. There now."},
    "troubadour": {"ex": 0.25, "cfg": 0.35, "pace": 1.05, "semis": 0.4,
        "ref": "Gather round, my darlings, gather round! Tonight I sing of love, and war, and chiefly of myself. Do feel free to swoon!"},
    "thief": {"ex": -0.2, "cfg": 0.65, "pace": 0.9, "semis": -0.4, "cap": 0.85,
        "ref": "Oh, I never steal from friends. I have no friends. Now, what was it you kept in that little locked box of yours?"},
    "pegasus_knight": {"ex": 0.15, "cfg": 0.35, "pace": 1.05, "semis": 0.6,
        "ref": "Oh, you should see it from up there! The whole march, the river, every little chimney. Come on, I'll race you to the clouds!"},
    "wyvern_rider": {"ex": 0.0, "cfg": 0.45, "pace": 0.95, "semis": -0.8, "cap": 1.0,
        "ref": "Keep back from the beast. He bites, and I let him. Those who walk on the ground have nothing to teach us."},
    "pirate": {"ex": 0.3, "cfg": 0.4, "pace": 1.0, "semis": -0.5,
        "ref": "Ha ha! Pour the rum, ye scurvy dogs, and pass the bottle round! There's gold on the horizon and a fair wind behind!"},
    "brigand": {"ex": 0.05, "cfg": 0.6, "pace": 0.85, "semis": -2.0,
        "ref": "Me like hitting. Hitting is good. You got coin, me hit who you say. No coin, me hit you. Simple."},
    "dancer": {"ex": 0.05, "cfg": 0.45, "pace": 1.0, "semis": 0.3, "cap": 1.0,
        "ref": "Now, now. Eyes up here, darling. A dance is a promise, and I never promise anything I don't mean to collect on."},
    "recruit": {"ex": 0.2, "cfg": 0.3, "pace": 1.1, "semis": 0.8,
        "ref": "Yes, sir! Sorry, sir! I polished the spear twice, sir, and the boots, and I only fell over the once!"},
    "journeyman": {"ex": -0.05, "cfg": 0.45, "pace": 1.0, "semis": 0.0,
        "ref": "Three years carrying another man's axe, and now they want me to swing one. Fine. Nobody said the pay got better."},
    "pupil": {"ex": 0.2, "cfg": 0.3, "pace": 1.1, "semis": 1.0,
        "ref": "Oh! Oh, I read about this! Chapter nine, I think, or possibly ten. May I take notes? I brought three quills!"},
}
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
            act = CLASS_ACTING[cls]
            ref = os.path.join(refdir, f"{cls}_{sex}_{tier}.wav")
            if not os.path.exists(ref):
                t_speed, _ = gv.TIER_DELIVERY[tier]
                lang = "en-gb" if voice.startswith("b") else "en-us"
                a, sr = k.create(act["ref"], voice=gv.style_for(k, cls, sex, tier), speed=speed * t_speed * act["pace"], lang=lang)
                sf.write(ref, a, sr)
            ex, cfg = MOMENT_ACTING[moment]
            ex = min(act.get("cap", 2.0), max(0.25, ex + TIER_ACTING[tier] + act["ex"]))
            cfg = min(0.8, max(0.2, cfg + act["cfg"] - 0.5))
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
            if best_score < 0.45 and os.path.exists(path) and manifest.get(rel, "").endswith("|" + text):
                # Three garbled takes, and the recording already there says these words: keep it.
                print(f"  kept the old take for {rel} (best {best_score:.2f}): {text!r}", flush=True)
                continue
            if best_score < 0.6:
                print(f"  weak take ({best_score:.2f}) for {rel}: {text!r}", flush=True)
            audio = gv.trim(best, actor.sr)
            dur = len(audio) / actor.sr
            pitch = f"rubberband=pitch={2 ** (act['semis'] / 12):.4f}:formant=preserved" if abs(act["semis"]) > 0.05 else ""
            chain = [pitch, MOMENT_FILTERS[moment].format(fade=max(0.0, dur * 0.6), fade_d=max(0.2, dur * 0.4)),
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
