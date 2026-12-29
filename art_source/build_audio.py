"""Synthesises every sound and three public-domain carols, then encodes them to Ogg with ffmpeg.

Run: python art_source/build_audio.py [sfx] [music]
Carols: Jingle Bells (1857), Deck the Halls (Welsh, 16th c.; words 1862), We Wish You a Merry Christmas (traditional).
"""
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
rng = np.random.default_rng(7)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, r=0.05, curve=4.0):
    x = np.arange(n) / SR
    d = n / SR
    return np.minimum(1, x / a) * np.exp(-curve * x / d) * np.clip((d - x) / min(r, d), 0, 1)


def sweep(f0, f1, d, shape=1.0):
    x = t(d)
    return 2 * np.pi * np.cumsum(f0 + (f1 - f0) * (x / d) ** shape) / SR


def noise(d):
    return rng.standard_normal(int(SR * d))


def band(x, lo, hi):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4), len(x))


def mix(*parts):
    n = max(int(SR * at) + len(p) for at, p in parts)
    o = np.zeros(n)
    for at, p in parts:
        i = int(SR * at)
        o[i:i + len(p)] += p
    return o


def hall(x, wet=0.25, d=1.2):
    ir = band(noise(d), 250, 4500) * np.exp(-5.5 * t(d) / d)
    ir /= np.sqrt((ir ** 2).sum())
    n = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n) * wet
    y[:len(x)] += x * (1 - wet)
    return y


def norm(x):
    return x / (np.abs(x).max() + 1e-9)


# ------------------------------------------------------------------ a tiny singing voice
VOWELS = {"o": (430, 780, 2400), "a": (760, 1180, 2600), "u": (320, 720, 2300), "e": (480, 1850, 2550), "i": (290, 2200, 3000), "m": (240, 900, 2100)}


def voice(notes, vowel_from, vowel_to=None, breath=0.05, rough=0.0, body=1.0):
    """notes: list of (f0, seconds). Glottal buzz pushed through vowel formants."""
    vowel_to = vowel_to or vowel_from
    f = np.concatenate([np.full(int(SR * d), f0, float) for f0, d in notes])
    k = int(SR * 0.03)
    f = np.convolve(np.pad(f, k, mode="edge"), np.ones(2 * k + 1) / (2 * k + 1), "same")[k:-k]
    x = np.arange(len(f)) / SR
    f = f * (1 + 0.012 * np.sin(2 * np.pi * 5.6 * x)) * (1 + rough * band(rng.standard_normal(len(f)), 20, 90))
    ph = 2 * np.pi * np.cumsum(f) / SR
    out = np.zeros(len(f))
    m = np.linspace(0, 1, len(f))
    for h in range(1, 36):
        fh = f * h
        if fh.min() > 6000:
            break
        g = 0
        for i, bw in enumerate((95, 120, 190)):
            c = (VOWELS[vowel_from][i] * (1 - m) + VOWELS[vowel_to][i] * m) * body
            g = g + (1.0, 0.65, 0.3)[i] / (1 + ((fh - c) / bw) ** 2)
        out += np.sin(h * ph) * (g + 0.02) / h ** 0.35
    return out + breath * band(rng.standard_normal(len(f)), 500, 3500)


def hoho(n=3, f=135):
    parts, at = [], 0.0
    for i in range(n):
        d = 0.27 if i < n - 1 else 0.42
        v = norm(voice([(f * 1.12, d * .35), (f * (0.95 if i < n - 1 else 0.8), d * .65)], "o", breath=.12)) * env(int(SR * d * .35) + int(SR * d * .65), .03, .09, 1.2)
        h = band(noise(.07), 400, 2200) * env(int(SR * .07), .02, .03, .5) * .35
        parts += [(at, h), (at + .045, v)]
        at += d + .05
    return hall(mix(*parts), .12, .5)


def say(notes, a, b=None, body=1.0, curve=1.5):
    v = norm(voice(notes, a, b, body=body))
    return v * env(len(v), .02, .06, curve)


def mumble(base, seed, n=6, body=1.0):
    r = np.random.default_rng(seed)
    parts, at = [], 0.0
    for _ in range(n):
        a, b = r.choice(list("oaueim"), 2)
        d = r.uniform(.08, .17)
        parts.append((at, say([(base * r.uniform(.85, 1.25), d)], a, b, body, .8)))
        at += d * r.uniform(.85, 1.15)
    return mix(*parts)


def bell(f, d=1.2):
    x = t(d)
    return sum(a * np.sin(2 * np.pi * f * r * x) * np.exp(-k * x) for r, a, k in ((1, 1, 3), (2.76, .5, 6), (5.4, .25, 10), (.5, .2, 3))) * env(len(x), .002, .1, .3)


