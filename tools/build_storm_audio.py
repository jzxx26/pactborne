#!/usr/bin/env python3
"""Synthesize the Trial Hall's sounds. Needs numpy only.

    python3 tools/build_storm_audio.py [assets/audio]

Kept apart from build_audio.py so that running it never reshuffles the random
stream behind the sounds that are already approved.
"""
import sys
import wave
import numpy as np

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
rng = np.random.default_rng(404)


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


def crackle(sec, rate, lo, hi):
    """Electric spitting: very short bursts at an uneven rate."""
    n = int(sec * SR)
    gate = np.zeros(n)
    at = 0.0
    while at < sec:
        i = int(at * SR)
        k = int(rng.uniform(.002, .012) * SR)
        gate[i:i + k] += (np.exp(-np.linspace(0, 4, k)) * rng.uniform(.4, 1))[:max(0, min(k, n - i))]
        at += rng.uniform(.5, 1.5) / rate
    return band(noise(sec) * gate[:n], lo, hi)


def buzz(f, sec, rough=.35):
    """A mains-like tone with a torn edge, the sound of something holding charge."""
    x = t(sec)
    wob = 1 + rough * np.sin(2 * np.pi * 47 * x) * np.sin(2 * np.pi * 7.3 * x + 1)
    return np.tanh(3 * np.sin(2 * np.pi * f * x) * wob) * .6 + .3 * np.sin(2 * np.pi * f * 3.01 * x) + .2 * np.sin(2 * np.pi * f * 5.02 * x)


def bell(f, sec, decay=1.5):
    """Struck bronze: a hum below, a minor third above, and partials that die first."""
    x = t(sec)
    parts = [(.5, .55, .6), (1, 1, 1), (1.19, .7, 1.3), (1.5, .45, 1.7), (2, .6, 2.1), (2.67, .3, 3), (4.1, .2, 4.4), (5.4, .12, 6)]
    out = sum(a * np.sin(2 * np.pi * f * r * x + i) * np.exp(-x * d / decay) for i, (r, a, d) in enumerate(parts))
    return out * np.minimum(1, x / .002) + band(noise(sec), 1800, 6000) * np.exp(-x * 160) * .5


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


# A snap with a tail: bright first, then the ring of whatever it touched.
save("jolt_cast", np.tanh(mix(band(noise(.05), 1800, 9000) * env(.05, .0005, .012) * 1.6, sweep(2600, 320, .16) * env(.16, .001, .05), crackle(.34, 130, 1500, 8500) * env(.34, .002, .11) * 1.1, buzz(148, .26) * env(.26, .002, .07) * .5) * 1.3), .74)
save("jolt_hit", np.tanh(mix(sweep(900, 110, .2) * env(.2, .001, .05) * 1.2, band(noise(.16), 700, 6000) * env(.16, .001, .03), crackle(.45, 90, 1200, 7000) * env(.45, .004, .15) * .7) * 1.4), .82)
# Down on the slate, close enough to taste.
save("bolt", np.tanh(mix(band(noise(.09), 1200, 9500) * env(.09, .0004, .02) * 1.9, sweep(420, 52, .7) * env(.7, .002, .16) * 1.5, band(noise(1.1), 60, 700) * env(1.1, .01, .28) * 1.3, delay(crackle(.5, 60, 1400, 7000) * env(.5, .01, .17) * .5, .06)) * 1.5), .9)
# The same storm, further away and through glass.
far = band(noise(3.2), 38, 260) * env(3.2, .16, .85) * (1 + .5 * np.sin(2 * np.pi * 1.7 * t(3.2)) * np.sin(2 * np.pi * .9 * t(3.2)))
save("thunder", np.tanh(mix(far * 1.5, delay(band(noise(1.6), 90, 620) * env(1.6, .05, .42) * .8, .12)) * 1.2), .8)
# Something filling up. It climbs for as long as there is still time to stop it.
n = int(1.55 * SR)
rise = np.linspace(0, 1, n)
climb = np.sin(2 * np.pi * np.cumsum(92 * 4.6 ** (rise ** 1.3)) / SR)
save("gather", np.tanh(climb * 2.6) * .55 * rise ** .8 + crackle(1.55, 70, 1500, 8000)[:n] * rise ** 1.6 * .8 + band(noise(1.55), 200, 1400) * rise ** 2 * .35, .72)
save("discharge", np.tanh(mix(band(noise(.2), 900, 9000) * env(.2, .0005, .05) * 1.7, sweep(700, 40, 1.1) * env(1.1, .002, .26) * 1.5, band(noise(1.3), 50, 900) * env(1.3, .006, .34) * 1.5, crackle(1.1, 90, 1300, 8000) * env(1.1, .01, .34) * .8) * 1.6), .92)
save("ring", bell(392, 2.6), .62)
save("toll", np.tanh(bell(147, 3.4, 2.1) * .9), .78)
# Feathers: three soft pushes of air, and for a dive one long tear of it.
save("flap", mix(*[delay(band(noise(.13), 260, 1900) * np.hanning(int(.13 * SR)) * (1 - .2 * k), k * .12) for k in range(3)]), .5)
dive = np.linspace(0, 1, int(.42 * SR))
save("dive", mix(band(noise(.42), 700, 5200) * dive ** 2.2 * np.minimum(1, (1 - dive) * 14), sweep(1500, 2600, .16) * env(.16, .01, .05) * .35), .66)
save("spark", mix(crackle(.5, 120, 1900, 9000) * np.hanning(int(.5 * SR)), buzz(196, .4) * env(.4, .03, .12) * .3, delay(bell(1175, .5, .4) * .25, .16)), .5)
save("switch", mix(clang([1250, 2100, 3350], .14, 42), delay(clang([760, 1680, 2900], .2, 30) * .8, .07), band(noise(.03), 1500, 6000) * env(.03, .0005, .006)), .5)
# Rain on a glass roof, cut so that the end meets the beginning.
long = 7.0
body = band(noise(long), 420, 5200) * .5 + band(noise(long), 140, 900) * .32
drops = np.zeros(int(long * SR))
for _ in range(420):
    d = clang([rng.uniform(900, 2400), rng.uniform(2400, 5200)], .05, rng.uniform(60, 110)) * rng.uniform(.05, .42)
    i = int(rng.uniform(0, long - .06) * SR)
    drops[i:i + len(d)] += d
loop = body + drops * .8
fold = int(.8 * SR)
mixin = np.linspace(0, 1, fold)
loop[:fold] = loop[:fold] * np.sqrt(mixin) + loop[-fold:] * np.sqrt(1 - mixin)
loop = loop[:-fold][::2]
SR = SR // 2
loop = loop / np.abs(loop).max() * .5
with wave.open(f"{OUT}/rain.wav", "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((loop * 32767).astype("<i2").tobytes())
