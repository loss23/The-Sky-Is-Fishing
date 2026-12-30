#!/usr/bin/env python3
"""Writes and plays every song on the radio. All of it is original, and all of it is made from arithmetic.

Setup:  pip install numpy scipy soundfile, and ffmpeg on the path.
Run:    python extras/music/make.py            (from the project folder; add a song's name to redo only that one)
"""
import os, subprocess, sys, tempfile
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "radio")
hz = lambda m: 440.0 * 2 ** ((m - 69) / 12)


def filt(x, f, kind="low", order=2):
    return sosfilt(butter(order, np.clip(np.array(f) / (SR / 2), 1e-4, .99), kind, output="sos"), x)


def env(n, a, d, s, r, hold):
    """Attack, decay, sustain level, release. hold is when the key comes up."""
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-4), s + (1 - s) * np.exp(-(t - a) / max(d, 1e-4)))
    return e * np.where(t > hold, np.exp(-(t - hold) / max(r, 1e-4)), 1) * np.minimum(1, (n - np.arange(n)) / 300)


def saw(f, t, ph=0.0, top=9000):
    """Stacked sines, so nothing above hearing folds back down."""
    k = np.arange(1, min(int(top / f), 60) + 1)[:, None]
    return (np.sin(2 * np.pi * k * (f * t[None] + ph)) / k).sum(0) * .6


# ------------------------------------------------------------------ instruments: (note, seconds, loudness, rng)

def epiano(m, d, v, g):
    n = int((d + .7) * SR); t = np.arange(n) / SR; f = hz(m)
    x = np.sin(2 * np.pi * f * t + 1.5 * v * np.exp(-t * 3.2) * np.sin(2 * np.pi * f * t)) + .12 * np.exp(-t * 13) * np.sin(2 * np.pi * f * 7.02 * t)
    return x * env(n, .004, 1.3, .12, .16, d) * v

def piano(m, d, v, g):
    n = int((d + .5) * SR); t = np.arange(n) / SR; f = hz(m); x = np.zeros(n)
    for k in range(1, 11):
        fk = f * k * np.sqrt(1 + .0004 * k * k)
        if fk < 14000: x += np.sin(2 * np.pi * fk * t + k) * np.exp(-t * (1.1 + .55 * k) * (f / 260) ** .4) / k ** (1.25 + .5 * (1 - v))
    return x * env(n, .002, 9, .9, .09, d) * v * .8

def pluck(m, d, v, g, bright=.5, damp=.996):
    """A plucked string: noise going round a delay line."""
    f = hz(m); n = int((d + .35) * SR); p = SR / f; size = int(p)
    burst = filt(g.uniform(-1, 1, size + 200), 1500 + 9000 * bright)[200:]
    out = np.zeros(n); line = burst.copy(); pos = 0
    while pos < n:
        take = min(size, n - pos); out[pos:pos + take] = line[:take]
        line = damp * .5 * (line + np.roll(line, 1)); pos += size
    # The delay line is a whole number of samples, so bend the result into tune.
    at = np.arange(n) * (size + .5) / p; at = at[at < n - 1]
    y = np.interp(at, np.arange(n), out); y = np.pad(y, (0, n - len(y)))
    return y * env(n, .001, 9, 1, .07, d) * v * 1.5

def surf(m, d, v, g):
    x = pluck(m, d, v, g, .9, .998)
    return np.tanh(x * 2.4) * .55

def crunch(m, d, v, g):
    x = sum(pluck(m + i, d, v, g, .7, .999) for i in (0, 7, 12))
    return filt(filt(np.tanh(x * 5), 3600), 90, "high") * .45

def bass(m, d, v, g):
    n = int((d + .12) * SR); t = np.arange(n) / SR; f = hz(m)
    return (np.sin(2 * np.pi * f * t) + .45 * np.sin(4 * np.pi * f * t) * np.exp(-t * 5) + .2 * np.sin(6 * np.pi * f * t) * np.exp(-t * 9)) * env(n, .005, .9, .45, .05, d) * v

def upright(m, d, v, g):
    x = pluck(m, d, v, g, .12, .997); n = len(x); t = np.arange(n) / SR
    return filt(x, 1300) * .9 + np.sin(2 * np.pi * hz(m) * t) * np.exp(-t * 2.6) * env(n, .004, 9, 1, .06, d) * v * .6