def box(f, d=1.1):
    """Music-box pluck."""
    x = t(d)
    return (np.sin(2 * np.pi * f * x) * np.exp(-4 * x) + .35 * np.sin(2 * np.pi * f * 3.01 * x) * np.exp(-9 * x) + .15 * np.sin(2 * np.pi * f * 6.2 * x) * np.exp(-18 * x)) * env(len(x), .002, .1, .2)


def pluck(f, d=.45, bright=6):
    x = t(d)
    return sum(np.sin(2 * np.pi * f * k * x) / k ** 1.2 * np.exp(-(5 + 2.2 * k) * x) for k in range(1, bright + 1)) * env(len(x), .003, .06, .2)


def woodblock(f, d=.12):
    return (np.sin(sweep(f * 1.15, f, d)) + .5 * np.sin(sweep(f * 2.6, f * 2.4, d))) * env(int(SR * d), .001, .03, 7)


def tok(f, d=.34, warm=1.0):
    """A solid piece of beech knocking on another: a short pitch that drops a little, a few loose overtones, and the floor."""
    x = t(d)
    y = sum(a * np.sin(2 * np.pi * f * r * x * (1 + .05 * np.exp(-x * 90))) * np.exp(-k * x) for r, a, k in ((1, 1, 24), (2.31, .42, 38), (3.87, .2, 60), (.52, .35 * warm, 20)))
    return y * env(len(x), .0008, .05, .2) + thud(150, d) * .35 * warm


def sleigh(d=.12):
    return band(noise(d), 5200, 12000) * env(int(SR * d), .002, .04, 6)


def boing(f0=150, f1=420, d=.55):
    x = t(d)
    return np.sin(sweep(f0, f1, d, .5) + 2.6 * np.exp(-3 * x) * np.sin(2 * np.pi * 21 * x)) * env(len(x), .003, .1, 3)


def whistle(f0, f1, d, vib=0):
    x = t(d)
    ph = sweep(f0, f1, d) + vib * np.sin(2 * np.pi * 7 * x)
    return (np.sin(ph) + .15 * np.sin(2 * ph) + .06 * band(rng.standard_normal(len(x)), 800, 5000)) * env(len(x), .02, .05, .6)


def thud(f=120, d=.25):
    return np.sin(sweep(f, f * .35, d, .5)) * env(int(SR * d), .002, .08) + .4 * band(noise(d), 150, 1400) * env(int(SR * d), .001, .05, 14)


def poof(d=.45):
    return band(noise(d), 250, 2200) * env(int(SR * d), .008, .2, 5)


def trap():
    """A big mousetrap: the crack, the clack of the bar on the board, and the spring complaining about it."""
    x, w = t(.5), 2 * np.pi
    spring = np.sin(w * (470 * x - 90 * x * x) + 2.4 * np.sin(w * 27 * x)) * np.exp(-x * 8) * (.65 + .35 * np.sin(w * 27 * x))
    crack = band(noise(.03), 1800, 9500) * env(int(SR * .03), .0003, .01, 5)
    return mix((0, crack * 1.1), (.003, woodblock(1180, .06) * .7), (.005, woodblock(560, .13) * .9), (0, thud(115, .22) * .75), (.028, woodblock(700, .07) * .35), (.02, spring * .30))


def fart(d, up=1.0):
    n = int(SR * d)
    x = np.arange(n) / SR
    f = up * (92 + 34 * np.sin(2 * np.pi * 3.1 * x) - 38 * x / d) * (1 + .12 * band(rng.standard_normal(n), 5, 40))
    ph = np.cumsum(f) / SR
    flap = np.exp(-9 * (ph % 1.0)) * (.75 + .25 * band(rng.standard_normal(n), 10, 60))
    return band(flap - flap.mean(), 90, 1700) * env(n, .012, .09, .9) + .1 * band(rng.standard_normal(n), 400, 2500) * env(n, .01, .1, 2)


def soften(x, up, down):
    """Fades both ends so quiet sounds never click in or out."""
    n = len(x)
    i = np.arange(n) / SR
    return x * np.clip(i / up, 0, 1) ** 2 * np.clip((n / SR - i) / down, 0, 1) ** 2


def owl():
    """Three hoots from the far side of the wood."""
    def hoo(f, d):
        x = t(d)
        return soften(np.sin(sweep(f * .93, f, d, .4) + .25 * np.sin(2 * np.pi * 5.5 * x)) + .16 * np.sin(2 * sweep(f * .93, f, d, .4)) + .03 * band(noise(d), 200, 900), .07, .13)
    return soften(hall(band(mix((0, hoo(352, .34)), (.62, hoo(352, .15)), (.84, hoo(343, .56))), 150, 1300), .55, 2.4), .02, .8)


