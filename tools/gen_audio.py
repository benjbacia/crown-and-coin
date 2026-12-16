#!/usr/bin/env python3
"""Generates the game's sound effects and hero voice chirps.

Everything is synthesised from scratch (no samples), so the sounds are ours to ship and
can be tweaked here and regenerated:

    python3 tools/gen_audio.py            # writes assets/audio/...

Needs numpy. Output is 22.05 kHz mono 16-bit WAV, which Godot imports as-is.

Chirps are a made-up hero language: a glottal buzz shaped by vowel formants, with a few
consonants, sung to a pitch contour that carries the mood (a cheerful rise when hired,
a bark when fighting, a panicked yelp when running, a falling groan when dying).
There are four voices; each hero keeps one, and the game nudges its pitch per hero.
"""
import os
import wave

import numpy as np

SR = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(1234)


# ---------------------------------------------------------------- building blocks

def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def silence(dur):
    return np.zeros(int(dur * SR))


def env_exp(n, decay, attack=0.002):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-t / decay)


def noise(dur):
    return rng.standard_normal(int(dur * SR))


def biquad(x, kind, freq, q=0.707, gain_db=0.0):
    """RBJ cookbook biquad. freq may be a scalar or a per-sample array (time-varying)."""
    n = len(x)
    f = np.broadcast_to(np.asarray(freq, dtype=float), (n,))
    f = np.clip(f, 20.0, SR * 0.45)
    w0 = 2 * np.pi * f / SR
    cos, sin = np.cos(w0), np.sin(w0)
    alpha = sin / (2 * q)
    if kind == "lp":
        b0, b1, b2 = (1 - cos) / 2, 1 - cos, (1 - cos) / 2
        a0, a1, a2 = 1 + alpha, -2 * cos, 1 - alpha
    elif kind == "hp":
        b0, b1, b2 = (1 + cos) / 2, -(1 + cos), (1 + cos) / 2
        a0, a1, a2 = 1 + alpha, -2 * cos, 1 - alpha
    elif kind == "bp":
        b0, b1, b2 = alpha, np.zeros(n), -alpha
        a0, a1, a2 = 1 + alpha, -2 * cos, 1 - alpha
    else:
        raise ValueError(kind)
    b0, b1, b2, a1, a2 = b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0
    y = np.zeros(n)
    x1 = x2 = y1 = y2 = 0.0
    for i in range(n):
        xi = x[i]
        yi = b0[i] * xi + b1[i] * x1 + b2[i] * x2 - a1[i] * y1 - a2[i] * y2
        x2, x1, y2, y1 = x1, xi, y1, yi
        y[i] = yi
    return y


def partials(dur, base, ratios, amps, decays):
    t = t_axis(dur)
    out = np.zeros_like(t)
    for r, a, d in zip(ratios, amps, decays):
        out += a * np.sin(2 * np.pi * base * r * t + rng.uniform(0, 6.28)) * np.exp(-t / d)
    return out


def place(buf, clip, at, gain=1.0):
    i = int(at * SR)
    end = min(len(buf), i + len(clip))
    buf[i:end] += clip[: end - i] * gain
    return buf


def fade_out(x, dur=0.02):
    n = min(len(x), int(dur * SR))
    x[-n:] *= np.linspace(1, 0, n)
    return x


def write(path, x, peak=0.89):
    x = np.asarray(x, dtype=float)
    x = x - np.mean(x)
    m = np.max(np.abs(x))
    if m > 0:
        x = x / m * peak
    x = fade_out(x, 0.01)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print(f"{os.path.relpath(path, ROOT):34s} {len(x) / SR:.2f}s")


# ---------------------------------------------------------------- sound effects

def knock(freq=190.0):
    """A mallet on a timber beam."""
    body = partials(0.18, freq, [1.0, 2.3, 3.9], [1.0, 0.45, 0.2], [0.06, 0.035, 0.02])
    hit = biquad(noise(0.18), "bp", 1100, 1.2) * env_exp(int(0.18 * SR), 0.012)
    return body + hit * 0.7