def synbass(m, d, v, g):
    n = int((d + .08) * SR); t = np.arange(n) / SR; f = hz(m)
    x = saw(f, t, 0, 2600) + saw(f * 1.006, t, .3, 2600)
    e = env(n, .003, .16, .35, .04, d)
    return (filt(x, 420) * .7 + filt(x, 1700) * e * .35) * e * v + np.sin(2 * np.pi * f * t) * e * v * .4

def pad(m, d, v, g):
    n = int((d + .9) * SR); t = np.arange(n) / SR; f = hz(m)
    x = sum(saw(f * q, t, g.random(), 5000) for q in (.994, 1, 1.0065))
    return filt(x, 1500) * env(n, .35, 9, 1, .35, d) * v * .3

def lead(m, d, v, g):
    n = int((d + .3) * SR); t = np.arange(n) / SR; f = hz(m)
    wob = .0045 * np.sin(2 * np.pi * 5.4 * t) * np.clip(t * 3 - .5, 0, 1); ph = np.cumsum(f * (1 + wob)) / SR
    x = sum(np.sin(2 * np.pi * k * ph) / k + np.sin(2 * np.pi * k * ph * 1.005 + k) / k for k in range(1, max(2, min(24, int(9000 / f)))))
    return filt(x, 4200) * env(n, .012, .5, .7, .1, d) * v * .32

def reed(m, d, v, g):
    """An accordion: three reeds that don't quite agree."""
    n = int((d + .12) * SR); t = np.arange(n) / SR; f = hz(m); x = np.zeros(n)
    for q, a in ((1, 1), (1.0062, .8), (.5, .35)):
        for k in range(1, 15):
            if f * q * k < 9000: x += a * np.sin(2 * np.pi * f * q * k * t + k * q) * (1 / k ** .95) * (1.25 if k % 2 else .7)
    return filt(x, 3800) * env(n, .03, 9, 1, .045, d) * v * .24 * (1 + .06 * np.sin(2 * np.pi * 5.6 * t))

def fiddle(m, d, v, g):
    n = int((d + .1) * SR); t = np.arange(n) / SR; f = hz(m)
    wob = .006 * np.sin(2 * np.pi * 5.8 * t) * np.clip(t * 4 - .4, 0, 1); ph = np.cumsum(f * (1 + wob)) / SR
    x = sum(np.sin(2 * np.pi * k * ph + k) / k for k in range(1, max(2, min(30, int(10000 / f)))))
    x = x + .9 * filt(x, [900, 1500], "band") + .7 * filt(x, [2500, 3600], "band")
    return x * env(n, .04, 9, 1, .05, d) * v * .3

def muted(m, d, v, g):
    """A horn with a hat over it."""
    n = int((d + .12) * SR); t = np.arange(n) / SR; f = hz(m)
    wob = .005 * np.sin(2 * np.pi * 5 * t) * np.clip(t * 2.5 - .5, 0, 1); ph = np.cumsum(f * (1 + wob - .02 * np.exp(-t * 40))) / SR
    x = sum(np.sin(2 * np.pi * k * ph) / k ** .8 for k in range(1, max(2, min(22, int(9000 / f)))))
    return (filt(x, [900, 2600], "band") + .25 * filt(x, 900)) * env(n, .03, .4, .75, .06, d) * v * .5

def bell(m, d, v, g):
    n = int((d + 1.2) * SR); t = np.arange(n) / SR; f = hz(m)
    return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 3.98 * t) * np.exp(-t * 7)) * np.exp(-t * 3) * v * env(n, .002, 9, 1, .5, d + .5)


# ------------------------------------------------------------------ drums: (loudness, rng)

def kick(v, g, deep=48, long=.28):
    n = int(long * 2 * SR); t = np.arange(n) / SR
    return np.tanh(np.sin(2 * np.pi * (deep * t + 110 / 32 * (1 - np.exp(-t * 32)))) * np.exp(-t / long * 1.9) * 1.6) * v * .9
def snare(v, g, tone=185):
    n = int(.26 * SR); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * tone * t) * np.exp(-t * 26) * .6 + filt(g.normal(0, 1, n), 1500, "high") * np.exp(-t * 17) * .36) * v