def church():
    """Two soft strokes of a bell a few streets away."""
    def toll(f, d=4.5):
        x = t(d)
        return sum(a * np.sin(2 * np.pi * f * r * x) * np.exp(-k * x) for r, a, k in ((.5, .55, .7), (1, .9, 1.0), (1.19, .5, 1.3), (1.5, .3, 1.7), (2, .45, 2.2), (2.67, .16, 3.4), (3.01, .1, 4.4))) * soften(np.ones(len(x)), .012, 1.2)
    return soften(hall(band(mix((0, toll(262)), (2.4, toll(208))), 70, 1500), .5, 3.2), .01, 1.5)


def gust():
    """The wind leaning on a window."""
    d = 4.6
    x = t(d)
    lean = np.sin(np.pi * x / d) ** 2 * (.75 + .25 * np.sin(2 * np.pi * 1.3 * x))
    return soften((band(noise(d), 160, 760) + .7 * band(noise(d), 480, 610)) * lean, .2, .5)


SFX = {
    "owl": owl, "church": church, "gust": gust,
    "hoho": lambda: hoho(3), "hoho_big": lambda: hoho(4, 122),
    "whoa": lambda: say([(180, .1), (330, .22), (230, .3)], "o", "a"),
    "waah": lambda: say([(260, .12), (400, .2), (340, .25), (420, .25), (250, .2)], "a", "a", curve=.8),
    "oof": lambda: say([(230, .06), (120, .16)], "u", "o"),
    "ouch": lambda: say([(260, .1), (210, .12), (150, .14)], "a", "u"),
    "hup": lambda: say([(170, .05), (250, .09)], "u", "a", curve=2.5),
    "yum": lambda: say([(170, .12), (240, .18), (170, .25)], "m", "a"),
    "bonk": lambda: mix((0, woodblock(620, .16)), (.0, thud(150, .22) * .8), (.03, boing(210, 330, .5) * .5)),
    "punch": lambda: mix((0, thud(170, .25)), (0, band(noise(.05), 900, 6000) * env(int(SR * .05), .001, .02, 5)), (.02, boing(130, 520, .7) * .7)),
    "boing": lambda: boing(), "boing_big": lambda: mix((0, boing(90, 620, .8)), (0, thud(90, .2) * .5)),
    "slip": lambda: whistle(700, 1900, .38), "fall": lambda: whistle(1900, 420, .75, .4), "rise": lambda: whistle(380, 1700, .8, .2),
    "crash": lambda: mix((0, thud(100, .3)), *[(rng.uniform(0, .35), bell(rng.uniform(900, 3800), .3) * .3) for _ in range(12)], (0, band(noise(.4), 700, 6000) * env(int(SR * .4), .001, .15, 6) * .6)),
    "clang": lambda: mix((0, bell(640, .7)), (0, bell(905, .6) * .7), (0, woodblock(500) * .6)),
    "poof": poof, "splat": lambda: mix((0, band(noise(.16), 200, 1600) * env(int(SR * .16), .002, .06, 5)), (.03, np.sin(sweep(420, 90, .14)) * env(int(SR * .14)) * .8)),
    "squelch": lambda: mix(*[(i * .05, np.sin(sweep(rng.uniform(180, 260), rng.uniform(420, 620), .06)) * env(int(SR * .06), .004, .02, 2) * .7) for i in range(3)]),
    "pop": lambda: mix((0, np.sin(sweep(300, 950, .06)) * env(int(SR * .06), .001, .02, 1)), (0, noise(.015) * env(int(SR * .015), .001, .01) * .3)),
    "toast": lambda: mix((0, woodblock(420) * .7), (.02, bell(1650, .5) * .5), (.0, boing(260, 560, .25) * .4)),
    "creak": lambda: band(np.sign(np.sin(sweep(38, 64, .42))), 300, 2600) * env(int(SR * .42), .03, .1, .5),
    "marbles": lambda: mix(*[(rng.uniform(0, .5) ** 1.3, woodblock(rng.uniform(1500, 3200), .035) * rng.uniform(.3, .8)) for _ in range(20)]),
    "train_whistle": lambda: hall(sum(band(np.sin(2 * np.pi * f * t(.55)) + .3 * np.sin(4 * np.pi * f * t(.55)), 200, 4000) for f in (622, 740, 932)) * env(int(SR * .55), .04, .12, .5), .15, .6),
    "chug": lambda: mix(*[(i * .11, band(noise(.08), 300, 2400) * env(int(SR * .08), .004, .03, 3) * (1 if i % 2 == 0 else .6)) for i in range(4)]),
    "throw": lambda: band(noise(.2), 500, 2500) * np.sin(np.pi * t(.2) / .2) ** 2,
    "snowhit": lambda: mix((0, band(noise(.14), 900, 5000) * env(int(SR * .14), .001, .05, 6)), (0, thud(160, .12) * .5)),
    "step_snow": lambda: band(noise(.09), 1400, 6500) * env(int(SR * .09), .012, .03, 3), "step": lambda: thud(170, .06) * .8,
    "land": lambda: thud(110, .16), "squeeze": lambda: mix((0, whistle(300, 800, .35, .8) * .5), (.33, boing(300, 700, .15) * .5), (.36, poof(.3))),
    "mousetrap": trap,
    "snap": lambda: mix((0, band(noise(.03), 1500, 8000) * env(int(SR * .03), .0005, .01, 6))),
    "magic": lambda: hall(mix(*[(i * .045, box(f, .7) * .6) for i, f in enumerate((1047, 1319, 1568, 2093, 2637, 3136, 2637, 3136, 4186))]), .35),
    "present": lambda: hall(mix(*[(i * .075, box(f, .8)) for i, f in enumerate((784, 988, 1175, 1568))], (0, sleigh() * .5)), .25),
    "all_done": lambda: hall(mix(*[(i * .1, box(f, 1.2)) for i, f in enumerate((523, 659, 784, 1047, 784, 1047, 1319))]), .3),
    "cookie": lambda: mix(*[(i * .07, band(noise(.07), 700, 5000) * env(int(SR * .07), .001, .03, 4) * (1 - i * .15)) for i in range(4)], (.32, box(1319, .6) * .5)),
    "cookie_lost": lambda: mix(*[(i * .05, band(noise(.08), 500, 3600) * env(int(SR * .08), .001, .03, 4)) for i in range(3)], (.05, whistle(700, 380, .3) * .5)),
    "alarm": lambda: mix(*[(i * .07, bell(2200 if i % 2 else 2480, .14) * .7) for i in range(12)]),
    "yawn": lambda: say([(330, .25), (440, .3), (260, .5)], "a", "o", 1.35, .7) * .8,
    "snore": lambda: np.concatenate([band(np.sign(np.sin(sweep(42, 58, .8))) + noise(.8) * .5, 120, 900) * np.sin(np.pi * t(.8) / .8), np.zeros(int(SR * .25)), whistle(900, 620, .6) * .25]),
    "giggle": lambda: mix(*[(i * .105, say([(520 + 60 * (i % 2), .08)], "i", "e", 1.4, 2)) for i in range(6)]),
    "gasp": lambda: mix((0, band(noise(.18), 900, 4500) * np.linspace(0, 1, int(SR * .18)) ** 2 * .5), (.17, say([(520, .1), (640, .18)], "a", "a", 1.35))),
    "cheer": lambda: mix(*[(i * .04, say([(f, .15), (f * 1.35, .5), (f * 1.2, .2)], "e", "i", 1.35, .6)) for i, f in enumerate((420, 470, 530))]),
    "meow": lambda: say([(520, .1), (760, .18), (560, .3)], "i", "a", 1.5, .8), "hiss": lambda: band(noise(.5), 3000, 9000) * env(int(SR * .5), .02, .2, 1.5),
    "shutter": lambda: mix((0, woodblock(1900, .03)), (.07, woodblock(1300, .04)), (.05, band(noise(.12), 2000, 9000) * env(int(SR * .12), .002, .05, 4) * .4)),
    "caught": lambda: hall(mix(*[(at, pluck(f, .7, 8)) for at, f in ((0, 392), (.18, 370), (.36, 349), (.56, 262))], (.56, thud(90, .3))), .2),
    "win": lambda: hall(mix(*[(i * .11, mix((0, box(f, 1.2)), (0, pluck(f / 2, .6) * .5))) for i, f in enumerate((523, 659, 784, 1047, 988, 1047, 1319, 1568))]), .3),
    "sleigh": lambda: mix(*[(i * .13, sleigh() * (1 if i % 2 == 0 else .6)) for i in range(9)]),
    "click": lambda: woodblock(880, .06), "paper": lambda: band(noise(.28), 1800, 9000) * np.sin(np.pi * t(.28) / .28) * (.6 + .4 * np.sin(2 * np.pi * 21 * t(.28))),
    "mumble1": lambda: mumble(150, 1), "mumble2": lambda: mumble(165, 2), "sleeptalk1": lambda: mumble(360, 3, 5, 1.35), "sleeptalk2": lambda: mumble(410, 4, 6, 1.4), "sleeptalk3": lambda: mumble(120, 5, 6),
    "fart": lambda: fart(.62), "fart_small": lambda: fart(.28, 1.3),
    "squeak": lambda: mix(*[(i * .16, whistle(1500 - i * 90, 1050 - i * 70, .15, 1.6) * (.9 - i * .12)) for i in range(6)]),
    "splat_big": lambda: mix((0, thud(85, .32)), (0, band(noise(.22), 200, 2600) * env(int(SR * .22), .001, .08, 6)), (.05, np.sin(sweep(500, 80, .2)) * env(int(SR * .2)) * .7)),
    "vacuum": lambda: (band(np.sign(np.sin(sweep(118, 122, 1.0))) * .5 + noise(1.0), 180, 2600)) * env(int(SR * 1.0), .08, .15, .4),
    "rip": lambda: mix(*[(i * .018, band(noise(.03), 900, 7500) * env(int(SR * .03), .001, .01, 3) * (.5 + .5 * (i % 2))) for i in range(16)], (.3, boing(300, 760, .25) * .4)),
    "rumble": lambda: band(noise(1.5), 35, 260) * np.linspace(.3, 1, int(SR * 1.5)) * (.7 + .3 * np.sin(2 * np.pi * 9 * t(1.5))),
    "shatter": lambda: mix((0, band(noise(.1), 2500, 11000) * env(int(SR * .1), .001, .03, 6)), *[(rng.uniform(0, .5) ** 1.4, bell(rng.uniform(2200, 6400), .35) * .32) for _ in range(20)]),
    "patter": lambda: mix(*[(i * .055, woodblock(420 + 60 * (i % 2), .04) * .7) for i in range(9)]),
    "flatten": lambda: mix((0, thud(75, .4)), (.05, whistle(900, 160, .5) * .5), (.1, band(noise(.3), 100, 900) * env(int(SR * .3), .01, .1, 4) * .5)),
    "whoosh": lambda: band(noise(.5), 300, 2600) * np.sin(np.pi * t(.5) / .5) ** 2 * (.6 + .4 * np.sin(2 * np.pi * 11 * t(.5))),
    "scratch": lambda: np.concatenate([band(noise(.12), 600, 5000) * np.linspace(.3, 1, int(SR * .12)), band(noise(.09), 1200, 8000) * np.linspace(1, .2, int(SR * .09))]) * .9,
    "cuckoo": lambda: hall(mix((0, whistle(784, 784, .16)), (.24, whistle(622, 622, .26)), (.75, whistle(784, 784, .16)), (.99, whistle(622, 622, .26))), .15, .6),
    "tick": lambda: woodblock(1200, .05),
    "scoop": lambda: mix((0, band(noise(.16), 900, 5200) * np.sin(np.pi * t(.16) / .16) * .8), (.15, band(noise(.09), 700, 3200) * env(int(SR * .09), .004, .03, 3) * .7)),
    "clunk": lambda: mix((0, woodblock(300, .09) * .9), (.03, thud(140, .16) * .8), (.09, woodblock(520, .05) * .5)),
    "fizz": lambda: mix((0, band(noise(.7), 1800, 8000) * env(int(SR * .7), .01, .25, 1.6) * .5), (.05, whistle(700, 240, .5, .5) * .25)),
    "slurp": lambda: mix(*[(i * .13, np.sin(sweep(240 + i * 30, 620 + i * 60, .11)) * band(noise(.11), 400, 4000) * env(int(SR * .11), .01, .05, 2) * 1.6) for i in range(5)]),
    "snip": lambda: mix((0, band(noise(.025), 2500, 9000) * env(int(SR * .025), .0005, .008, 5)), (.06, woodblock(2100, .03) * .6), (.09, pluck(330, .3, 5) * .5)),
    "ice": lambda: mix(*[(i * .035, bell(1500 + 260 * i, .3) * .22) for i in range(8)], (0, band(noise(.3), 3000, 9000) * env(int(SR * .3), .02, .1, 2) * .2)),
    "put": lambda: mix((0, thud(130, .16) * .8), (.02, band(noise(.14), 1500, 7000) * env(int(SR * .14), .004, .05, 3) * .5)),
    # holding it in, letting it out, and getting there too late
    "scream": lambda: hall(norm(voice([(290, .1), (470, .3), (520, .75), (455, .4), (330, .22)], "a", "a", breath=.16, rough=.035)) * env(int(SR * .1) + int(SR * .3) + int(SR * .75) + int(SR * .4) + int(SR * .22), .03, .25, .35), .3, 1.6),
    "mmf": lambda: band(say([(190, .08), (330, .16), (300, .3), (210, .12)], "m", "u", curve=.7), 90, 1500),
    "nooo": lambda: say([(210, .12), (245, .35), (190, .35), (150, .3)], "o", "u", curve=.6),
    "kettle": lambda: mix((0, whistle(1150, 1330, .42, .5) * .6), (0, band(noise(.42), 2500, 9000) * env(int(SR * .42), .03, .15, 1.5) * .35)),
    # the wooden toys
    "tok1": lambda: tok(520), "tok2": lambda: tok(660), "tok3": lambda: tok(410),
    "clatter": lambda: mix(*[(at, tok(f, .2, .5) * a) for at, f, a in ((0, 430, 1), (.085, 610, .8), (.155, 520, .7), (.235, 700, .5), (.29, 480, .45), (.36, 640, .28), (.41, 560, .18))], (0, thud(105, .22) * .7)),
    "knockout": lambda: mix((0, tok(330, .4)), (0, thud(95, .3) * .8), (.03, woodblock(900, .05) * .5), (.05, whistle(1500, 700, .4, .8) * .18)),
    "ratchet": lambda: mix(*[(i * .085 - i * i * .0018, tok(760 + i * 26, .06, .1) * (.55 + i * .04)) for i in range(13)]),
    "note1": lambda: hall(box(523, 1.3), .25), "note2": lambda: hall(box(659, 1.3), .25), "note3": lambda: hall(box(784, 1.3), .25), "note4": lambda: hall(box(1047, 1.3), .25), "note5": lambda: hall(box(1319, 1.3), .25), "note6": lambda: hall(box(1568, 1.3), .25),
    "waltz": lambda: hall(mix(*[(at * .30, box(f, 1.0) * a) for at, f, a in ((0, 294, .9), (1, 370, .9), (2, 440, .9), (3, 440, 1), (3, 147, .5), (4, 880, .5), (4, 740, .4), (5, 880, .5), (5, 740, .4), (6, 587, .5), (6, 147, .5), (7, 740, .5), (8, 740, .5), (9, 587, .9))]), .28),
    "powerdown": lambda: mix((0, band(np.sign(np.sin(sweep(240, 34, 1.1, .6))), 60, 1500) * env(int(SR * 1.1), .005, .3, 1.6) * .8), (0, woodblock(1500, .03)), (.02, band(noise(.09), 2500, 9000) * env(int(SR * .09), .001, .03, 4) * .5)),
    "powerup": lambda: mix((0, band(np.sign(np.sin(sweep(50, 200, .5, .7))), 60, 1400) * env(int(SR * .5), .05, .2, .6) * .5), (0, woodblock(1300, .04))),
    "flump": lambda: mix((0, band(noise(.5), 90, 1100) * env(int(SR * .5), .02, .2, 3)), (0, thud(80, .3) * .7), (.1, band(noise(.4), 2500, 8000) * env(int(SR * .4), .05, .2, 2) * .15)),
    "ho": lambda: hoho(1, 135), "sulk": lambda: say([(230, .12), (170, .3)], "u", "o", .8, 1.0),
}