def bell(freq, dur=1.4, bright=1.0):
    ratios = [0.5, 1.0, 1.19, 1.5, 2.0, 2.52, 3.0, 4.07]
    amps = [0.35, 1.0, 0.45, 0.3, 0.5 * bright, 0.25 * bright, 0.18 * bright, 0.12 * bright]
    decays = [1.2, 0.9, 0.5, 0.45, 0.4, 0.25, 0.18, 0.1]
    x = partials(dur, freq, ratios, amps, decays)
    return x * env_exp(len(x), 10.0, 0.003)


def sfx_building_done():
    out = silence(1.9)
    for i, at in enumerate([0.0, 0.17, 0.34]):
        place(out, knock(180 + i * 12), at, 0.8)
    place(out, bell(784.0), 0.56, 0.55)        # G5
    place(out, bell(1046.5, 1.2), 0.70, 0.45)  # C6
    return out


def coin(freq):
    x = partials(0.35, freq, [1.0, 1.47, 2.09, 2.56, 3.9], [1, 0.7, 0.55, 0.4, 0.25], [0.12, 0.09, 0.07, 0.05, 0.03])
    tick = biquad(noise(0.35), "hp", 5000) * env_exp(int(0.35 * SR), 0.004)
    return x + tick * 0.4


def brass(freq, dur):
    t = t_axis(dur)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.15, 0, 1)
    ph = 2 * np.pi * np.cumsum(freq * vib) / SR
    x = sum(np.sin(k * ph) * (0.9 ** k) / k ** 0.6 for k in range(1, 12))
    a = np.clip(t / 0.025, 0, 1) * np.clip((dur - t) / 0.08, 0, 1)
    swell = 0.75 + 0.25 * np.clip(t / 0.1, 0, 1)
    return biquad(x * a * swell, "lp", 2600, 0.7)


def sfx_hire():
    out = silence(1.25)
    for i, (at, f) in enumerate([(0.0, 2350), (0.07, 2780), (0.15, 2510)]):
        place(out, coin(f), at, 0.55 - i * 0.08)
    for at, f, d in [(0.32, 392.0, 0.12), (0.45, 523.25, 0.12), (0.58, 659.25, 0.5)]:
        place(out, brass(f, d), at, 0.5)
        place(out, brass(f * 0.5, d), at, 0.2)
    return out


def whoosh(dur=0.16, lo=500, hi=2600):
    n = int(dur * SR)
    t = np.arange(n) / n
    f = lo + (hi - lo) * np.sin(np.pi * t) ** 2
    shape = np.sin(np.pi * t) ** 1.5
    return biquad(noise(dur), "bp", f, 1.6) * shape


def sfx_clash(variant):
    base = [1650, 1930, 2210][variant]
    out = silence(0.55)
    place(out, whoosh(0.12), 0.0, 0.35)
    ring = partials(0.5, base, [1.0, 1.34, 1.83, 2.41, 2.97], [1, 0.8, 0.6, 0.4, 0.3], [0.22, 0.15, 0.1, 0.07, 0.05])
    crack = biquad(noise(0.5), "hp", 2500) * env_exp(int(0.5 * SR), 0.01)
    place(out, ring * 0.6 + crack * 0.9, 0.09)
    return out


def sfx_thud(variant):
    out = silence(0.4)
    place(out, whoosh(0.14, 300, 1500), 0.0, 0.3)
    f = [110, 95][variant]
    t = t_axis(0.3)
    body = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.8 * np.exp(-t / 0.03))) / SR) * env_exp(len(t), 0.07)
    smack = biquad(noise(0.3), "bp", 900, 0.8) * env_exp(len(t), 0.02)
    place(out, body + smack * 0.8, 0.1)
    return out


def sfx_bow():
    # Karplus-Strong string pluck, then the arrow's hiss.
    period = int(SR / 98.0)
    buf = rng.uniform(-1, 1, period)
    n = int(0.45 * SR)
    out = np.zeros(n)
    for i in range(n):
        v = buf[i % period]
        out[i] = v
        buf[i % period] = 0.5 * (v + buf[(i + 1) % period]) * 0.996
    out = biquad(out, "lp", 2500)
    mix = silence(0.5)
    place(mix, out, 0.0, 0.8)
    place(mix, whoosh(0.22, 2500, 6000), 0.04, 0.35)
    return mix


