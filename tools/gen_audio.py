#!/usr/bin/env python3
"""Generates the game's sound effects. (Heroes' spoken lines come from tools/gen_voices.py.)

Everything is synthesised from scratch (no samples), so the sounds are ours to ship and
can be tweaked here and regenerated:

    python3 tools/gen_audio.py            # writes assets/audio/...

Needs numpy. Output is 22.05 kHz mono 16-bit WAV, which Godot imports as-is.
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


def write(path, x, peak=0.89, fade=True):
    x = np.asarray(x, dtype=float)
    x = x - np.mean(x)
    m = np.max(np.abs(x))
    if m > 0:
        x = x / m * peak
    if fade:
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


# ---------------------------------------------------------------- the wilds: birds, wolves, weather

def chirp(f0, f1, dur, vib=0.0):
    """One bird note: a pure tone sliding from f0 to f1, with a quick swell."""
    t = t_axis(dur)
    f = np.linspace(f0, f1, len(t)) * (1 + vib * np.sin(2 * np.pi * 38 * t))
    phase = 2 * np.pi * np.cumsum(f) / SR
    swell = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 0.7
    return (np.sin(phase) + 0.25 * np.sin(2 * phase)) * swell


def sfx_songbird(variant):
    """A few short phrases of song. Three variants, each its own bird."""
    r = np.random.default_rng(900 + variant)
    out = silence(1.6 + 0.3 * variant)
    at = 0.05
    for phrase in range(3 + variant):
        base = r.uniform(2400, 3800)
        for note in range(r.integers(2, 5)):
            f1 = base * r.uniform(0.7, 1.5)
            place(out, chirp(base, f1, r.uniform(0.045, 0.11), 0.01 * variant), at, r.uniform(0.5, 1.0))
            base = f1
            at += r.uniform(0.07, 0.14)
        at += r.uniform(0.18, 0.35)
        if at > len(out) / SR - 0.2:
            break
    return out


def sfx_wolf_howl(variant):
    """A long falling-and-rising howl with a breath of noise in it."""
    dur = 3.2 + 0.8 * variant
    t = t_axis(dur)
    u = t / dur
    f = 300 + 260 * np.sin(np.pi * np.clip(u * 1.1, 0, 1)) ** 0.8 - 90 * u + 8 * np.sin(2 * np.pi * 5.5 * t) * u
    phase = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(phase) + 0.45 * np.sin(2 * phase) + 0.22 * np.sin(3 * phase) + 0.1 * np.sin(4 * phase)
    breath = biquad(noise(dur), "bp", 900, 0.8) * 0.12
    env = np.clip(t / 0.5, 0, 1) * np.clip((dur - t) / 0.9, 0, 1)
    return biquad((tone + breath) * env, "lp", 2400)


def sfx_crow():
    """Two or three rough caws."""
    out = silence(0.75)
    for at, f in [(0.0, 520), (0.25, 480), (0.5, 450)]:
        n = int(0.17 * SR)
        t = np.arange(n) / SR
        saw = 2 * ((f * (1 - 0.15 * t / 0.17) * t) % 1.0) - 1
        voiced = biquad(saw, "bp", 1100, 1.4) * np.sin(np.pi * np.clip(t / 0.17, 0, 1)) ** 0.5
        place(out, voiced + biquad(noise(0.17), "bp", 1500, 1.0) * 0.25 * np.sin(np.pi * t / 0.17), at, 1.0 - at * 0.5)
    return out


def sfx_owl():
    """Hoo, hoo-hoo: soft low notes."""
    out = silence(1.5)
    for at, f, d in [(0.0, 400, 0.4), (0.62, 380, 0.22), (0.94, 360, 0.3)]:
        t = t_axis(d)
        place(out, np.sin(2 * np.pi * f * t * (1 - 0.1 * t / d)) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.5, at)
    return biquad(out, "lp", 1200)


def sfx_rain():
    """A six-second loop of steady rain on thatch, joined end to end with a crossfade."""
    dur, join = 6.0, 0.5
    n = int((dur + join) * SR)
    x = biquad(noise(dur + join), "bp", 3200, 0.45) * 0.8 + biquad(noise(dur + join), "lp", 700) * 0.5
    # the odd fat drop
    for _ in range(40):
        place(x, biquad(noise(0.02), "bp", rng.uniform(1500, 4500), 2.0) * env_exp(int(0.02 * SR), 0.004), rng.uniform(0, dur + join - 0.05), rng.uniform(0.4, 1.2))
    k = int(join * SR)
    body = x[:-k].copy()
    fade = np.linspace(0, 1, k)
    body[:k] = x[-k:] * (1 - fade) + body[:k] * fade
    return body


def sfx_thunder():
    dur = 4.0
    t = t_axis(dur)
    rumble = biquad(noise(dur), "lp", 160) * (np.exp(-t / 1.4) * np.clip(t / 0.25, 0, 1))
    crack = biquad(noise(0.4), "bp", 1800, 0.6) * env_exp(int(0.4 * SR), 0.05)
    place(rumble, crack, 0.0, 0.5)
    for at in [0.9, 1.7]:
        place(rumble, biquad(noise(1.2), "lp", 130) * env_exp(int(1.2 * SR), 0.5), at, 0.6)
    return rumble


def sfx_town_bell():
    """The town's great bell: three slow tolls, a low bronze note with a bright strike on top."""
    out = silence(4.2)
    for i, at in enumerate([0.0, 1.15, 2.3]):
        place(out, bell(196.0, 1.8, 0.8), at, 0.9)
        place(out, bell(392.0, 1.2, 1.2), at, 0.25)
    return out