# ------------------------------------------------------------------ carols
NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(s):
    n = NOTE[s[0]] + (1 if "#" in s else -1 if "b" in s else 0)
    return n + 12 * (int(s[-1]) + 1)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def tune(text):
    """'E5:1 G5:.5 -:1' to [(beat, midi, beats)]."""
    out, at = [], 0.0
    for w in text.split():
        n, d = w.split(":")
        if n != "-":
            out.append((at, midi(n), float(d)))
        at += float(d)
    return out, at


CHORD = {"C": ("C3", "E3", "G3"), "F": ("F2", "A3", "C4"), "G": ("G2", "B3", "D4"), "G7": ("G2", "B3", "F4"), "D7": ("D3", "F#3", "C4"), "Am": ("A2", "C4", "E4"), "Dm": ("D3", "F3", "A3"), "E7": ("E3", "G#3", "D4"), "C7": ("C3", "E3", "A#3")}

JINGLE = tune("E5:1 E5:1 E5:2 E5:1 E5:1 E5:2 E5:1 G5:1 C5:1.5 D5:.5 E5:4 F5:1 F5:1 F5:1.5 F5:.5 F5:1 E5:1 E5:1 E5:.5 E5:.5 E5:1 D5:1 D5:1 E5:1 D5:2 G5:2 "
              "E5:1 E5:1 E5:2 E5:1 E5:1 E5:2 E5:1 G5:1 C5:1.5 D5:.5 E5:4 F5:1 F5:1 F5:1.5 F5:.5 F5:1 E5:1 E5:1 E5:.5 E5:.5 G5:1 G5:1 F5:1 D5:1 C5:4")