def sfx_magic(kind):
    dur = 0.6
    t = t_axis(dur)
    if kind == "fire":
        roar = biquad(noise(dur), "bp", 400 + 1400 * np.exp(-t / 0.15), 0.9)
        crackle = (rng.random(len(t)) < 0.004) * rng.uniform(-1, 1, len(t))
        crackle = biquad(crackle, "hp", 2500) * 6
        x = (roar + crackle) * env_exp(len(t), 0.18, 0.02)
    elif kind == "light":
        x = np.zeros_like(t)
        for k, f in enumerate([1318.5, 1567.98, 1975.5, 2637.0]):
            x += np.sin(2 * np.pi * f * t) * env_exp(len(t), 0.25, 0.01 + k * 0.03) * np.clip((t - k * 0.04) * 50, 0, 1)
        x += biquad(noise(dur), "hp", 6000) * env_exp(len(t), 0.08) * 0.3
    else:  # dark
        f = 160 * (1 + 0.25 * np.sin(2 * np.pi * 9 * t)) * (1 - 0.35 * t / dur)
        ph = 2 * np.pi * np.cumsum(f) / SR
        x = (np.sin(ph) + 0.6 * np.sin(2.01 * ph + 2 * np.sin(ph))) * env_exp(len(t), 0.22, 0.03)
        x += biquad(noise(dur), "bp", 500, 2.0) * env_exp(len(t), 0.15, 0.05) * 0.6
    return x


def sfx_hurt():
    t = t_axis(0.22)
    body = np.sin(2 * np.pi * 140 * t * (1 - 0.3 * t)) * env_exp(len(t), 0.05)
    smack = biquad(noise(0.22), "bp", 1400, 0.9) * env_exp(len(t), 0.015)
    return body * 0.8 + smack


def step(freq=700):
    return biquad(noise(0.07), "bp", freq, 1.1) * env_exp(int(0.07 * SR), 0.015)


def sfx_flee():
    out = silence(0.95)
    gaps = [0.0, 0.11, 0.2, 0.28, 0.355, 0.425, 0.49, 0.55, 0.61, 0.665]
    for i, at in enumerate(gaps):
        place(out, step(650 + (i % 2) * 180), at, 0.9 - i * 0.06)
    # the scramble of gear bouncing on the back
    for at in [0.05, 0.24, 0.41, 0.57]:
        place(out, coin(3100 + rng.uniform(-200, 200)) * 0.25, at)
    return out


def sfx_death():
    out = silence(2.2)
    # Knees, then the rest of them, then the kit.
    place(out, sfx_thud(1)[int(0.1 * SR):], 0.0, 0.5)
    t = t_axis(0.5)
    body = np.sin(2 * np.pi * 70 * t) * env_exp(len(t), 0.12) + biquad(noise(0.5), "lp", 400) * env_exp(len(t), 0.06)
    place(out, body, 0.18, 1.0)
    for at, f in [(0.25, 1900), (0.33, 2400), (0.45, 2150)]:
        place(out, coin(f), at, 0.18)
    # A low, sorrowful horn: a falling minor third.
    for at, f, d in [(0.55, 196.0, 0.55), (1.05, 164.81, 1.05)]:
        place(out, brass(f, d), at, 0.32)
    return out


# ---------------------------------------------------------------- voices

# Formants (F1, F2, F3) for a low adult voice; higher voices scale them up.
VOWELS = {
    "a": (750, 1220, 2600), "e": (530, 1840, 2480), "i": (300, 2250, 2900),
    "o": (500, 900, 2400), "u": (330, 800, 2250), "ae": (680, 1650, 2450), "uh": (600, 1170, 2400),
}
BANDWIDTHS = (80, 110, 160)

VOICES = {
    # f0 in Hz, formant scale, rasp (0..1), breath (0..1)
    "gruff": (100.0, 0.93, 0.55, 0.12),
    "tenor": (138.0, 1.0, 0.2, 0.1),
    "alto": (205.0, 1.13, 0.08, 0.16),
    "bright": (262.0, 1.2, 0.05, 0.2),
}


