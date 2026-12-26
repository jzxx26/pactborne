#!/usr/bin/env python3
"""Synthesize every Pactborne sound and song from scratch.

    python3 tools/build_audio.py [assets/audio]

No samples or third-party recordings are used. Songs are written into a
circular buffer and reverberated with circular convolution, so note tails wrap
past the end and loops are seamless. Requires numpy, scipy and ffmpeg.
"""
import subprocess
import sys
import wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
rng = np.random.default_rng(2026)


def t(sec):
    return np.arange(int(sec * SR)) / SR


def noise(sec):
    return rng.standard_normal(int(sec * SR))


def filt(x, kind, freq, order=2):
    return sosfilt(butter(order, freq, kind, fs=SR, output="sos"), x)


def sweep(f0, f1, sec, curve=1.0):
    u = np.linspace(0, 1, int(sec * SR)) ** curve
    return np.sin(2 * np.pi * np.cumsum(f0 * (f1 / f0) ** u) / SR)


def env(sec, attack, decay, curve=1.0):
    x = t(sec)
    return np.minimum(1, x / max(attack, 1e-4)) ** curve * np.exp(-np.maximum(0, x - attack) / decay)


def bump(sec, at, width):
    x = t(sec)
    return np.exp(-((x - at) / width) ** 2)


def mix(*layers):
    out = np.zeros(max(len(a) for a in layers))
    for a in layers:
        out[:len(a)] += a
    return out


def delay(x, sec):
    return np.concatenate([np.zeros(int(sec * SR)), x])


def room(x, sec=.5, wet=.25, tone=4200):
    ir = filt(noise(sec) * np.exp(-t(sec) * 6.9 / sec), "lowpass", tone)
    ir /= np.sqrt((ir ** 2).sum())
    n = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    return np.concatenate([x, np.zeros(len(ir))]) + wet * y


def punch(f0, f1, sec, decay):
    """An impact whose weight sits in the mids, where phone speakers live."""
    drive = np.tanh(sweep(f0, f1, sec, .6) * 3.2) * env(sec, .001, decay)
    body = filt(noise(sec), "bandpass", [230, 1300]) * env(sec, .001, decay * .5)
    return drive * .8 + body * 1.5