JINGLE_C = "C C C C C C C C F F C C D7 D7 G G7 C C C C C C C C F F C C G7 G7 C C".split()
DECK = tune("G5:1.5 F5:.5 E5:1 D5:1 C5:1 D5:1 E5:1 C5:1 D5:.5 E5:.5 F5:.5 D5:.5 E5:1.5 D5:.5 C5:1 B4:1 C5:2 "
            "G5:1.5 F5:.5 E5:1 D5:1 C5:1 D5:1 E5:1 C5:1 D5:.5 E5:.5 F5:.5 D5:.5 E5:1.5 D5:.5 C5:1 B4:1 C5:2 "
            "D5:1.5 E5:.5 F5:1 D5:1 E5:1.5 F5:.5 G5:1 D5:1 E5:.5 F#5:.5 G5:1 A5:.5 B5:.5 C6:1 B5:1 A5:1 G5:2 "
            "G5:1.5 F5:.5 E5:1 D5:1 C5:1 D5:1 E5:1 C5:1 A5:.5 A5:.5 A5:.5 A5:.5 G5:1.5 F5:.5 E5:1 D5:1 C5:2")
DECK_C = "C C C C G C G7 C C C C C G C G7 C G G7 C G C G D7 G C C C C F C G7 C".split()
WISH = tune("G4:1 C5:1 C5:.5 D5:.5 C5:.5 B4:.5 A4:1 A4:1 A4:1 D5:1 D5:.5 E5:.5 D5:.5 C5:.5 B4:1 G4:1 G4:1 E5:1 E5:.5 F5:.5 E5:.5 D5:.5 C5:1 A4:1 G4:.5 G4:.5 A4:1 D5:1 B4:1 C5:2 "
            "G4:1 C5:1 C5:1 C5:1 B4:2 B4:1 C5:1 B4:1 A4:1 G4:2 D5:1 E5:1 D5:1 C5:1 G5:1 G4:1 G4:.5 G4:.5 A4:1 D5:1 B4:1 C5:2")