def gated(v, g):
    n = int(.34 * SR); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * 165 * t) * np.exp(-t * 16) * .6 + filt(g.normal(0, 1, n), [500, 7000], "band") * np.where(t < .2, .5, .5 * np.exp(-(t - .2) * 45))) * v
def hat(v, g, long=.04):
    n = int(long * 6 * SR); return filt(g.normal(0, 1, n), 7500, "high") * np.exp(-np.arange(n) / SR / long) * v * .35
def openhat(v, g): return hat(v, g, .16)
def ride(v, g):
    n = int(.6 * SR); t = np.arange(n) / SR
    return (sum(np.sin(2 * np.pi * f * t + f) for f in (3127, 4211, 5417, 6841)) * .05 * np.exp(-t * 7) + filt(g.normal(0, 1, n), 6500, "high") * np.exp(-t * 9) * .12) * v
def brush(v, g):
    n = int(.22 * SR); t = np.arange(n) / SR; return filt(g.normal(0, 1, n), [1200, 7000], "band") * np.sin(np.pi * np.clip(t / .22, 0, 1)) ** 2 * v * .2
def rim(v, g):
    n = int(.08 * SR); t = np.arange(n) / SR; return (np.sin(2 * np.pi * 820 * t) + np.sin(2 * np.pi * 1730 * t) * .5) * np.exp(-t * 70) * v * .4
def clap(v, g):
    n = int(.22 * SR); t = np.arange(n) / SR
    return filt(g.normal(0, 1, n), [900, 5000], "band") * (np.exp(-((t % .011) * 220)) * (t < .033) + np.exp(-(t - .033).clip(0) * 26) * (t >= .033)) * v * .7
def tom(v, g, f=95):
    n = int(.4 * SR); t = np.arange(n) / SR; return np.sin(2 * np.pi * (f * t + 3 * (1 - np.exp(-t * 20)))) * np.exp(-t * 9) * v * .8


# ------------------------------------------------------------------ the desk

class Song:
    def __init__(s, name, bpm, bars, seed, swing=0.0, beats=4, human=.006):
        s.name, s.beat, s.bars, s.beats, s.swing, s.human = name, 60 / bpm, bars, beats, swing, human
        s.g = np.random.default_rng(seed); s.size = int((bars * beats * s.beat + 3.0) * SR); s.tracks = {}; s.keep = {}
    def when(s, bar, beat):
        """Swing pushes every second eighth late."""
        whole = np.floor(beat); part = beat - whole
        part = part * (1 + s.swing) if part <= .5 else .5 * (1 + s.swing) + (part - .5) * (1 - s.swing)
        return ((bar * s.beats) + whole + part) * s.beat
    def put(s, track, sound, at):
        i = int(max(at, 0) * SR); j = min(i + len(sound), s.size)
        if i < s.size: s.tracks.setdefault(track, np.zeros(s.size))[i:j] += sound[:j - i]
    def note(s, track, voice, m, bar, beat, beats, v=.7):
        s.put(track, voice(m, beats * s.beat, v * s.g.uniform(.88, 1.08), s.g), s.when(bar, beat) + s.g.normal(0, s.human))
    def hit(s, track, drum, bar, beat, v=.8, **k):
        s.put(track, drum(v * s.g.uniform(.88, 1.08), s.g, **k), s.when(bar, beat) + s.g.normal(0, s.human * .5))
    def mix(s, desk, room=1.2, wet=.12, tone=None, crackle=0.0, wow=0.0, drive=1.0):
        """desk is track: (loudness, left to right, how much echo, how much room)."""
        t = np.arange(int(room * SR)) / SR; out = np.zeros((2, s.size)); send = np.zeros((2, s.size))
        for name, x in s.tracks.items():
            loud, pan, echo, far = desk[name]; x = x * loud
            lr = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)])[:, None] * x * 1.2
            if echo:
                gap = int(s.beat * .75 * SR); y = x
                for k in range(1, 5):
                    y = filt(np.pad(y, (gap, 0))[:s.size], 3200) * echo; lr[k % 2] += y
            out += lr; send += lr * far
        for c in (0, 1):
            tail = filt(s.g.normal(0, 1, len(t)), [250, 5200], "band") * np.exp(-t / room * 6.5); tail /= np.sqrt((tail ** 2).sum())
            out[c] += fftconvolve(send[c], tail)[:s.size] * wet * 5
        if wow:
            at = np.arange(s.size); drift = wow * SR * (np.sin(2 * np.pi * .55 * at / SR) + .4 * np.sin(2 * np.pi * 3.7 * at / SR) * .3)
            out = np.array([np.interp(at + drift, at, c) for c in out])
        if tone: out = np.array([filt(c, tone) for c in out])
        if crackle:
            dust = np.zeros(s.size); spots = s.g.integers(0, s.size, int(s.size / SR * 9)); dust[spots] = s.g.uniform(-1, 1, len(spots)) * s.g.random(len(spots)) ** 3
            out += filt(dust, [900, 6000], "band") * crackle * 6 + filt(s.g.normal(0, 1, s.size), [300, 5000], "band") * crackle * .035
        out = np.array([filt(c, 32, "high") for c in out]); out /= np.percentile(np.abs(out), 99.7) / .62
        out = np.tanh(out * drive) / np.tanh(drive)
        fade = int(2.6 * SR); out[:, -fade:] *= np.linspace(1, 0, fade) ** 1.5
        os.makedirs(OUT, exist_ok=True)
        import soundfile
        with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
            soundfile.write(raw.name, out.T * .9, SR)
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw.name, "-af", f"loudnorm=I=-17:TP=-1.5:LRA=9,aresample={SR}", "-c:a", "libvorbis", "-q:a", "2.5", os.path.join(OUT, s.name + ".ogg")], check=True)