def save_wav(name, x, peak=.8):
    x = filt(np.asarray(x, float), "highpass", 150, 1)
    x = x - x.mean()
    x = x / np.abs(x).max() * peak
    quiet = np.where(np.abs(x) > .0015)[0]
    x = x[:quiet[-1] + 1]
    n = min(len(x), int(.012 * SR))
    x[-n:] *= np.linspace(1, 0, n)
    x[:40] *= np.linspace(0, 1, 40)
    with wave.open(f"{OUT}/{name}.wav", "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((x * 32767).astype("<i2").tobytes())


# --- Instruments ------------------------------------------------------------
NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(name):
    semi = NOTES[name[0]] + name.count("#") - name.count("b")
    return 440 * 2 ** ((semi + 12 * (int(name[-1]) + 1) - 69) / 12)


def pluck(f, sec=2.6, bright=1.0, spot=.21):
    x = t(sec)
    out = np.zeros_like(x)
    for k in range(1, 24):
        fk = f * k * np.sqrt(1 + .00012 * k * k)
        if fk > 9000:
            break
        out += np.sin(np.pi * k * spot) / k ** (1.25 / bright) * np.sin(2 * np.pi * fk * x + k) * np.exp(-x * (1.1 + .42 * k ** 1.25) * (f / 260) ** .45)
    out += filt(noise(sec), "bandpass", [1500, 5000]) * np.exp(-x * 190) * .05
    return out * np.minimum(1, x / .002)


def bell(f, sec=2.4):
    x = t(sec)
    return sum(a * np.sin(2 * np.pi * f * r * x) * np.exp(-x * d) for r, a, d in
               ((1, 1, 1.7), (2.0, .34, 2.6), (3.01, .18, 4.4), (4.2, .10, 7), (6.8, .05, 12))) * np.minimum(1, x / .002)


def flute(f, sec):
    x = t(sec)
    vib = 1 + .0045 * np.sin(2 * np.pi * 5.1 * x) * np.clip((x - .25) / .5, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    tone = np.sin(ph) + .26 * np.sin(2 * ph + .4) + .10 * np.sin(3 * ph) + .03 * np.sin(4 * ph)
    air = filt(noise(sec), "bandpass", [max(300, f * .9), min(9000, f * 3.2)]) * .045
    shape = np.minimum(1, x / .09) * np.minimum(1, (sec - x) / .16)
    return (tone + air) * np.clip(shape, 0, 1) ** 1.3


def pad(f, sec):
    x = t(sec)
    out = np.zeros_like(x)
    for cents in (-7, -2, 3, 8):
        fd = f * 2 ** (cents / 1200)
        ph = rng.uniform(0, 6.28, 8)
        for k in range(1, 8):
            if fd * k < 3200:
                out += np.sin(2 * np.pi * fd * k * x + ph[k]) / k ** 1.9
    shape = np.clip(np.minimum(x / 1.1, (sec - x) / 1.3), 0, 1)
    return out * np.sin(shape * np.pi / 2) ** 2 / 4


def string(f, sec, bite=1.0):
    x = t(sec)
    out = np.zeros_like(x)
    for cents in (-6, 5):
        fd = f * 2 ** (cents / 1200)
        for k in range(1, 22):
            if fd * k > 6500:
                break
            out += np.sin(2 * np.pi * fd * k * x + k * k) / k * np.exp(-x * k * 1.6 / bite)
    scrape = filt(noise(sec), "bandpass", [900, 3600]) * np.exp(-x * 60) * .16
    return (out * .5 + scrape) * np.minimum(1, x / .008) * np.clip((sec - x) / .05, 0, 1)


def drum(f=62, sec=.9, snap=.5):
    x = t(sec)
    body = np.sin(2 * np.pi * np.cumsum(f * (1 + 1.5 * np.exp(-x * 34))) / SR) * np.exp(-x * 5.2)
    skin = filt(noise(sec), "bandpass", [220, 1500]) * np.exp(-x * 24) * snap * 1.5
    return np.tanh(body * 2.2) * .62 + skin


def shaker(sec=.12):
    return filt(noise(sec), "highpass", 5200) * env(sec, .012, .025)


class Song:
    def __init__(self, beats, bpm):
        self.spb = 60 / bpm
        self.n = int(round(beats * self.spb * SR))
        self.bus = {}

    def add(self, bus, beat, x, gain=1.0, pan=0.0):
        buf = self.bus.setdefault(bus, np.zeros((self.n, 2)))
        start = int(beat * self.spb * SR)
        idx = (start + np.arange(len(x))) % self.n
        a = (pan + 1) * np.pi / 4
        np.add.at(buf, (idx, 0), x * gain * np.cos(a) * 1.414)
        np.add.at(buf, (idx, 1), x * gain * np.sin(a) * 1.414)

    def render(self, sends, sec=2.6, tone=3600):
        dry = np.zeros((self.n, 2))
        wet = np.zeros((self.n, 2))
        for name, (level, send) in sends.items():
            dry += self.bus[name] * level
            wet += self.bus[name] * level * send
        for ch in range(2):
            ir = filt(noise(sec) * np.exp(-t(sec) * 6.9 / sec), "lowpass", tone)
            ir[:int(.018 * SR)] = 0
            ir /= np.sqrt((ir ** 2).sum())
            loop = np.zeros(self.n)
            np.add.at(loop, np.arange(len(ir)) % self.n, ir)
            wet[:, ch] = np.fft.irfft(np.fft.rfft(wet[:, ch]) * np.fft.rfft(loop), self.n)
        return dry + wet


def save_loop(name, x, rms, quality=3, tilt=False):
    x = np.atleast_2d(x.T).T
    # Remove rumble in the frequency domain so the loop point stays seamless.
    spec = np.fft.rfft(x, axis=0)
    f = np.fft.rfftfreq(len(x), 1 / SR)[:, None]
    # Songs: trim weight a phone cannot play and open up the top.
    shelf = (.5 + .5 / (1 + (140 / np.maximum(f, 1)) ** 3)) * (1 + .9 / (1 + (1500 / np.maximum(f, 1)) ** 2)) if tilt else 1
    x = np.fft.irfft(spec * np.clip((f - 18) / 22, 0, 1) * shelf, len(x), axis=0)
    x *= rms / np.sqrt((x ** 2).mean())
    x = np.tanh(x * 1.0) if np.abs(x).max() < .8 else np.tanh(x * 1.1) / 1.1
    raw = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(x.shape[1]), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(quality), f"{OUT}/{name}.ogg"], input=raw, check=True)