WISH_C = "C F D7 G E7 Am F C C G D7 G C C F C".split()


def render(notes, beats, chords, bpm, style):
    """Loop-safe render: anything ringing past the end wraps to the start."""
    spb = 60 / bpm
    L = int(round(beats * spb * SR))
    o = np.zeros(L + SR * 4)

    def put(beat, s, v):
        i = int(beat * spb * SR)
        s = s[:len(o) - i]
        o[i:i + len(s)] += s * v

    three = style == "escape"
    pick = 1.0 if three else 0.0  # the waltz starts on an upbeat
    for at, m, d in notes:
        put(at, box(hz(m), 1.2), .55)
        if style != "street":
            put(at, pluck(hz(m), min(.5, d * spb + .1)), .32)
        if three:
            put(at, pluck(hz(m + 12), .25, 4), .16)
    bar = 3 if three else 2
    for i, c in enumerate(chords):
        b = pick + i * bar
        r, x, y = [midi(q) for q in CHORD[c]]
        lo = pluck(hz(r - (12 if r > 48 else 0)), .5, 4)
        put(b, lo, .7)
        for k in ((1, 2) if three else (1,)):
            for m in (x, y):
                put(b + k, pluck(hz(m), .2, 5), .3)
        if style == "house":
            put(b + .5, pluck(hz(y), .16, 4), .14)
            put(b + 1.5, pluck(hz(x), .16, 4), .14)
    k = 0.0
    while k < beats:
        on = (k * 2) % 2 == 0
        put(k, sleigh(), .13 if on else .06)
        if three:
            put(k, woodblock(900 if on else 700, .06), .16)
            if (k - pick) % 3 == 0:
                put(k, thud(95, .18), .4)
        elif style == "house" and k % 2 == 1:
            put(k, woodblock(760, .06), .14)
        k += .5
    out = hall(o, .22 if not three else .12, 1.4)
    loop = out[:L].copy()
    tail = out[L:]
    while len(tail):
        n = min(len(tail), L)
        loop[:n] += tail[:n]
        tail = tail[n:]
    return loop