SCALES = {"major": [0, 2, 4, 5, 7, 9, 11], "minor": [0, 2, 3, 5, 7, 8, 10], "dorian": [0, 2, 3, 5, 7, 9, 10], "mixo": [0, 2, 4, 5, 7, 9, 10], "penta": [0, 2, 4, 7, 9], "minpenta": [0, 3, 5, 7, 10], "blues": [0, 3, 5, 6, 7, 10], "phryg": [0, 1, 4, 5, 7, 8, 10]}


def tune(g, chords, key, scale, rhythm, low, high, start=None):
    """A melody for some chords: chord notes on the strong beats, steps in between. rhythm is a list per bar of (beat, length)."""
    notes = [m for m in range(low, high + 1) if (m - key) % 12 in SCALES[scale]]
    at = start or notes[len(notes) // 2]; out = []; way = 1
    for bar, chord in enumerate(chords):
        tones = [m for m in notes if (m - chord[0]) % 12 in [c % 12 for c in chord[1]]] or notes
        for beat, long in rhythm[bar % len(rhythm)]:
            if beat % 2 == 0 or long >= 1.5:
                near = sorted(tones, key=lambda m: abs(m - at) + (2.5 if m == at else 0) + g.random() * 2); m = near[0]
            else:
                if g.random() < .3 or at >= notes[-2] or at <= notes[1]: way = -1 if at > (low + high) / 2 else 1
                i = min(range(len(notes)), key=lambda q: abs(notes[q] - at)); m = notes[int(np.clip(i + way * (1 if g.random() < .8 else 2), 0, len(notes) - 1))]
            out.append((bar, beat, long, m)); at = m
    return out


def voiced(root, kind, low):
    """Close notes of a chord, the lowest one at or above low."""
    return sorted(low + (root + k - low) % 12 + (12 if k >= 24 else 0) for k in kind)


M7, m7, D7, m9, M9 = [0, 4, 7, 11], [0, 3, 7, 10], [0, 4, 7, 10], [0, 3, 7, 10, 14], [0, 4, 7, 11, 14]
MAJ, MIN = [0, 4, 7], [0, 3, 7]


# ------------------------------------------------------------------ 1: slow and warm

def lofi(name, bpm, seed, key, prog, scale, rhythm, other):
    s = Song(name, bpm, 28, seed, swing=.17, human=.011)
    hook = tune(s.g, prog, key, scale, rhythm, 67, 84); alt = tune(s.g, other, key, scale, rhythm[::-1], 69, 86)
    for bar in range(28):
        part = bar // 4; bridge = part == 4; ch = (other if bridge else prog)[bar % 4]
        for m in voiced(ch[0], ch[1], 55):
            s.note("keys", epiano, m, bar, 0, 1.6, .5); s.note("keys", epiano, m, bar, 2.5, 1.3, .36)
        s.note("bass", bass, ch[0] - 24 if ch[0] > 64 else ch[0] - 12 if ch[0] > 52 else ch[0], bar, 0, 1.4, .9)
        s.note("bass", bass, (ch[0] - 24 if ch[0] > 64 else ch[0] - 12 if ch[0] > 52 else ch[0]) + (7 if bar % 2 else 0), bar, 2.5, 1.1, .7)
        if part > 0 and bar < 27:
            for b in (0, 2.5) if bar % 2 == 0 else (0, 1.75, 2.5): s.hit("kick", kick, bar, b, .85)
            for b in (1, 3): s.hit("snare", snare, bar, b, .6, tone=205)
            for b in np.arange(0, 4, .5): s.hit("hat", hat, bar, b, .55 if b % 1 else .32)
        line = alt if bridge else hook
        if part in (1, 2, 4, 5) or (part == 6 and bar < 26):
            for q, beat, long, m in line:
                if q == bar % 4: s.note("tune", bell if part == 5 else epiano, m + (0 if part != 2 else 0), bar, beat, long, .62)
    s.mix({"keys": (.5, -.15, 0, .6), "bass": (.52, 0, 0, 0), "kick": (.72, 0, 0, .05), "snare": (.85, .06, 0, .4), "hat": (1.0, .3, 0, .1), "tune": (.72, .22, .32, .8)}, 1.6, .1, 8500, .05, .0011, 1.2)


# ------------------------------------------------------------------ 2: loud and salty

def rock(name, bpm, seed, key, prog, scale, rhythm, other):
    s = Song(name, bpm, 48, seed, human=.005)
    hook = tune(s.g, prog, key, scale, rhythm, 62, 79); alt = tune(s.g, other, key, scale, rhythm[::-1], 67, 84)
    for bar in range(48):
        part = bar // 8; chorus = part in (2, 4, 5); ch = (other if chorus else prog)[bar % 4]
        low = 40 + (ch[0] - 40) % 12
        for b in np.arange(0, 4, .5): s.note("bass", bass, low - 12 + (12 if b in (1.5, 3.5) and bar % 2 else 0), bar, b, .42, .85)
        if chorus:
            for b, long in ((0, 1.4), (1.5, .9), (2.5, 1.4)): s.note("gtr", crunch, low, bar, b, long, .7)
        elif part > 0:
            for b in np.arange(0, 4, .5): s.note("chug", crunch, low, bar, b, .2, .5 if b % 2 else .7)
        for b in (0, 2, 2.5) if bar % 2 == 0 else (0, .5, 2): s.hit("kick", kick, bar, b, .95, deep=52, long=.2)
        if part or bar >= 4:
            for b in (1, 3): s.hit("snare", snare, bar, b, .95)
        for b in np.arange(0, 4, .5): s.hit("hat", ride if chorus else hat, bar, b, .75 if b % 1 == 0 else .5)
        if bar % 8 == 7:
            for i, b in enumerate((2, 2.25, 2.5, 2.75, 3, 3.25, 3.5, 3.75)): s.hit("tom", tom, bar, b, .8, f=150 - i * 10)
        if bar % 8 == 0: s.hit("crash", openhat, bar, 0, 1.6); s.hit("crash", ride, bar, 0, 1.8)
        if part != 3 or bar % 8 > 3:
            for q, beat, long, m in alt if chorus else hook:
                if q == bar % 4:
                    s.note("lead", surf, m, bar, beat, long, .8)
                    if long >= 1.5 and not chorus:   # the tremolo-picked long notes that make it surf
                        for k in np.arange(beat, beat + long, .25): s.note("lead", surf, m, bar, k, .22, .5)
    s.mix({"bass": (.36, 0, 0, 0), "gtr": (.85, -.45, 0, .2), "chug": (.62, .45, 0, .15), "kick": (.52, 0, 0, .05), "snare": (.85, .05, 0, .35), "hat": (.5, .35, 0, .1), "tom": (.7, -.2, 0, .3), "crash": (.6, -.4, 0, .4), "lead": (1.25, .1, .25, .9)}, 1.8, .1, 11000, 0, 0, 1.5)


# ------------------------------------------------------------------ 3: dancing on a deck

def folk(name, bpm, seed, key, prog, scale, rhythm, other, beats):
    bars = 48 if beats == 4 else 64
    s = Song(name, bpm, bars, seed, swing=.08, beats=beats, human=.008)
    hook = tune(s.g, prog, key, scale, rhythm, 67, 84); alt = tune(s.g, other, key, scale, rhythm[::-1], 69, 86); n = len(prog)
    for bar in range(bars):
        part = bar // 8; b2 = part % 4 == 2; ch = (other if b2 else prog)[bar % n]; low = 40 + (ch[0] - 40) % 12
        s.note("bass", upright, low, bar, 0, .9, .95)
        if beats == 4: s.note("bass", upright, low + 7 if low < 45 else low - 5, bar, 2, .9, .85)
        for b in ((1, 3) if beats == 4 else (1, 2)):
            for m in voiced(ch[0], ch[1], 57):
                s.note("chop", reed, m, bar, b, .3, .5); s.note("strum", pluck, m, bar, b + .02 * (m % 4), .4, .4)
        for b in range(beats):
            s.hit("stomp", kick, bar, b, .8 if b == 0 else .35, deep=60, long=.12)
            if part and ((beats == 4 and b % 2 == 1) or (beats == 3 and b)): s.hit("clap", clap, bar, b, .5)
            if part > 1: s.hit("shake", hat, bar, b + .5, .5)
        for q, beat, long, m in alt if b2 else hook:
            if q == bar % n:
                if part % 4 in (0, 1, 2): s.note("reed", reed, m, bar, beat, long * .92, .8)
                if part % 4 in (1, 3) or part >= 5: s.note("fiddle", fiddle, m + (12 if m < 74 and part % 4 == 3 else 0), bar, beat, long * .95, .62)
    s.mix({"bass": (.8, 0, 0, .05), "chop": (.4, -.3, 0, .3), "strum": (.5, .4, 0, .3), "stomp": (.7, 0, 0, .2), "clap": (.45, .2, 0, .5), "shake": (.35, -.4, 0, .1), "reed": (.62, -.12, 0, .6), "fiddle": (.55, .3, 0, .8)}, .9, .1, 10500, 0, 0, 1.2)


# ------------------------------------------------------------------ 4: headlights on water

def wave(name, bpm, seed, key, prog, scale, rhythm, other):
    s = Song(name, bpm, 40, seed, human=.002)
    hook = tune(s.g, prog, key, scale, rhythm, 69, 86); alt = tune(s.g, other, key, scale, rhythm[::-1], 72, 88)
    for bar in range(40):
        part = bar // 8; ch = (other if part == 3 else prog)[bar % 4]; low = 33 + (ch[0] - 33) % 12
        tones = voiced(ch[0], ch[1], 57)
        for m in tones: s.note("pad", pad, m, bar, 0, 3.9, .6)
        for i, b in enumerate(np.arange(0, 4, .5)): s.note("bass", synbass, low + (12 if i % 2 else 0), bar, b, .4, .8)
        if part:
            for i, b in enumerate(np.arange(0, 4, .25)): s.note("arp", bell, (tones + [t + 12 for t in tones])[[0, 2, 1, 3, 2, 4, 3, 5][i % 8] % (2 * len(tones))] + 12, bar, b, .2, .34)
            for b in range(4): s.hit("kick", kick, bar, b, .95, deep=50, long=.2)
            for b in (1, 3): s.hit("snare", gated, bar, b, .85)
            for b in np.arange(.5, 4, 1): s.hit("hat", openhat, bar, b, .45)
            for b in np.arange(0, 4, .25): s.hit("hat", hat, bar, b, .3)
        if bar % 8 == 7:
            for i in range(4): s.hit("tom", tom, bar, 3 + i * .25, .9, f=170 - i * 25)
        if part in (1, 2, 4) or (part == 3):
            for q, beat, long, m in alt if part == 3 else hook:
                if q == bar % 4: s.note("lead", lead, m, bar, beat, long * .95, .7)
    s.mix({"pad": (.6, 0, 0, .7), "bass": (.75, 0, 0, 0), "arp": (.34, -.4, .35, .6), "kick": (.95, 0, 0, 0), "snare": (.72, 0, 0, .6), "hat": (.4, .3, 0, .1), "tom": (.7, -.2, 0, .5), "lead": (.62, .12, .34, .8)}, 2.2, .11, 13000, 0, 0, 1.4)


# ------------------------------------------------------------------ 5: after closing time

def jazz(name, bpm, seed, key, prog, scale, rhythm, horn):
    s = Song(name, bpm, 40, seed, swing=.3, human=.012); n = len(prog)
    hook = tune(s.g, prog, key, scale, rhythm, 62, 79)
    solo = tune(s.g, prog, key, scale, [[(b, .5) for b in np.arange(0, 4, .5) if s.g.random() < .72] for _ in range(n)], 65, 86)
    for bar in range(40):
        ch = prog[bar % n]; then = prog[(bar + 1) % n]; low = 36 + (ch[0] - 36) % 12; goal = 36 + (then[0] - 36) % 12
        # A walk from this chord to the next, landing a semitone away.
        steps = [low, low + ch[1][1], low + ch[1][2], goal + (1 if goal < low + ch[1][2] else -1)]
        for b, m in enumerate(steps): s.note("bass", upright, m, bar, b, .92, .9)
        comp = voiced(ch[0], ch[1][1:] + [14], 56)
        for b, long in [((.5, .4), (2, 1.2)), ((0, 1.0), (2.5, .5)), ((1.5, 1.6),), ((0, .4), (1.5, .5), (3, .8))][s.g.integers(4)]:
            for m in comp: s.note("piano", piano, m, bar, b, long, .42)
        for b in (0, 1, 1.5, 2, 3, 3.5): s.hit("ride", ride, bar, b, .8 if b % 2 == 1 else .55)
        for b in (1, 3): s.hit("brush", brush, bar, b, .9); s.hit("hat", hat, bar, b, .4)
        s.hit("kick", kick, bar, 0, .3, deep=55)
        if s.g.random() < .3: s.hit("rim", rim, bar, [2.5, 3.5, 1.5][s.g.integers(3)], .4)
        k = bar // n
        if bar >= 4 and bar < 38:
            use = solo if 16 <= bar < 28 else hook
            for q, beat, long, m in use:
                if q == bar % n: s.note("horn" if use is hook else "solo", horn if use is hook else piano, m + (12 if use is solo and m < 70 else 0), bar, beat, long * .95, .75 if use is hook else .62)
    s.mix({"bass": (.8, 0, 0, .15), "piano": (.55, -.3, 0, .5), "ride": (.55, .4, 0, .3), "brush": (.8, .2, 0, .3), "hat": (.3, .35, 0, .1), "kick": (.6, 0, 0, .1), "rim": (.5, .15, 0, .5), "horn": (.62, .12, 0, .9), "solo": (.6, -.2, 0, .6)}, 1.7, .1, 9500, .012, 0, 1.1)


Q = lambda *p: list(p)
SONGS = {
    # Low Tide, Slow Day / Rain on the Tackle Box
    "lofi_1": lambda n: lofi(n, 76, 11, 60, [(65, M9), (64, m7), (62, m9), (60, M9)], "penta", [Q((0, 1.5), (1.5, .5), (2, 1), (3, 1)), Q((.5, .5), (1, 1), (2, 2)), Q((0, 1), (1, .5), (1.5, .5), (2, 1.5)), Q((0, 3))], [(57, m9), (62, m7), (55, D7), (60, M7)]),
    "lofi_2": lambda n: lofi(n, 70, 23, 57, [(57, m9), (53, M7), (60, M7), (55, D7)], "minpenta", [Q((0, 1), (1, 1), (2.5, 1.5)), Q((0, .5), (.5, .5), (1, 1), (2, 2)), Q((1, 1), (2, .5), (2.5, 1.5)), Q((0, 2.5))], [(62, m9), (64, m7), (53, M9), (52, D7)]),
    # Barnacle Boogie / Outboard Heart
    "rock_1": lambda n: rock(n, 156, 5, 52, [(52, MIN), (52, MIN), (57, MIN), (59, MAJ)], "phryg", [Q((0, .5), (.5, .5), (1, .5), (1.5, .5), (2, 2)), Q((0, 1), (1, .5), (1.5, .5), (2, 1), (3, 1)), Q((0, .5), (.5, .5), (1, 1), (2, 2)), Q((0, 1), (1, 1), (2, 2))], [(48, MAJ), (50, MAJ), (52, MIN), (59, MAJ)]),
    "rock_2": lambda n: rock(n, 144, 31, 57, [(57, MAJ), (62, MAJ), (57, MAJ), (64, MAJ)], "mixo", [Q((0, 1), (1, .5), (1.5, 1), (2.5, 1.5)), Q((0, .5), (.5, 1), (1.5, .5), (2, 2)), Q((0, 1), (1, 1), (2, .5), (2.5, 1.5)), Q((0, 1.5), (1.5, .5), (2, 2))], [(54, MIN), (50, MAJ), (57, MAJ), (52, MAJ)]),
    # The Cook Fell In / Forty Chickens to Candle Hook
    "folk_1": lambda n: folk(n, 132, 7, 62, [(62, MAJ), (62, MAJ), (67, MAJ), (69, MAJ), (62, MAJ), (59, MIN), (67, MAJ), (62, MAJ)], "major", [Q((0, .5), (.5, .5), (1, .5), (1.5, .5), (2, 1), (3, 1)), Q((0, 1), (1, .5), (1.5, .5), (2, 2)), Q((0, .5), (.5, .5), (1, 1), (2, .5), (2.5, .5), (3, 1)), Q((0, 1), (1, 1), (2, 2))], [(59, MIN), (67, MAJ), (62, MAJ), (69, MAJ), (59, MIN), (67, MAJ), (69, MAJ), (69, MAJ)], 4),
    "folk_2": lambda n: folk(n, 168, 19, 57, [(57, MIN), (57, MIN), (55, MAJ), (57, MIN), (57, MIN), (60, MAJ), (55, MAJ), (57, MIN)], "dorian", [Q((0, 1), (1, 1), (2, 1)), Q((0, 2), (2, 1)), Q((0, 1), (1, .5), (1.5, .5), (2, 1)), Q((0, 3))], [(60, MAJ), (55, MAJ), (57, MIN), (52, MIN), (60, MAJ), (55, MAJ), (52, MIN), (57, MIN)], 3),
    # Lighthouse Drive / Phosphorescent
    "wave_1": lambda n: wave(n, 100, 3, 57, [(57, MIN), (53, MAJ), (60, MAJ), (55, MAJ)], "minor", [Q((0, 1.5), (1.5, 1.5), (3, 1)), Q((0, 1.5), (1.5, .5), (2, 2)), Q((0, 1), (1, 1), (2, 1), (3, 1)), Q((0, 3))], [(62, MIN), (57, MIN), (53, MAJ), (52, MIN)]),
    "wave_2": lambda n: wave(n, 112, 29, 54, [(54, MIN), (50, MAJ), (57, MAJ), (52, MAJ)], "minor", [Q((0, .75), (.75, .75), (1.5, .5), (2, 2)), Q((0, 1), (1, .5), (1.5, 1.5), (3, 1)), Q((0, .75), (.75, .75), (1.5, .5), (2, 1), (3, 1)), Q((0, 2), (2, 2))], [(59, MIN), (54, MIN), (50, MAJ), (49, MAJ)]),
    # Last Ferry Home / The Octopus Tips Well
    "jazz_1": lambda n: jazz(n, 104, 13, 60, [(62, m7), (55, D7), (60, M7), (57, m7), (62, m7), (55, D7), (60, M7), (57, D7)], "major", [Q((0, 1.5), (1.5, .5), (2, 2)), Q((.5, .5), (1, 1), (2, 1.5)), Q((0, 3)), Q((1, .5), (1.5, .5), (2, 1), (3, 1))], muted),
    "jazz_2": lambda n: jazz(n, 126, 41, 55, [(55, m7), (60, D7), (55, m7), (55, m7), (60, m7), (60, m7), (55, m7), (55, m7), (51, D7), (50, D7), (55, m7), (50, D7)], "blues", [Q((0, .5), (.5, 1), (1.5, 1.5)), Q((1, .5), (1.5, .5), (2, 1.5)), Q((0, 1), (1.5, 2)), Q((2, .5), (2.5, 1.5))], epiano),
}

if __name__ == "__main__":
    for name in [a for a in sys.argv[1:] if a in SONGS] or SONGS:
        SONGS[name](name); print(name, "%.0f kB" % (os.path.getsize(os.path.join(OUT, name + ".ogg")) / 1024), flush=True)