# --- Songs: one shared theme in D minor ---------------------------------------
CHORDS = {"Dm": ["D3", "A3", "D4", "F4", "A4"], "Bb": ["Bb2", "F3", "D4", "F4", "Bb4"], "F": ["F2", "C4", "F4", "A4", "C5"],
          "C": ["C3", "G3", "E4", "G4", "C5"], "Gm": ["G2", "D3", "Bb3", "D4", "G4"], "Am": ["A2", "E3", "C4", "E4", "A4"],
          "A": ["A2", "E3", "C#4", "E4", "A4"], "Dsus": ["D3", "A3", "D4", "G4", "A4"]}
# (beat, note, length) over eight bars; the hook every song quotes.
THEME = [(0, "A4", 2), (2, "D5", 1.5), (3.5, "E5", .5), (4, "F5", 2.5), (6.5, "E5", .5), (7, "D5", 1), (8, "C5", 2), (10, "A4", 2),
         (12, "G4", 1.5), (13.5, "A4", 2.3), (16, "Bb4", 2), (18, "D5", 1.5), (19.5, "C5", .5), (20, "A4", 3), (24, "G4", 1.5),
         (25.5, "F4", .5), (26, "E4", 2), (28, "D4", 3.6)]

# Harmony written under the theme, one chord per bar.
THEME_CHORDS = ["Dm", "Bb", "F", "Am", "Gm", "Dm", "Am", "Dm"]


def explore():
    s = Song(96, 74)
    prog = ["Dm", "Dsus"] + THEME_CHORDS + ["Bb", "F", "Gm", "Am", "A", "A"] + THEME_CHORDS
    shapes = [[0, 1, 2, 3, 4, 3, 2, 1], [0, 2, 1, 3, 2, 4, 3, 2], [0, 1, 3, 2, 4, 2, 3, 1]]
    for bar, name in enumerate(prog):
        ch = CHORDS[name]
        shape = shapes[(bar * 5) % 3]
        for i, k in enumerate(shape):
            if bar % 4 == 3 and i in (5, 7) or (bar in (0, 1) and i % 2):
                continue
            s.add("harp", bar * 4 + i * .5 + rng.normal(0, .010), pluck(hz(ch[k]), 2.8, .9 + .15 * (k > 2)), (.62 if i == 0 else .40) * rng.uniform(.82, 1.08), (k - 2) * .22)
        for k in (1, 2, 3):
            s.add("pad", bar * 4 - .4, pad(hz(ch[k]), 4.9 * s.spb), .30, (k - 2) * .5)
        s.add("bass", bar * 4, pluck(hz(ch[0]) / (2 if hz(ch[0]) > 95 else 1), 3.2, .7), .75)
    for b, note, ln in THEME:  # first statement: flute
        s.add("lead", 8 + b if b < 24 else 8 + b, flute(hz(note), ln * s.spb * .96), .30, .12)
    for b, note, ln in [(40, "D5", 3), (43, "C5", 1), (44, "A4", 3), (48, "Bb4", 2), (50, "A4", 1), (51, "G4", 1), (52, "A4", 1.5), (53.5, "G4", .5), (54, "E4", 2), (58, "C#5", 2), (60, "E5", 3)]:
        s.add("bell", b, bell(hz(note), 2.6), .20, -.3)
    for b, note, ln in THEME[:12] + THEME[12:]:  # second: bells an octave up over the return
        s.add("bell", 64 + b, bell(hz(note) * 2, 2.0), .10, .35)
        s.add("lead", 64 + b, flute(hz(note), ln * s.spb * .96), .22, -.1)
    return s.render({"harp": (1, .32), "pad": (.62, .4), "bass": (.8, .12), "lead": (1, .5), "bell": (1, .6)}, 2.8)