def sfx_cheer():
    """A small crowd cheering: breathy 'hooray' vowels from a dozen throats, then a patter of clapping."""
    dur = 2.2
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for k in range(12):
        start = rng.uniform(0.0, 0.35)
        length = rng.uniform(0.9, 1.5)
        f0 = rng.uniform(170, 320)
        m = int(length * SR)
        tt = np.arange(m) / SR
        # a voice that lifts into the cheer: pitch rises, with a wobble
        pitch = f0 * (1.0 + 0.35 * np.minimum(tt / 0.25, 1.0)) * (1 + 0.01 * np.sin(2 * np.pi * 5.5 * tt))
        phase = 2 * np.pi * np.cumsum(pitch) / SR
        src = np.sin(phase) + 0.5 * np.sin(2 * phase) + 0.3 * np.sin(3 * phase) + 0.25 * rng.standard_normal(m)
        a = biquad(src, "bp", 650 + 900 * np.minimum(tt / 0.3, 1.0), 2.2)
        e = np.minimum(tt / 0.12, 1.0) * np.exp(-np.maximum(tt - 0.5, 0) / 0.35)
        place(out, a * e, start, 0.5)
    for k in range(28):
        at = rng.uniform(0.5, 2.0)
        clap = biquad(noise(0.06), "bp", rng.uniform(1400, 2600), 1.1) * env_exp(int(0.06 * SR), 0.012, 0.001)
        place(out, clap, at, 0.35)
    return out * np.minimum(t / 0.05, 1.0)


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
    for v in range(3):
        write(os.path.join(sfx, f"songbird_{v + 1}.wav"), sfx_songbird(v), 0.6)
    for v in range(2):
        write(os.path.join(sfx, f"wolf_howl_{v + 1}.wav"), sfx_wolf_howl(v), 0.7)
    write(os.path.join(sfx, "crow.wav"), sfx_crow(), 0.7)
    write(os.path.join(sfx, "owl.wav"), sfx_owl(), 0.6)
    write(os.path.join(sfx, "rain_loop.wav"), sfx_rain(), 0.7, fade=False)
    write(os.path.join(sfx, "thunder.wav"), sfx_thunder(), 0.85)
    write(os.path.join(sfx, "town_bell.wav"), sfx_town_bell(), 0.8)
    write(os.path.join(sfx, "cheer.wav"), sfx_cheer(), 0.7)


if __name__ == "__main__":
    main()