SILENT = tune("G4:1.5 A4:.5 G4:1 E4:3 G4:1.5 A4:.5 G4:1 E4:3 D5:2 D5:1 B4:3 C5:2 C5:1 G4:3 A4:2 A4:1 C5:1.5 B4:.5 A4:1 G4:1.5 A4:.5 G4:1 E4:3 A4:2 A4:1 C5:1.5 B4:.5 A4:1 G4:1.5 A4:.5 G4:1 E4:3 "
              "D5:2 D5:1 F5:1.5 D5:.5 B4:1 C5:3 E5:3 C5:1.5 G4:.5 E4:1 G4:1.5 F4:.5 D4:1 C4:6")
SILENT_C = "C C C C G G C C F F C C F F C C G G7 C C C G7 C C".split()


def lowpass(x, hi):
    return band(x, 20, hi)


def felt(f, d=2.2, v=1.0):
    """An old piano with felt on the hammers: no edge, mostly warmth."""
    n = t(d)
    o = np.zeros(len(n))
    for k, a in ((1, 1.0), (2, .32), (3, .11), (4, .045), (5, .02)):
        o += a * np.sin(2 * np.pi * f * k * (1 + .0002 * k * k) * n + k) * np.exp(-n * (1.5 + .75 * k) * (f / 330) ** .4)
        o += a * .4 * np.sin(2 * np.pi * f * k * 1.0013 * n) * np.exp(-n * (1.1 + .7 * k) * (f / 330) ** .4)
    knock = lowpass(noise(d), 340) * np.exp(-n * 55) * .16
    return (o * np.minimum(1, n / .009) + knock) * np.minimum(1, (d - n) / .08) * v


def pad(fs, d):
    """Quiet strings under everything."""
    n = t(d)
    o = np.zeros(len(n))
    for i, f in enumerate(fs):
        for c in (-.0022, .0, .0024):
            p = 2 * np.pi * f * (1 + c) * n + i + c * 900
            o += np.sin(p) + .28 * np.sin(2 * p) + .1 * np.sin(3 * p)
    e = np.minimum(1, n / .7) * np.minimum(1, (d - n) / .8)
    return o * e / (3 * len(fs))