def title():
    s = Song(48, 58)
    prog = ["Dm", "Bb"] + THEME_CHORDS + ["Gm", "A"]
    for bar, name in enumerate(prog):
        ch = CHORDS[name]
        for k in (0, 1, 2, 3):
            s.add("pad", bar * 4 - .5, pad(hz(ch[k]), 5.2 * s.spb), .34, (k - 1.5) * .5)
        for i, k in enumerate((0, 2, 3, 4)):
            s.add("harp", bar * 4 + i + (.02 * i), pluck(hz(ch[k]), 3.4, .85), .42 - .05 * i, (k - 2) * .25)
        s.add("low", bar * 4, drum(46, 1.8, .12), .20 if bar % 2 == 0 else .10)
    for b, note, ln in THEME:
        s.add("bell", 8 + b, bell(hz(note), 3.2), .24, .15)
        if b >= 16:
            s.add("lead", 8 + b, flute(hz(note), ln * s.spb * .95), .16, -.25)
    return s.render({"harp": (1, .45), "pad": (.8, .5), "bell": (1, .7), "low": (.9, .3), "lead": (1, .6)}, 3.4, 3200)


def battle():
    s = Song(96, 138)
    prog = ["Dm", "Dm", "Bb", "C", "Dm", "Dm", "Gm", "A"] + THEME_CHORDS + THEME_CHORDS[:4] + ["Gm", "Bb", "A", "A"]
    ost = [0, 0, 1, 0, 2, 0, 1, 0]
    for bar, name in enumerate(prog):
        ch = CHORDS[name]
        low = hz(ch[0]) / (2 if hz(ch[0]) > 125 else 1)
        tones = [low, hz(ch[1]) / (2 if hz(ch[1]) > 250 else 1), low * 2]
        for i, k in enumerate(ost):
            s.add("ost", bar * 4 + i * .5, string(tones[k], .5 * s.spb * 1.05, 1.1), (.62 if i % 4 == 0 else .42) * rng.uniform(.9, 1.05), -.18 + .36 * (i % 2))
        for i, g in [(0, 1), (1.5, .55), (2, .85), (3, .5), (3.5, .7)] if bar % 4 != 3 else [(0, 1), (1, .6), (2, .8), (2.5, .5), (3, .8), (3.25, .6), (3.5, .85), (3.75, .7)]:
            s.add("drum", bar * 4 + i, drum(58 if g > .6 else 78, .8, .6), g * .8, 0 if g > .6 else .3)
        for i in range(8):
            s.add("shake", bar * 4 + i * .5 + .25 * (bar >= 8), shaker(), .10 if i % 2 else .16, .45)
        if bar % 2 == 0:
            for k in (2, 3, 4):
                s.add("pad", bar * 4, pad(hz(ch[k]), 8 * s.spb), .30, (k - 3) * .5)
    for b, note, ln in THEME:  # the theme at double length for urgency over the drums
        s.add("lead", 32 + b, mix(string(hz(note), min(ln * s.spb, 1.4), 2.6), .5 * flute(hz(note), ln * s.spb)), .34, .1)
    for b, note, ln in THEME[:8]:
        s.add("lead", 64 + b, string(hz(note), min(ln * s.spb, 1.4), 2.6), .26, -.2)
    return s.render({"ost": (.75, .16), "drum": (1, .22), "shake": (1, .1), "pad": (.7, .4), "lead": (1, .4)}, 1.7, 4200)


# --- Ambience: noise shaped in the frequency domain is inherently periodic ----
def periodic_noise(sec, shape):
    n = int(sec * SR)
    f = np.fft.rfftfreq(n, 1 / SR)
    x = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * shape(np.maximum(f, 1)), n)
    return x / x.std()


def slow(sec, cycles, depth):
    u = np.arange(int(sec * SR)) / (sec * SR)
    return 1 + depth * sum(np.sin(2 * np.pi * (c * u + rng.random())) for c in cycles) / len(cycles)


def scatter(n, items):
    out = np.zeros(n)
    for at, x in items:
        np.add.at(out, (int(at * SR) + np.arange(len(x))) % n, x)
    return out


def river():
    sec = 14.0
    n = int(sec * SR)
    bed = periodic_noise(sec, lambda f: 1 / (1 + (f / 480) ** 1.5) * np.clip(f / 160, 0, 1)) * slow(sec, (2, 3, 7), .25)
    hiss = periodic_noise(sec, lambda f: np.exp(-(np.log(f / 2600) / .7) ** 2)) * slow(sec, (5, 9, 13), .5)
    drops = []
    for _ in range(330):  # bubbles: short rising chirps
        f = rng.uniform(380, 1500)
        d = rng.uniform(.025, .09)
        drops.append((rng.uniform(0, sec), sweep(f, f * rng.uniform(1.15, 1.7), d) * env(d, .004, d / 3) * rng.uniform(.2, 1)))
    return bed * .5 + hiss * .14 + scatter(n, drops) * .55