def glottal(f0_curve, rasp):
    """A band-limited buzz with a little jitter; rasp adds roughness for gruff voices."""
    n = len(f0_curve)
    jitter = 1 + 0.012 * biquad(rng.standard_normal(n), "lp", 30) * 8
    f = f0_curve * jitter
    ph = 2 * np.pi * np.cumsum(f) / SR
    kmax = int(SR * 0.45 / max(np.max(f), 1))
    x = np.zeros(n)
    for k in range(1, min(kmax, 50) + 1):
        x += np.sin(k * ph) / k ** 1.1
    if rasp > 0:
        sub = 1 + rasp * 0.6 * np.sin(ph * 0.5)    # subharmonic growl
        x *= sub
        x += rasp * 0.25 * biquad(rng.standard_normal(n), "bp", 1500, 0.6) * (np.sin(ph) > 0.6)
    return x


def say(syllables, voice):
    """syllables: list of (onset, vowel, dur, f0_start, f0_end, amp). f0 values are multiples
    of the voice's base pitch. Onsets: '' h k t g y w n r."""
    f0, fscale, rasp, breath = VOICES[voice]
    f0c, amp, voiced, asp, F = [], [], [], [], [[], [], []]
    prev_v = syllables[0][1]
    for onset, v, dur, p0, p1, a in syllables:
        tgt = VOWELS[v]
        # onset: a short stretch before the vowel
        on_dur = {"": 0.0, "h": 0.06, "k": 0.05, "t": 0.045, "g": 0.04, "y": 0.05, "w": 0.06, "n": 0.05, "r": 0.07}[onset]
        n_on = int(on_dur * SR)
        n_v = int(dur * SR)
        # Onset section
        if n_on:
            f0c.append(np.full(n_on, f0 * p0))
            if onset == "h":
                amp.append(np.full(n_on, a * 0.9)); voiced.append(np.zeros(n_on)); asp.append(np.ones(n_on))
                src = tgt
            elif onset in "ktg":
                burst = np.zeros(n_on); burst[int(n_on * 0.6):] = 1
                amp.append(burst * a * (0.8 if onset == "g" else 1.0)); voiced.append(np.full(n_on, 0.4 if onset == "g" else 0.0)); asp.append(burst)
                src = {"k": (300, 1800, 2400), "t": (300, 2600, 3200), "g": (300, 1500, 2300)}[onset]
            elif onset == "r":
                trill = 0.55 + 0.45 * np.sin(2 * np.pi * 28 * np.arange(n_on) / SR)
                amp.append(trill * a * 0.8); voiced.append(np.ones(n_on)); asp.append(np.full(n_on, 0.1))
                src = (450, 1200, 1700)
            else:  # glides and the nasal: voiced, quieter, from their own shape into the vowel
                amp.append(np.full(n_on, a * (0.35 if onset == "n" else 0.6))); voiced.append(np.ones(n_on)); asp.append(np.zeros(n_on))
                src = {"y": VOWELS["i"], "w": VOWELS["u"], "n": (280, 1700, 2600)}[onset]
            for j in range(3):
                F[j].append(np.full(n_on, float(src[j])))
            prev_v_shape = src
        else:
            prev_v_shape = VOWELS[prev_v]
        # Vowel section: pitch glides p0 -> p1, formants glide from the onset/previous vowel.
        tt = np.linspace(0, 1, n_v)
        f0c.append(f0 * (p0 + (p1 - p0) * tt))
        env = np.clip(tt / 0.08, 0, 1) * np.clip((1 - tt) / 0.25, 0, 1) ** 0.7
        amp.append(env * a); voiced.append(np.ones(n_v)); asp.append(np.full(n_v, breath))
        glide = np.clip(tt / 0.18, 0, 1)
        for j in range(3):
            F[j].append(prev_v_shape[j] + (tgt[j] - prev_v_shape[j]) * glide)
        prev_v = v
    f0c, amp, voiced, asp = (np.concatenate(x) for x in (f0c, amp, voiced, asp))
    F = [np.concatenate(x) * fscale for x in F]
    # Smooth the control curves so nothing clicks.
    def smooth(c, hz=40):
        return biquad(c - c[0], "lp", hz) + c[0]
    amp = np.maximum(smooth(amp, 60), 0)
    voiced = np.clip(smooth(voiced, 60), 0, 1)
    asp = np.clip(smooth(asp, 60), 0, 1)
    F = [smooth(f, 25) for f in F]
    src = glottal(smooth(f0c, 20), rasp) * voiced + rng.standard_normal(len(amp)) * asp * 1.4
    out = np.zeros(len(amp))
    for j, (f, gain) in enumerate(zip(F, (1.0, 0.7, 0.35))):
        q = f / BANDWIDTHS[j]
        out += biquad(src, "bp", f, q) * gain
    out *= amp
    return np.concatenate([silence(0.01), out, silence(0.04)])