def soft(notes, beats, chords, bpm, bar, chime=0.0, bells=0.0, walk=False):
    """The cosy arrangement: felt piano, strings, a little music box. Stereo, and loops cleanly."""
    spb = 60 / bpm
    L = int(round(beats * spb * SR))
    o = np.zeros((2, L + SR * 6))
    rnd = np.random.default_rng(7)

    def put(beat, s, v, pan=0.0):
        i = int((beat * spb + rnd.uniform(0, .008)) * SR)
        s = s[:o.shape[1] - i]
        o[0, i:i + len(s)] += s * v * (1 - max(0, pan))
        o[1, i:i + len(s)] += s * v * (1 + min(0, pan))

    for at, m, d in notes:
        put(at, felt(hz(m), max(1.4, d * spb + 1.0)), .5 * rnd.uniform(.86, 1.05), .12)
        if chime:
            put(at, lowpass(box(hz(m + 12), 1.4), 5200), chime, .35)
    for i, c in enumerate(chords):
        r, x, y = [midi(q) for q in CHORD[c]]
        lo = r - 12 if r > 47 else r
        b = i * bar
        put(b, felt(hz(lo), bar * spb + 1.2), .42, -.2)
        put(b, pad([hz(lo + 12), hz(x), hz(y)], bar * spb + .9), .16)
        steps = [(1, x), (2, y)] if bar == 3 else ([(.5, x), (1, y), (1.5, x)] if walk else [(1, y)])
        for q, m in steps:
            put(b + q, felt(hz(m), 1.3), .17 * rnd.uniform(.8, 1.1), -.3)
        if bells and i % 2 == 0:
            put(b, sleigh(), bells, .4)
            put(b + bar * .5, sleigh(), bells * .5, .4)
    out = []
    for ch in range(2):
        w = lowpass(hall(o[ch], .3, 1.9 + .13 * ch), 6800)
        loop, tail = w[:L].copy(), w[L:]
        while len(tail):
            n = min(len(tail), L)
            loop[:n] += tail[:n]
            tail = tail[n:]
        out.append(loop)
    return np.array(out)


def room():
    """A house asleep: the clock on the wall, and somebody breathing."""
    n = SR * 12
    x = band(rng.standard_normal(n), 60, 260) * .05
    for i in range(12):
        c = lowpass(woodblock(980 if i % 2 else 760, .05), 2600) * (.5 if i % 2 else .42)
        x[i * SR:i * SR + len(c)] += c
    b = np.clip(np.sin(2 * np.pi * 3 * np.arange(n) / n), 0, 1) ** 1.5 + .6 * np.clip(-np.sin(2 * np.pi * 3 * np.arange(n) / n), 0, 1) ** 2
    return x + band(rng.standard_normal(n), 300, 1500) * b * .05


def wind():
    n = SR * 16
    x = band(rng.standard_normal(n), 120, 700)
    lfo = .55 + .45 * np.sin(2 * np.pi * 3 * np.arange(n) / n) * np.sin(2 * np.pi * np.arange(n) / n + 1)
    return x * lfo


def fire():
    n = SR * 8
    x = band(rng.standard_normal(n), 60, 500) * .25
    for _ in range(90):
        c = band(noise(.02), 800, 7000) * env(int(SR * .02), .0005, .008, 6) * rng.uniform(.3, 1.6)
        i = rng.integers(0, n - len(c))
        x[i:i + len(c)] += c
    return x


MUSIC = {
    "music_menu": lambda: soft(*SILENT, SILENT_C, 88, 3, .05),
    "music_street": lambda: soft(*JINGLE, JINGLE_C, 104, 2, .2, .05, True),
    "music_house": lambda: soft(*DECK, DECK_C, 92, 2, .07, 0, True),
    "music_escape": lambda: render(*WISH, WISH_C, 196, "escape"),
    "wind": wind, "fire": fire, "room": room,
}


def encode(item):
    name, x, peak = item
    x = norm(x) * peak
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(x.ndim), "-i", "-", "-c:a", "libvorbis", "-q:a", "5",
                    os.path.join(OUT, name + ".ogg")], input=(x.T * 32767).astype("<i2").tobytes(), check=True)
    return name


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    want = sys.argv[1:] or ["sfx", "music"]
    for (_, beats), ch, bar, pick in ((JINGLE, JINGLE_C, 2, 0), (DECK, DECK_C, 2, 0), (WISH, WISH_C, 3, 0)):
        print("carol beats", beats, "chord beats", len(ch) * bar)
    jobs = []
    if "sfx" in want:
        only = [w[5:] for w in want if w.startswith("only=")]
        jobs += [(k, f(), .75) for k, f in SFX.items() if not only or k in only]
    if "music" in want:
        jobs += [(k, f(), .7) for k, f in MUSIC.items()]
    with ThreadPoolExecutor(4) as ex:
        print(len(list(ex.map(encode, jobs))), "sounds written")