def forest():
    sec = 24.0
    n = int(sec * SR)
    wind = periodic_noise(sec, lambda f: 1 / (1 + (f / 300) ** 1.7) * np.clip(f / 90, 0, 1)) * np.clip(slow(sec, (1, 2, 3), .7), .1, 3)
    leaves = periodic_noise(sec, lambda f: np.exp(-(np.log(f / 4200) / .5) ** 2)) * np.clip(slow(sec, (1, 3, 4), .9), 0, 3)
    birds = []
    for at in (1.8, 7.4, 12.9, 19.2):
        base = rng.uniform(2300, 3400)
        for k in range(int(rng.integers(3, 6))):
            f = base * rng.uniform(.9, 1.14)
            d = rng.uniform(.06, .13)
            birds.append((at + k * rng.uniform(.13, .19), sweep(f, f * rng.choice([.82, 1.2]), d) * np.sin(np.pi * t(d) / d) ** 2 * rng.uniform(.3, .6)))
    crickets = []
    for at in np.arange(0, sec, .75):
        if rng.random() < .62:
            for k in range(3):
                crickets.append((at + k * .055, np.sin(2 * np.pi * 4350 * t(.03)) * np.sin(np.pi * t(.03) / .03) * .10))
    far = scatter(n, birds)
    m = n + int(1.6 * SR)
    ir = np.zeros(n); tail = filt(noise(1.6) * np.exp(-t(1.6) * 4.3), "lowpass", 3800); ir[:len(tail)] = tail / np.sqrt((tail ** 2).sum())
    far = far * .4 + np.fft.irfft(np.fft.rfft(far) * np.fft.rfft(ir), n) * .9
    return wind * .30 + leaves * .055 + far * .42 + scatter(n, crickets) * .5


# --- Effects --------------------------------------------------------------------
def whoosh(sec, lo, hi, at=.45, width=.2):
    x = np.zeros(int(sec * SR))
    for k in range(5):
        f = lo * (hi / lo) ** (k / 4)
        x += filt(noise(sec), "bandpass", [f * .8, min(f * 1.3, 18000)]) * bump(sec, sec * (at + (k - 2) * .06), sec * width)
    return x


def clang(freqs, sec, decay):
    x = t(sec)
    return sum(np.sin(2 * np.pi * f * x + i) * np.exp(-x * (decay + i * 2.2)) / (1 + i * .45) for i, f in enumerate(freqs))


def growl(f0, f1, sec, rough):
    x = t(sec)
    f = f0 * (f1 / f0) ** (x / sec) * (1 + .05 * filt(noise(sec), "lowpass", 18) * 8)
    ph = 2 * np.pi * np.cumsum(f) / SR
    saw = sum(np.sin(k * ph) / k for k in range(1, 26))
    flutter = .55 + .45 * np.sin(2 * np.pi * rough * x + 2 * np.sin(2 * np.pi * 3 * x))
    body = filt(saw * flutter, "bandpass", [90, 780]) + .45 * filt(saw * flutter, "bandpass", [900, 1700])
    breath = filt(noise(sec), "bandpass", [300, 2400]) * .16 * flutter
    return np.tanh((body + breath) * 1.6) * np.sin(np.pi * np.clip(x / sec, 0, 1) ** .6) ** .8