# The made-up language, one line per chirp. (onset, vowel, dur, f0 start, f0 end, loudness)
PHRASES = {
    "hired": [
        [("h", "uh", 0.10, 1.0, 1.05, 0.7), ("y", "a", 0.22, 1.2, 1.45, 1.0)],                      # "huh-YAH!"
        [("", "o", 0.09, 1.05, 1.1, 0.8), ("k", "e", 0.12, 1.15, 1.2, 0.8), ("", "i", 0.2, 1.3, 1.55, 1.0)],  # "o-ke-YI!"
        [("r", "a", 0.12, 1.0, 1.1, 0.8), ("t", "a", 0.1, 1.15, 1.15, 0.8), ("", "ae", 0.24, 1.3, 1.5, 1.0)],
    ],
    "fight": [
        [("h", "a", 0.3, 1.35, 1.15, 1.0)],                                                          # "HAAH!"
        [("r", "a", 0.28, 1.25, 1.1, 1.0)],                                                          # "rrRAH!"
        [("h", "i", 0.06, 1.4, 1.45, 0.8), ("y", "a", 0.22, 1.5, 1.2, 1.0)],                       # "hi-YAH!"
    ],
    "flee": [
        [("w", "a", 0.12, 1.7, 1.9, 0.9), ("w", "a", 0.12, 1.75, 1.95, 0.9), ("w", "a", 0.3, 2.0, 1.6, 1.0)],   # "wa-wa-WAAH"
        [("n", "o", 0.1, 1.6, 1.7, 0.9), ("n", "o", 0.1, 1.7, 1.8, 0.9), ("n", "o", 0.26, 1.9, 2.1, 1.0)],      # "no-no-NO!"
        [("", "i", 0.08, 2.0, 2.2, 0.8), ("", "i", 0.25, 2.25, 1.8, 1.0)],                         # "ee-EEK"
    ],
    "die": [
        [("", "uh", 0.16, 1.15, 1.0, 1.0), ("h", "o", 0.55, 1.0, 0.62, 0.8)],                       # "uh... hooohh"
        [("", "a", 0.12, 1.25, 1.2, 1.0), ("g", "uh", 0.6, 1.05, 0.6, 0.75)],                       # "ah-guhhh..."
    ],
}


def main():
    sfx = os.path.join(ROOT, "sfx")
    write(os.path.join(sfx, "building_done.wav"), sfx_building_done(), 0.8)
    write(os.path.join(sfx, "hire.wav"), sfx_hire(), 0.8)
    for v in range(3):
        write(os.path.join(sfx, f"clash_{v + 1}.wav"), sfx_clash(v), 0.7)
    for v in range(2):
        write(os.path.join(sfx, f"thud_{v + 1}.wav"), sfx_thud(v), 0.75)
    write(os.path.join(sfx, "bow.wav"), sfx_bow(), 0.7)
    write(os.path.join(sfx, "magic_fire.wav"), sfx_magic("fire"), 0.7)
    write(os.path.join(sfx, "magic_light.wav"), sfx_magic("light"), 0.6)
    write(os.path.join(sfx, "magic_dark.wav"), sfx_magic("dark"), 0.7)
    write(os.path.join(sfx, "hurt.wav"), sfx_hurt(), 0.65)
    write(os.path.join(sfx, "flee.wav"), sfx_flee(), 0.7)
    write(os.path.join(sfx, "death.wav"), sfx_death(), 0.85)
    for voice in VOICES:
        for event, lines in PHRASES.items():
            for i, line in enumerate(lines):
                write(os.path.join(ROOT, "chirps", voice, f"{event}_{i + 1}.wav"), say(line, voice), 0.85)


if __name__ == "__main__":
    main()
