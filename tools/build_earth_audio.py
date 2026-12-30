#!/usr/bin/env python3
"""Synthesize the Rooted Cave's sounds. Needs numpy only.

    python3 tools/build_earth_audio.py [assets/audio]

Kept apart from build_audio.py so that running it never reshuffles the random
stream behind the sounds that are already approved.
"""
import sys
import wave
import numpy as np

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
rng = np.random.default_rng(303)


def t(sec):
    return np.arange(int(sec * SR)) / SR


def noise(sec):
    return rng.standard_normal(int(sec * SR))


def band(x, lo, hi):
    """Smooth band-pass in the frequency domain."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    gain = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    y = np.fft.irfft(np.fft.rfft(x) * gain, len(x))
    return y / (np.abs(y).max() + 1e-9)


def env(sec, attack, decay):
    x = t(sec)
    return np.minimum(1, x / max(attack, 1e-4)) * np.exp(-np.maximum(0, x - attack) / decay)


def sweep(f0, f1, sec):
    u = np.linspace(0, 1, int(sec * SR))
    return np.sin(2 * np.pi * np.cumsum(f0 * (f1 / f0) ** u) / SR)


def mix(*layers):
    out = np.zeros(max(len(a) for a in layers))
    for a in layers:
        out[:len(a)] += a
    return out


def delay(x, sec):
    return np.concatenate([np.zeros(int(sec * SR)), x])


def clang(freqs, sec, decay):
    return sum(np.sin(2 * np.pi * f * t(sec) + i) * np.exp(-t(sec) * decay * (1 + i * .5)) / (i + 1) for i, f in enumerate(freqs))


def grind(sec, rate, lo, hi):
    """Stone dragged over stone: bursts of grit at an uneven rate."""
    n = int(sec * SR)
    gate = np.zeros(n)
    at = 0.0
    while at < sec:
        i = int(at * SR)
        k = int(rng.uniform(.012, .05) * SR)
        gate[i:i + k] += (np.exp(-np.linspace(0, 4, k)) * rng.uniform(.4, 1))[:max(0, min(k, n - i))]
        at += rng.uniform(.5, 1.5) / rate
    return band(noise(sec) * gate[:n], lo, hi)


def pebbles(sec, count, start=.05):
    out = np.zeros(int(sec * SR))
    for _ in range(count):
        c = clang([rng.uniform(700, 2600), rng.uniform(2600, 4600)], .06, 70) * rng.uniform(.15, .6)
        i = int(rng.uniform(start, sec - .08) * SR)
        out[i:i + len(c)] += c
    return out


def save(name, x, peak=.8):
    x = np.concatenate([x, np.zeros(int(.02 * SR))])
    fade = int(.02 * SR)
    x[-fade:] *= np.linspace(1, 0, fade)
    x = x / np.abs(x).max() * peak
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


# Scales closing over like a drawer of slate, ending in one solid knock.
save("stone_cast", np.tanh(mix(grind(.34, 46, 380, 3200) * np.linspace(.3, 1, int(.34 * SR)), *[delay(clang([410 + k * 60, 930 + k * 80], .10, 40) * .5, .05 + k * .055) for k in range(5)],
     delay(mix(sweep(240, 95, .22) * env(.22, .002, .06) * 1.5, clang([320, 710, 1240], .22, 22)), .30)) * 1.2), .74)
# A blow that stops dead against rock.
save("stone_block", np.tanh(mix(sweep(260, 62, .5) * env(.5, .002, .12) * 1.8, clang([290, 640, 1090, 1730], .5, 13) * .9, band(noise(.3), 500, 4200) * env(.3, .001, .035), pebbles(.7, 14, .1) * .7) * 1.3), .85)
# The floor lets go: mids carry it on phone speakers, lows on anything better.
rumble = band(noise(1.5), 34, 240) * env(1.5, .03, .42) * 1.5 + band(noise(1.5), 240, 950) * env(1.5, .015, .24)
save("quake", np.tanh(mix(sweep(170, 38, .9) * env(.9, .004, .24) * 1.6, rumble, pebbles(1.45, 34, .12) * .6, band(noise(.12), 900, 4800) * env(.12, .001, .02) * .8) * 1.35), .88)
save("slab", np.tanh(mix(grind(.95, 34, 190, 1500) * np.hanning(int(.95 * SR)) * 1.1, delay(mix(sweep(190, 58, .45) * env(.45, .003, .12) * 1.6, band(noise(.3), 300, 2400) * env(.3, .002, .05)), .78), delay(pebbles(.5, 9), .85) * .5) * 1.2), .8)
save("glass", mix(band(noise(.07), 2400, 9000) * env(.07, .001, .014), *[delay(clang([rng.uniform(2300, 5200), rng.uniform(5200, 8200)], .4, rng.uniform(9, 20)) * rng.uniform(.2, .6), rng.uniform(0, .30)) for _ in range(16)]), .6)