def effects():
    for i in range(3):
        d = .16
        grass = filt(noise(d), "bandpass", [900 + i * 150, 5200]) * (bump(d, .022, .014) + .6 * bump(d, .062 + i * .006, .020))
        save_wav(f"step_grass{i}", mix(grass, sweep(120, 70, .06) * env(.06, .002, .018) * .5), .5)
        knock = clang([190 + i * 14, 410 + i * 23, 705], .14, 42)
        save_wav(f"step_wood{i}", mix(knock, filt(noise(.05), "bandpass", [500, 2600]) * env(.05, .001, .010) * .6), .55)
        grit = filt(noise(.10), "bandpass", [1400, 6200]) * (env(.10, .001, .011) + .35 * bump(.10, .05, .016))
        save_wav(f"step_stone{i}", mix(grit, sweep(180 + i * 12, 95, .05) * env(.05, .001, .014) * .8), .5)
    save_wav("tap", mix(clang([720, 1440], .09, 60), filt(noise(.02), "highpass", 3000) * env(.02, .001, .004) * .3), .42)
    save_wav("back", mix(clang([520, 1040], .06, 60), delay(clang([390, 780], .10, 50), .05)), .42)
    save_wav("confirm", room(mix(bell(hz("D5"), .5) * .8, delay(bell(hz("A5"), .8), .07)), .5, .25), .5)
    save_wav("pickup", room(mix(pluck(hz("A5"), .5), delay(pluck(hz("D6"), .7), .06)), .5, .3), .55)
    save_wav("coins", mix(*[delay(clang([f, f * 1.51, f * 2.27], .35, 14) * g, d) for f, g, d in ((2650, 1, 0), (3120, .8, .055), (2890, .6, .12), (3400, .4, .17))]), .42)
    save_wav("heal", room(mix(*[delay(bell(hz(n), 1.2) * .7, i * .07) for i, n in enumerate(("D5", "F5", "A5", "D6"))], whoosh(.8, 1500, 5000, .4, .3) * .10), .9, .45), .55)
    save_wav("swing0", whoosh(.24, 700, 4200, .42), .5)
    save_wav("swing1", whoosh(.24, 950, 5600, .40), .5)
    for i in range(2):
        thud = punch(300 - i * 30, 95, .16, .045)
        crack = filt(noise(.12), "bandpass", [700, 4800]) * env(.12, .001, .018)
        steel = clang([1850 + i * 170, 2790, 4120], .22, 26) * .16
        save_wav(f"hit{i}", np.tanh(mix(thud * 1.5, crack, steel) * 1.3), .78)
    save_wav("wood_hit", np.tanh(mix(clang([240, 530, 860, 1290], .25, 30), filt(noise(.06), "bandpass", [600, 3600]) * env(.06, .001, .012)) * 1.3), .72)
    save_wav("hurt", np.tanh(mix(punch(240, 80, .28, .08) * 1.5, filt(noise(.18), "bandpass", [250, 1900]) * env(.18, .001, .04)) * 1.4), .8)
    save_wav("block", room(mix(clang([610, 1130, 1760, 2610], .4, 15), sweep(180, 80, .12) * env(.12, .001, .04)), .35, .2), .65)
    save_wav("perfect", room(mix(clang([1320, 1980, 2970, 3960, 5290], 1.1, 5.5), bell(hz("A6"), .9) * .5, sweep(200, 80, .10) * env(.10, .001, .03)), .8, .45, 7000), .68)
    save_wav("counter", np.tanh(mix(whoosh(.18, 900, 6000, .4), delay(mix(punch(320, 90, .22, .06) * 1.4, clang([1480, 2220, 3330], .5, 11) * .5), .06)) * 1.3), .8)
    save_wav("dodge", mix(whoosh(.34, 380, 2300, .38, .22), filt(noise(.34), "bandpass", [1200, 4200]) * bump(.34, .27, .03) * .5), .5)
    save_wav("claw", mix(whoosh(.26, 480, 3000, .34, .17), *[delay(filt(noise(.09), "bandpass", [1500, 6000]) * env(.09, .004, .022) * .7, .06 + k * .025) for k in range(3)]), .6)
    save_wav("slam", np.tanh(mix(punch(190, 52, .6, .16) * 1.7, filt(noise(.5), "lowpass", 900) * env(.5, .002, .10) * 1.2, *[delay(filt(noise(.05), "bandpass", [900, 3500]) * env(.05, .001, .01) * .25, rng.uniform(.08, .4)) for _ in range(9)]) * 1.2), .85)
    save_wav("growl", growl(92, 128, .62, 27), .6)
    save_wav("roar", room(growl(62, 88, 1.0, 19), .6, .25, 1800), .78)
    save_wav("creak", filt(sum(np.sign(np.sin(2 * np.pi * np.cumsum(38 + 34 * t(.5) + 9 * np.sin(17 * t(.5))) / SR)) * a for a in (1,)), "bandpass", [420, 1500]) * np.sin(np.pi * t(.5) / .5), .4)
    rush = .85
    crackle = np.zeros(int(rush * SR))
    for _ in range(34):
        i = int(rng.uniform(.08, .75) * SR); c = filt(noise(.012), "highpass", 1800) * env(.012, .0005, .002)
        crackle[i:i + len(c)] += c[:len(crackle) - i] * rng.uniform(.5, 2)
    save_wav("fire_cast", np.tanh(mix(filt(noise(rush), "bandpass", [130, 1300]) * bump(rush, .24, .17) * 1.6, whoosh(rush, 500, 2600, .32, .20) * .7, crackle * .7) * 1.3), .72)
    save_wav("fire_hit", np.tanh(mix(punch(200, 60, .5, .12) * 1.3, filt(noise(.7), "bandpass", [150, 2200]) * env(.7, .004, .15), crackle * .5) * 1.2), .8)
    save_wav("forge", room(mix(*[delay(clang([880 * m, 1390 * m, 2210 * m, 3480 * m], .7, 9) * g, d) for d, g, m in ((0, .7, 1), (.24, .8, 1.02), (.5, 1, 1.06))]), .7, .35), .6)
    def chord(rows, gap):
        return mix(*[delay(mix(bell(hz(n), 2.2) * .5, pluck(hz(n), 2.2) * .8), i * gap) for i, n in enumerate(rows)])
    save_wav("victory", room(mix(chord(("D4", "A4", "D5", "F#5", "A5", "D6"), .10), delay(drum(58, 1.0) * .7, 0), delay(drum(58, 1.2) * .9, .5), delay(chord(("G5", "A5", "D6"), .0) * .5, .62)), 1.6, .45), .72)
    save_wav("defeat", room(mix(delay(pluck(hz("D4"), 2.2), 0), delay(pluck(hz("C4"), 2.2), .32), delay(pluck(hz("Bb3"), 2.2), .64), delay(mix(pluck(hz("A3"), 2.8), pluck(hz("D3"), 2.8)), 1.0), delay(drum(44, 1.6, .2) * .8, 1.0)), 1.8, .5), .62)
    rise = 2.4
    save_wav("awaken", room(np.tanh(mix(whoosh(rise, 200, 3600, .62, .24) * .8, sweep(73.4, 146.8, rise) * bump(rise, 1.6, .7) * .7, delay(mix(drum(41, 2.0, .7) * 1.6, chord(("D4", "A4", "D5", "F5", "A5"), .05)), 1.6))), 1.9, .5), .8)


effects()
save_loop("explore", explore(), .085, tilt=True)
save_loop("title", title(), .085, tilt=True)
save_loop("battle", battle(), .120, tilt=True)
save_loop("river", river(), .10, 2)
save_loop("forest", forest(), .07, 2)


def water_effects():
    d = .95
    wash = filt(noise(d), "bandpass", [240, 2600]) * bump(d, .30, .20) * 1.4 + filt(noise(d), "bandpass", [1800, 7500]) * bump(d, .42, .20) * .55
    drops = np.zeros(int(d * SR))
    for _ in range(16):
        i = int(rng.uniform(.25, .82) * SR)
        c = sweep(rng.uniform(420, 900), rng.uniform(1100, 1900), .05) * env(.05, .002, .014)
        drops[i:i + len(c)] += c[:len(drops) - i] * rng.uniform(.2, .6)
    save_wav("tide_cast", room(np.tanh(mix(wash, sweep(110, 210, d) * bump(d, .28, .16) * .6, drops) * 1.2), .6, .25), .7)
    save_wav("tide_hit", np.tanh(mix(punch(170, 58, .5, .12) * 1.3, filt(noise(.7), "bandpass", [300, 3800]) * env(.7, .006, .17), delay(drops[:int(.5 * SR)], .05)) * 1.2), .78)
    save_wav("wheel", mix(filt(sum(np.sign(np.sin(2 * np.pi * np.cumsum(30 + 16 * t(1.1) + 7 * np.sin(13 * t(1.1))) / SR)) * a for a in (1,)), "bandpass", [260, 1300]) * np.sin(np.pi * t(1.1) / 1.1) * .7, delay(clang([330, 610, 990], .4, 16), .95)), .5)


water_effects()
