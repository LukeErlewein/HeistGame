"""Makes every sound in the game from scratch. No recordings, no libraries.

    python assets/audio/make_sounds.py            all of them
    python assets/audio/make_sounds.py step blast  only these

Each sound is a function below that returns a list of samples. Names ending in
_loop repeat without a gap. The music is four layers of the same length, which
the game fades in and out as the heat rises.
"""
import math
import random
import sys
import wave
from array import array
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

RATE = 32000
HERE = Path(__file__).parent
TAU = math.tau


# --- Building blocks ---

def silence(seconds):
    return [0.0] * int(seconds * RATE)


def add(track, sound, at=0.0, gain=1.0, wrap=False):
    """Mixes a sound into a track. With wrap, what runs over comes back at the start."""
    start, size = int(at * RATE), len(track)
    for i, value in enumerate(sound):
        j = start + i
        if j >= size:
            if not wrap:
                break
            j %= size
        track[j] += value * gain
    return track


def tone(start, end, seconds, decay=6.0, shape="sine", attack=0.004):
    """A note that slides from one pitch to another and dies away."""
    out, phase, count = [], 0.0, int(seconds * RATE)
    for i in range(count):
        t = i / RATE
        phase += (start * (end / start) ** (i / count)) / RATE
        p = phase % 1.0
        if shape == "sine":
            v = math.sin(TAU * p)
        elif shape == "square":
            v = 0.6 if p < 0.5 else -0.6
        elif shape == "saw":
            v = 1.0 - 2.0 * p
        else:
            v = 4.0 * abs(p - 0.5) - 1.0
        ease = min(1.0, (count - i) / (0.01 * RATE))
        out.append(v * math.exp(-decay * t) * min(1.0, t / attack) * ease)
    return out


def noise(seconds, decay=8.0, low=8000.0, high=0.0, attack=0.001, rng=random):
    """Hiss between two pitches: `low` cuts what is above, `high` what is below."""
    a, b = 1 - math.exp(-TAU * low / RATE), 1 - math.exp(-TAU * max(high, 0.001) / RATE)
    x = y = z = 0.0
    out, count = [], int(seconds * RATE)
    for i in range(count):
        t = i / RATE
        x += a * (rng.uniform(-1, 1) - x)
        y += a * (x - y)
        z += b * (y - z)
        ease = min(1.0, (count - i) / (0.01 * RATE))
        out.append((y - z if high else y) * math.exp(-decay * t) * min(1.0, t / attack) * ease)
    return out


def metal(base, seconds, decay=7.0, parts=(1, 1.51, 2.32, 2.97, 4.18, 5.43), rng=random):
    """Struck metal: a few pitches that don't fit together."""
    out = silence(seconds)
    for n, part in enumerate(parts):
        add(out, tone(base * part, base * part * 0.995, seconds, decay * (1 + n * 0.35)), gain=0.6 / (n + 1))
    return out


def pluck(pitch, seconds, damp=0.996, bright=0.5, rng=random):
    """A plucked string."""
    ring = [rng.uniform(-1, 1) for _ in range(int(RATE / pitch))]
    for _ in range(int(3 * (1 - bright)) + 1):
        ring = [(ring[i] + ring[i - 1]) / 2 for i in range(len(ring))]
    out, size, count = [], len(ring), int(seconds * RATE)
    for i in range(count):
        j = i % size
        value = ring[j]
        ring[j] = damp * 0.5 * (value + ring[(j + 1) % size])
        out.append(value * min(1.0, (count - i) / (0.02 * RATE)))
    return out


def smooth(sound, cutoff):
    a, y = 1 - math.exp(-TAU * cutoff / RATE), 0.0
    out = []
    for v in sound:
        y += a * (v - y)
        out.append(y)
    return out


def seamless(sound, overlap):
    """Folds the end over the start, so it can repeat without a click."""
    n = int(overlap * RATE)
    body = sound[:-n]
    for i in range(n):
        t = i / n
        body[i] = sound[i] * math.sqrt(t) + sound[len(body) + i] * math.sqrt(1 - t)
    return body


# --- Menus ---

def ui_hover():
    return tone(620, 640, 0.05, 60, "tri")


def ui_click():
    return add(tone(420, 300, 0.09, 40, "tri"), noise(0.03, 120, 6000, 1500), gain=0.8)


# --- Feet and bodies ---

def _step(seed, pitch, scuff):
    rng = random.Random(seed)
    out = silence(0.2)
    add(out, tone(pitch, pitch * 0.55, 0.11, 34))
    add(out, noise(0.12, 38, 1500, 150, rng=rng), 0.004, 1.3)
    return add(out, noise(0.09, 45, 5200, 1800, 0.012, rng), 0.03, scuff)


def step_1(): return _step(1, 105, 0.35)
def step_2(): return _step(2, 92, 0.45)
def step_3(): return _step(3, 98, 0.28)
def step_4(): return _step(4, 112, 0.4)


def guard_step_1():
    return add(_step(11, 68, 0.2), metal(410, 0.12, 40), 0.02, 0.22)


def guard_step_2():
    return add(_step(12, 62, 0.2), metal(370, 0.12, 40), 0.02, 0.22)


def land():
    return add(tone(90, 42, 0.25, 16), noise(0.2, 24, 1800, 80), gain=1.2)


def body_fall():
    out = silence(0.7)
    add(out, tone(110, 45, 0.25, 15))
    add(out, noise(0.2, 22, 1400, 60), gain=1.4)
    add(out, tone(80, 40, 0.3, 14), 0.24, 0.8)
    return add(out, noise(0.25, 18, 1100, 60), 0.24)


def punch():
    return add(tone(170, 55, 0.14, 26), noise(0.08, 50, 3500, 300), gain=1.4)


# --- Loot, locks and doors ---

def bag_up():
    out = silence(0.4)
    add(out, noise(0.22, 10, 3200, 500, 0.06))
    for i in range(4):
        add(out, metal(1500 + 230 * i, 0.12, 34), 0.08 + i * 0.045, 0.18)
    return out


def bag_drop():
    out = silence(0.6)
    add(out, tone(120, 48, 0.2, 20))
    add(out, noise(0.2, 24, 1600, 90), gain=1.3)
    for i in range(6):
        add(out, metal(1250 + 310 * (i * 7 % 5), 0.16, 26), 0.03 + i * 0.04, 0.2)
    return out


def safe_open():
    out = silence(1.5)
    add(out, metal(240, 0.3, 20), 0, 0.7)
    add(out, metal(180, 0.6, 9), 0.14, 0.9)
    creak = tone(150, 260, 0.9, 1.2, "saw", 0.2)
    add(out, smooth([v * (0.6 + 0.4 * math.sin(TAU * 23 * i / RATE)) for i, v in enumerate(creak)], 900), 0.3, 0.5)
    return add(out, tone(70, 50, 0.4, 9), 0.14)


def safe_tear():
    rng = random.Random(5)
    out = silence(1.6)
    groan = tone(95, 60, 1.0, 1.0, "saw", 0.1)
    add(out, smooth([v * (0.5 + 0.5 * math.sin(TAU * 31 * i / RATE)) for i, v in enumerate(groan)], 700), 0, 0.9)
    for i in range(7):
        add(out, metal(rng.uniform(140, 420), 0.4, 13), 0.1 + i * 0.12, 0.45)
    add(out, tone(80, 35, 0.5, 8), 0.95, 1.4)
    return add(out, noise(0.5, 9, 2200, 60), 0.95, 1.2)


def case_open():
    out = silence(0.6)
    add(out, metal(900, 0.12, 40), 0, 0.5)
    add(out, metal(1250, 0.12, 40), 0.07, 0.5)
    add(out, noise(0.2, 12, 2600, 400, 0.06), 0.12, 0.9)
    return add(out, tone(160, 90, 0.12, 25), 0.34, 0.7)


def slide():
    out = silence(0.75)
    add(out, noise(0.5, 2.5, 1700, 250, 0.06), 0, 1.3)
    add(out, tone(85, 120, 0.5, 2, "saw", 0.05), 0, 0.2)
    return add(out, metal(210, 0.25, 16), 0.46, 0.8)


def shutter():
    rng = random.Random(8)
    out = silence(1.1)
    for i in range(22):
        add(out, metal(rng.uniform(260, 520), 0.1, 38), i * 0.032, 0.35)
        add(out, noise(0.03, 70, 3000, 300, rng=rng), i * 0.032, 0.5)
    add(out, metal(120, 0.5, 9), 0.72)
    return add(out, tone(70, 40, 0.3, 12), 0.72, 1.2)


def paper():
    rng = random.Random(4)
    out = silence(0.4)
    for i in range(5):
        add(out, noise(0.09, 30, 7500, 2200, 0.01, rng), i * 0.055 + rng.uniform(0, 0.02), 0.9)
    return out


def key():
    rng = random.Random(6)
    out = silence(0.5)
    for i in range(7):
        add(out, metal(rng.uniform(2100, 3600), 0.18, 26, (1, 1.42, 2.1)), i * 0.045, 0.4)
    return out


def smash():
    rng = random.Random(9)
    out = silence(1.0)
    add(out, noise(0.25, 20, 9000, 900, rng=rng), 0, 1.6)
    add(out, tone(140, 60, 0.15, 22))
    for i in range(16):
        add(out, metal(rng.uniform(1800, 5200), 0.2, 24, (1, 1.6)), 0.02 + rng.random() ** 2 * 0.6, 0.22)
    return out


def power_down():
    return add(tone(640, 60, 0.8, 2.5, "square"), tone(960, 90, 0.8, 3, "sine"), gain=0.6)


def power_up():
    """A role's power starts: a chord that opens up."""
    out = silence(1.1)
    for i, pitch in enumerate((147, 220, 294, 440)):
        add(out, tone(pitch * 0.94, pitch, 1.0, 3, "saw", 0.03), i * 0.04, 0.4)
    return add(smooth(out, 2600), noise(0.5, 7, 6000, 1500, 0.1, random.Random(71)), 0, 0.5)


def power_ready():
    return add(tone(587, 587, 0.3, 9), tone(880, 880, 0.35, 8), 0.09, 0.8)


def decoy_loop():
    """The worst song in the city, out of a very small speaker."""
    out = silence(3.2)
    for i, step in enumerate((0, 4, 7, 4, 5, 9, 7, 7, 0, 4, 7, 4, 2, 5, 0, 0)):
        add(out, tone(523 * 2 ** (step / 12), 523 * 2 ** (step / 12), 0.17, 6, "square"), i * 0.2, 0.7, True)
        add(out, tone(131, 131, 0.1, 14, "square"), i * 0.2, 0.4, True)
    return out


def work_loop():
    """Quiet, careful clicks: a dial or a lock pick."""
    rng = random.Random(21)
    out = silence(2.0)
    for i in range(12):
        at = i * 2.0 / 12
        add(out, metal(rng.choice((1700, 1900, 2150)), 0.06, 75), at, 0.35, True)
        if i % 4 == 3:
            add(out, metal(620, 0.12, 40), at + 0.07, 0.5, True)
        add(out, noise(0.1, 25, 5000, 2000, 0.03, rng), at + 0.03, 0.12, True)
    return out


def force_loop():
    """Loud and clumsy: levering and hitting."""
    rng = random.Random(22)
    out = silence(2.4)
    for i, at in enumerate((0.0, 0.62, 1.2, 1.83)):
        add(out, metal(rng.uniform(170, 260), 0.45, 11), at, 0.9, True)
        add(out, noise(0.12, 30, 3000, 200, rng=rng), at, 1.0, True)
        add(out, tone(95, 50, 0.14, 22), at, 0.9, True)
        scrape = tone(210 + 30 * i, 320, 0.28, 3, "saw", 0.05)
        add(out, smooth(scrape, 1200), at + 0.25, 0.22, True)
    return out


# --- Explosives, cameras and guards ---

def fuse_beep():
    return tone(1480, 1480, 0.09, 12, "square")


def blast():
    rng = random.Random(30)
    out = silence(2.6)
    add(out, noise(0.12, 25, 12000, 400, rng=rng), 0, 1.6)
    add(out, tone(130, 26, 1.1, 3.2), 0, 1.8)
    add(out, noise(2.4, 2.4, 700, 20, rng=rng), 0.01, 3.2)
    for i in range(14):
        add(out, noise(0.08, 45, 4000, 400, rng=rng), 0.35 + rng.random() * 1.3, 0.4)
    return [math.tanh(v * 1.5) for v in out]


def notice():
    return tone(880, 930, 0.07, 26, "tri")


def guard_hm():
    """Something heard: two rising notes."""
    return add(add(silence(0.5), tone(233, 240, 0.2, 7, "tri", 0.02), 0), tone(311, 330, 0.28, 7, "tri", 0.02), 0.17)


def guard_alert():
    out = silence(1.0)
    for pitch in (466, 494, 740):
        add(out, smooth(tone(pitch, pitch * 1.01, 0.9, 4.5, "saw", 0.005), 3200), 0, 0.5)
    return add(out, noise(0.15, 25, 7000, 900), 0, 0.7)


# --- What happens to you ---

def caught():
    out = silence(1.3)
    for i, pitch in enumerate((392, 311, 233, 175)):
        add(out, smooth(tone(pitch, pitch * 0.97, 0.45, 5, "saw", 0.01), 1800), i * 0.17, 0.7)
    return out


def arrested():
    out = silence(1.1)
    for half in (0.0, 0.5):
        for i in range(8):
            add(out, metal(1900 + 40 * i, 0.05, 70), half + i * 0.026, 0.4)
        add(out, metal(760, 0.25, 20), half + 0.23, 0.8)
    return out


def freed():
    out = silence(0.8)
    add(out, metal(900, 0.2, 24), 0, 0.6)
    for i, pitch in enumerate((294, 440, 587)):
        add(out, tone(pitch, pitch, 0.4, 7, "tri"), 0.12 + i * 0.09, 0.6)
    return out


def cash():
    out = silence(1.0)
    add(out, metal(700, 0.12, 40), 0, 0.5)
    for at in (0.08, 0.17):
        add(out, metal(2349, 0.8, 6, (1, 2.01, 3.02)), at, 0.5)
    return out


def win():
    out = silence(3.0)
    for i, pitch in enumerate((294, 370, 440, 587, 740, 880)):
        add(out, pluck(pitch, 2.0, 0.997, 0.8, random.Random(i)), i * 0.13, 0.6)
    for pitch in (147, 220, 370, 440):
        add(out, pluck(pitch, 2.0, 0.998, 0.6, random.Random(int(pitch))), 0.95, 0.6)
    return out


def lose():
    out = silence(3.0)
    for i, pitch in enumerate((220, 208, 196, 185)):
        add(out, smooth(tone(pitch, pitch * 0.985, 0.9, 2.6, "saw", 0.03), 1100), i * 0.42, 0.7)
    return add(out, tone(73, 70, 1.4, 1.8, "tri", 0.03), 1.3)


# --- Loops in the level ---

def alarm_loop():
    out, phase, count = [], 0.0, int(1.6 * RATE)
    for i in range(count):
        t = i / RATE
        high = (t % 0.8) < 0.4
        phase += (740 if high else 587) / RATE
        p = phase % 1.0
        edge = min(1.0, (t % 0.4) / 0.01, (0.4 - t % 0.4) / 0.01)
        out.append((0.5 if p < 0.5 else -0.5) * edge)
    return smooth(out, 2600)


def siren_loop():
    count, phase, out = int(4.0 * RATE), 0.0, []
    # A whole number of waves fits in the loop, so the ends meet.
    pitches = [820 + 300 * math.sin(TAU * i / count - math.pi / 2) for i in range(count)]
    fit = round(sum(pitches) / RATE) / (sum(pitches) / RATE)
    for pitch in pitches:
        phase += pitch * fit / RATE
        out.append(math.sin(TAU * phase) * 0.7 + math.sin(TAU * phase * 2) * 0.25)
    return out


def wind_loop():
    rng = random.Random(40)
    base = noise(9.0, 0, 420, 40, rng=rng)
    gust = [v * (0.55 + 0.45 * math.sin(TAU * i / RATE / 4.0)) for i, v in enumerate(base)]
    return add(seamless(gust, 1.0), seamless(noise(9.0, 0, 1500, 700, rng=rng), 1.0), gain=0.12)


def hum_loop():
    """Old lights and a tired freezer."""
    out = []
    for i in range(int(2.0 * RATE)):
        t = i / RATE
        out.append(0.6 * math.sin(TAU * 60 * t) + 0.35 * math.sin(TAU * 120 * t)
                   + 0.12 * math.sin(TAU * 300 * t) * (0.7 + 0.3 * math.sin(TAU * 1.5 * t)))
    return out


def rain_loop():
    rng = random.Random(41)
    out = seamless(noise(6.0, 0, 6500, 900, rng=rng), 1.0)
    for _ in range(260):
        add(out, tone(rng.uniform(900, 2600), rng.uniform(500, 900), 0.03, 110), rng.random() * 5.0,
            rng.uniform(0.05, 0.25), True)
    return out


def city_loop():
    """A big city a few streets away."""
    rng = random.Random(42)
    out = seamless(noise(13.0, 0, 240, 35, rng=rng), 1.0)
    add(out, seamless(noise(13.0, 0, 900, 300, rng=rng), 1.0), gain=0.14)
    # Horns, far off and dull.
    for at, pitch, length in ((2.1, 311, 0.5), (2.8, 311, 0.9), (7.6, 247, 1.1), (10.2, 370, 0.4)):
        horn = [a + b for a, b in zip(tone(pitch, pitch, length, 0.8, "saw", 0.05),
                                      tone(pitch * 1.26, pitch * 1.26, length, 0.8, "saw", 0.05))]
        add(out, smooth(smooth(horn, 420), 420), at, 0.09, True)
    return out


def car_loop():
    """Tyres on a wet road, with an electric whine under it."""
    rng = random.Random(43)
    out = seamless(noise(4.0, 0, 2600, 350, rng=rng), 1.0)
    return [v + 0.05 * math.sin(TAU * 220 * i / RATE) for i, v in enumerate(out)]


def flyer_loop():
    """Lift rings: a deep throb and a thin whistle."""
    rng = random.Random(44)
    air = seamless(noise(3.0, 0, 700, 90, rng=rng), 1.0)
    return [0.7 * v + 0.3 * math.sin(TAU * 74 * i / RATE) * (0.75 + 0.25 * math.sin(TAU * 7 * i / RATE))
            + 0.05 * math.sin(TAU * 592 * i / RATE) for i, v in enumerate(air)]


def train_loop():
    """Wheels over the joints in the rails, and a lot of steel."""
    rng = random.Random(45)
    out = seamless(noise(3.4, 0, 320, 30, rng=rng), 1.0)
    out = [v * 1.2 for v in out]
    for at in (0.0, 0.17, 1.2, 1.37):
        add(out, metal(150, 0.3, 16, rng=rng), at, 0.3, True)
        add(out, noise(0.09, 45, 900, 60, rng=rng), at, 0.7, True)
    return out


# --- Weapons ---

def _shot(seed, body, tail, crack, seconds=0.6, low=60):
    """A gun: a sharp crack, a thump and a tail that rolls away between buildings."""
    rng, track = random.Random(seed), silence(seconds)
    add(track, noise(0.05, 60, 12000, 1500, 0.0004, rng), gain=crack)
    add(track, noise(0.16, 26, body, 120, 0.0006, rng), gain=1.1)
    add(track, tone(low * 3, low, 0.16, 20), gain=1.0)
    add(track, smooth(noise(seconds, 7.5, tail, 90, 0.004, rng), tail), 0.01, 0.55)
    return track


def shot_pistol(): return _shot(61, 4200, 1500, 1.0, 0.5, 70)
def shot_heavy(): return _shot(62, 3000, 1300, 1.2, 0.9, 44)
def shot_smg(): return _shot(63, 5200, 1900, 0.8, 0.32, 92)
def shot_rifle(): return _shot(64, 4600, 1700, 1.1, 0.55, 64)
def shot_mg(): return _shot(65, 3400, 1400, 0.9, 0.42, 50)
def shot_shotgun(): return _shot(66, 2600, 1100, 1.0, 1.0, 40)


def shot_hush():
    track = silence(0.22)
    add(track, smooth(noise(0.1, 40, 2600, 200, 0.001, random.Random(67)), 2200), gain=1.0)
    add(track, metal(900, 0.12, 40), 0.02, 0.25)
    return track


def shot_dart():
    track = silence(0.3)
    add(track, noise(0.12, 30, 6000, 1800, 0.002, random.Random(68)), gain=0.8)
    return add(track, tone(500, 180, 0.12, 24), gain=0.5)


def shot_bolt():
    track = silence(0.5)
    add(track, pluck(95, 0.45, 0.985, 0.8, random.Random(69)), gain=1.0)
    return add(track, noise(0.14, 20, 5000, 1500, 0.01, random.Random(70)), gain=0.35)


def swing():
    return smooth(noise(0.28, 9, 2400, 400, 0.09, random.Random(71)), 2600)


def shield_hit():
    track = silence(0.6)
    add(track, metal(310, 0.6, 9), gain=1.0)
    return add(track, noise(0.04, 60, 9000, 2000, rng=random.Random(72)), gain=0.8)


def android_break():
    """Falling apart: a crunch, sparks and a voice running down."""
    rng, track = random.Random(73), silence(1.2)
    add(track, noise(0.2, 16, 3000, 200, rng=rng), gain=1.0)
    for i in range(6):
        add(track, noise(0.03, 70, 10000, 3000, rng=rng), 0.08 + i * rng.uniform(0.05, 0.1), 0.6)
    add(track, tone(420, 55, 0.8, 3, "saw"), 0.05, 0.35)
    add(track, metal(150, 0.6, 9), 0.5, 0.8)
    return add(track, metal(210, 0.4, 12), 0.72, 0.5)


def zap():
    rng, track = random.Random(74), silence(0.7)
    for i in range(14):
        add(track, tone(rng.uniform(90, 160), 60, 0.05, 20, "saw"), i * 0.04, 0.6)
        add(track, noise(0.03, 60, 12000, 3000, rng=rng), i * 0.04 + rng.uniform(0, 0.02), 0.7)
    return track


def smoke():
    return smooth(noise(1.6, 2.2, 7000, 900, 0.03, random.Random(75)), 5000)


def drone_loop():
    count = int(0.5 * RATE)
    return [0.4 * math.sin(TAU * 220 * i / RATE) + 0.3 * math.sin(TAU * 226 * i / RATE)
            + 0.25 * math.sin(TAU * 440 * i / RATE) * math.sin(TAU * 24 * i / RATE) for i in range(count)]


def radio_beep():
    track = silence(0.5)
    add(track, tone(1450, 1450, 0.09, 6, "square"), gain=0.5)
    add(track, tone(1450, 1450, 0.09, 6, "square"), 0.14, 0.5)
    return add(track, noise(0.2, 14, 3500, 1200, 0.01, random.Random(76)), 0.26, 0.25)


def mark():
    out = silence(0.32)
    add(out, tone(880, 880, 0.12, 26), 0.0, 0.7)
    add(out, tone(1320, 1320, 0.22, 16), 0.08, 0.9)
    return out


def draw():
    track = silence(0.25)
    add(track, noise(0.09, 26, 3500, 600, 0.02, random.Random(77)), gain=0.6)
    return add(track, metal(1300, 0.08, 45), 0.11, 0.5)


def reload():
    rng, track = random.Random(78), silence(0.8)
    add(track, metal(700, 0.1, 40), gain=0.7)
    add(track, noise(0.06, 40, 4000, 500, rng=rng), 0.34, 0.8)
    add(track, metal(1000, 0.1, 38), 0.35, 0.7)
    return add(track, metal(1500, 0.09, 45), 0.6, 0.6)


def empty():
    return add(silence(0.12), metal(1900, 0.06, 60), gain=0.8)


def hit():
    return add(silence(0.1), metal(2100, 0.08, 45), gain=0.7)


def hit_break():
    track = silence(0.35)
    add(track, metal(1500, 0.2, 20), gain=0.8)
    return add(track, tone(520, 180, 0.2, 14, "square"), 0.03, 0.4)


def hurt():
    track = silence(0.4)
    add(track, tone(150, 60, 0.2, 14), gain=1.0)
    return add(track, smooth(noise(0.18, 18, 1800, 200, rng=random.Random(79)), 1500), gain=0.8)


# --- The vault ---

def _voice(notes, seconds, seed, breath=0.12):
    """A grumpy human-ish voice: a buzzing throat through two mouth shapes.
    notes: (at, length, pitch from, pitch to, mouth 1, mouth 2)."""
    rng, track = random.Random(seed), silence(seconds)
    for at, length, start, end, low, high in notes:
        throat = tone(start, end, length, 1.2, "saw", 0.03)
        hiss = noise(length, 1.5, 3000, 300, 0.03, rng)
        throat = [v + h * breath * 4 for v, h in zip(throat, hiss)]
        for mouth, gain in ((low, 1.0), (high, 0.55)):
            # A resonance: rings at one pitch when pushed.
            r = math.exp(-math.pi * 110 / RATE)
            a, b = 2 * r * math.cos(TAU * mouth / RATE), -r * r
            y1 = y2 = 0.0
            out = []
            for v in throat:
                y = v * (1 - r) + a * y1 + b * y2
                y1, y2 = y, y1
                out.append(y)
            add(track, out, at, gain)
    return track


def ozmo_snore():
    rng, track = random.Random(91), silence(2.6)
    rasp = smooth(noise(1.2, 0.6, 900, 120, 0.5, rng), 700)
    add(track, [v * (0.55 + 0.45 * math.sin(TAU * 27 * i / RATE)) for i, v in enumerate(rasp)], 0.0, 1.0)
    return add(track, smooth(noise(1.0, 2.2, 1400, 300, 0.25, rng), 1200), 1.45, 0.35)


def ozmo_huh():
    return _voice([(0.0, 0.16, 105, 120, 500, 1100), (0.22, 0.4, 115, 175, 650, 1250)], 0.7, 92)


def ozmo_yell():
    return _voice([(0.0, 0.28, 210, 260, 720, 1300), (0.34, 0.2, 240, 220, 480, 1750), (0.6, 0.75, 270, 180, 760, 1250)], 1.45, 93, 0.2)


def ozmo_whimper():
    return _voice([(i * 0.24, 0.2, 230 - i * 12, 200 - i * 12, 420, 1900) for i in range(4)], 1.05, 94, 0.25)


def _babble(seed, pitch, syllables, spread=0.22, gap=0.03):
    """Speech without words: a row of vowels that rises and falls like a sentence."""
    rng = random.Random(seed)
    vowels = ((730, 1090), (270, 2290), (530, 1840), (300, 870), (570, 840), (440, 1020), (660, 1720))
    notes, at = [], 0.0
    for i in range(syllables):
        long = rng.uniform(0.07, 0.15) * (1.5 if i == syllables - 1 else 1)
        base = pitch * (1.12 - 0.25 * i / syllables) * rng.uniform(1 - spread, 1 + spread)
        notes.append((at, long, base, base * rng.uniform(0.85, 1.12), *rng.choice(vowels)))
        at += long + gap * rng.uniform(0.3, 2.2)
    return _voice(notes, at + 0.12, seed, 0.14)


def _through_speaker(sound, hum, low):
    out = [v * (0.55 + 0.45 * math.cos(2 * math.pi * hum * i / RATE)) for i, v in enumerate(sound)]
    deep = smooth(out, low)
    return [max(-0.6, min(0.6, (v - d) * 2.2)) for v, d in zip(out, deep)]


def guard_talk_1(): return _through_speaker(_babble(111, 96, 9, 0.08), 58, 180)
def guard_talk_2(): return _through_speaker(_babble(112, 92, 7, 0.08), 58, 180)
def person_talk_1(): return _babble(113, 150, 9)
def person_talk_2(): return _babble(114, 155, 7)
def moth_talk_1(): return _through_speaker(_babble(115, 205, 11, 0.16), 0.0, 420)
def moth_talk_2(): return _through_speaker(_babble(116, 200, 8, 0.16), 0.0, 420)


def power_off():
    track = silence(1.6)
    add(track, metal(210, 0.3, 14), gain=0.9)
    add(track, tone(120, 118, 0.12, 8, "saw"), 0.02, 0.5)
    return add(track, smooth(tone(190, 28, 1.4, 2.2, "saw"), 700), 0.08, 0.7)


def power_on():
    track = silence(1.1)
    add(track, metal(240, 0.25, 16), gain=0.9)
    return add(track, smooth(tone(40, 120, 0.9, 1.8, "saw"), 800), 0.05, 0.6)


def torch():
    return add(metal(1900, 0.05, 90), tone(700, 500, 0.03, 90), 0.012, 0.6)


def door_open():
    rng, track = random.Random(81), silence(0.8)
    add(track, metal(420, 0.12, 30), gain=0.8)
    add(track, smooth(noise(0.5, 6, 900, 200, 0.1, rng), 900), 0.08, 0.7)
    return add(track, tone(110, 70, 0.2, 14), 0.5, 0.8)


def vault_open():
    rng, track = random.Random(82), silence(2.2)
    for i in range(3):
        add(track, metal(150 + i * 20, 0.5, 9), i * 0.22, 0.9)
    add(track, smooth(noise(1.3, 1.8, 500, 60, 0.3, rng), 450), 0.6, 1.1)
    return add(track, tone(70, 38, 0.7, 5), 1.4, 1.0)


def drill_loop():
    """Half a second of motor. Every part fits the length a whole number of times, so it loops."""
    count, rng = int(0.5 * RATE), random.Random(83)
    grit = smooth([rng.uniform(-1, 1) for _ in range(count)], 3500)
    return [0.35 * (2 * ((i * 118 / RATE) % 1) - 1) + 0.2 * (2 * ((i * 354 / RATE) % 1) - 1)
            + 0.7 * grit[i] * (0.6 + 0.4 * math.sin(TAU * 24 * i / RATE)) for i in range(count)]


def drill_jam():
    track = silence(0.9)
    add(track, tone(330, 50, 0.5, 5, "saw"), gain=0.7)
    add(track, metal(260, 0.5, 12), 0.05, 1.0)
    return add(track, metal(190, 0.3, 14), 0.4, 0.8)


def laser_trip():
    track = silence(0.7)
    for i in range(4):
        add(track, tone(1900, 1300, 0.12, 8, "square"), i * 0.15, 0.5)
    return track


# --- Music ---

BEAT = 0.6
BARS = 8
ROOTS = (0, 0, -4, -4, 5, 5, 7, 7)  # D, B flat, G, A


def note(steps):
    """Pitch of a note, counted in semitones from the low D."""
    return 73.416 * 2 ** (steps / 12)


def _song():
    return silence(BEAT * 4 * BARS)


def _hit(track, sound, bar, beat, gain):
    add(track, sound, (bar * 4 + beat) * BEAT, gain, True)


def music_base():
    """Tiptoeing: a plucked bass, soft ticks and a far-off drone."""
    track, rng = _song(), random.Random(50)
    for bar, root in enumerate(ROOTS):
        line = ((0, 0), (1.5, 7), (2, 10), (3, 12)) if bar % 2 == 0 else ((0, 0), (1, 3), (2.5, 7), (3.5, 6))
        for beat, step in line:
            _hit(track, pluck(note(root + step), 1.1, 0.994, 0.3, rng), bar, beat, 0.9)
        for beat in (1, 3):
            _hit(track, noise(0.05, 70, 9000, 4000, rng=rng), bar, beat, 0.4)
        _hit(track, noise(0.03, 110, 9000, 5000, rng=rng), bar, 2.67, 0.25)
        for step in (12, 19):
            _hit(track, smooth(tone(note(root + step), note(root + step), BEAT * 4.4, 0.25, "tri", 0.6), 600), bar, 0, 0.13)
    return track


def music_tune():
    """A wandering tune for the menu, on something like a vibraphone."""
    track = _song()
    tune = ((0, 0, 36), (0, 1.5, 39), (0, 2, 43), (1, 1, 42), (1, 2.5, 39), (2, 0, 41), (2, 1.5, 44), (2, 3, 48),
            (3, 1, 46), (3, 2.5, 44), (4, 0, 43), (4, 1.5, 46), (4, 2, 41), (5, 1, 39), (5, 3, 38),
            (6, 0, 37), (6, 1.5, 40), (6, 2.5, 43), (7, 0.5, 46), (7, 2, 45))
    for bar, beat, step in tune:
        pitch = note(step)
        sound = add(tone(pitch, pitch, 1.8, 2.4), tone(pitch * 4, pitch * 4, 0.3, 14), gain=0.2)
        wobble = [v * (0.8 + 0.2 * math.sin(TAU * 5 * i / RATE)) for i, v in enumerate(sound)]
        _hit(track, wobble, bar, beat, 0.5)
        _hit(track, wobble, bar, beat + 0.75, 0.13)
    return track


def music_tense():
    """Somebody is suspicious: a muted pulse, a heartbeat and brushes."""
    track, rng = _song(), random.Random(51)
    for bar, root in enumerate(ROOTS):
        for i in range(16):
            step = (24, 24, 27, 24, 31, 24, 30, 24)[i % 8]
            sound = smooth(tone(note(root + step), note(root + step), 0.13, 20, "square"), 1500)
            _hit(track, sound, bar, i / 4, 0.42 if i % 4 == 0 else 0.26)
        for beat in (0, 0.5, 2, 2.5):
            _hit(track, tone(85, 42, 0.22, 16), bar, beat, 1.1)
        for beat in (1, 3):
            _hit(track, noise(0.14, 22, 4500, 900, 0.01, rng), bar, beat, 0.6)
    return track


def music_alarm():
    """Run: a driving bass, four kicks a bar and brassy stabs."""
    track, rng = _song(), random.Random(52)
    for bar, root in enumerate(ROOTS):
        for i in range(8):
            step = (12, 12, 24, 12, 12, 15, 24, 19)[i]
            _hit(track, smooth(tone(note(root + step), note(root + step), 0.26, 8, "saw"), 1100), bar, i / 2, 0.75)
        for beat in range(4):
            _hit(track, tone(150, 42, 0.24, 14), bar, beat, 1.4)
            _hit(track, noise(0.05, 60, 9000, 3500, rng=rng), bar, beat + 0.5, 0.6)
        for beat in (1, 3):
            _hit(track, noise(0.2, 16, 5500, 500, rng=rng), bar, beat, 1.1)
        for beat in ((0, 1.5) if bar % 2 == 0 else (0, 0.75, 1.5, 3.5)):
            for step in (24, 27, 31):
                _hit(track, smooth(tone(note(root + step), note(root + step), 0.3, 9, "saw"), 2400), bar, beat, 0.26)
    return track


def music_assault():
    """Goes on top of the alarm while the police are inside: an acid bass that
    opens and closes, rolling hats, a big snare and a lead like a siren."""
    track, rng = _song(), random.Random(53)
    line = (12, 12, 24, 12, 15, 12, 24, 27, 12, 12, 24, 19, 12, 22, 24, 18)
    for bar, root in enumerate(ROOTS):
        for i, step in enumerate(line):
            pitch = note(root + step)
            open_ = 500 + 2600 * (0.5 - 0.5 * math.cos(TAU * (bar * 16 + i) / 64))
            sound = smooth(smooth(tone(pitch, pitch, 0.16, 11, "saw"), open_), open_ * 1.4)
            _hit(track, sound, bar, i / 4, 0.8 if i % 4 == 0 else 0.6)
            _hit(track, noise(0.035, 90, 10000, 6000, rng=rng), bar, i / 4, 0.5 if i % 4 == 2 else 0.22)
        for beat in (0, 0.75, 1.5, 2, 2.75, 3.5):
            _hit(track, tone(170, 40, 0.26, 12), bar, beat, 1.0)
        for beat in (1, 3):
            _hit(track, noise(0.3, 11, 7000, 700, rng=rng), bar, beat, 1.2)
            _hit(track, tone(240, 150, 0.16, 18, "tri"), bar, beat, 0.8)
        lead = ((0, 36, 1.4), (1.5, 39, 0.4), (2, 38, 1.8)) if bar % 2 == 0 else ((0, 43, 0.9), (1, 42, 0.9), (2, 39, 1.8))
        for beat, step, length in lead:
            pitch = note(root * 0 + step)
            for detune in (0.994, 1.006):
                _hit(track, smooth(tone(pitch * detune * 0.97, pitch * detune, length * BEAT, 1.6, "saw", 0.02), 2600), bar, beat, 0.16)
    # The last bar rolls into the first.
    for i in range(16):
        _hit(track, noise(0.09, 30, 6000, 900, rng=rng), 7, i / 4, 0.25 + 0.06 * i)
    return track


def music_lounge():
    """The hideout: a lazy, swung beat under soft chords, with a dusty needle."""
    track, rng = _song(), random.Random(54)
    chords = ((0, 3, 7, 10), (0, 3, 7, 14), (0, 4, 7, 11), (0, 4, 7, 14), (0, 3, 7, 10), (0, 3, 9, 10), (0, 4, 10, 13), (0, 4, 10, 15))
    for bar, root in enumerate(ROOTS):
        for beat, gain in ((0, 1.0), (2.67, 0.55)):
            for i, step in enumerate(chords[bar]):
                pitch = note(24 + root + step)
                key = add(tone(pitch, pitch, 1.9, 1.9, "tri", 0.01), tone(pitch * 2.003, pitch * 2.003, 0.8, 5), gain=0.35)
                _hit(track, smooth(key, 1300), bar, beat + i * 0.03, 0.2 * gain)
        for beat, step in ((0, 0), (1.67, 0), (2, 7), (3.67, 10)):
            _hit(track, smooth(tone(note(root + step), note(root + step), 0.5, 5, "tri", 0.01), 420), bar, beat, 1.0)
        for beat in (0, 1.67, 2.33):
            _hit(track, tone(105, 45, 0.24, 13), bar, beat, 1.0)
        for beat in (1, 3):
            _hit(track, noise(0.13, 26, 3600, 900, rng=rng), bar, beat, 0.75)
        for beat in range(4):
            _hit(track, noise(0.04, 70, 7500, 4500, rng=rng), bar, beat, 0.22)
            _hit(track, noise(0.04, 80, 7500, 4500, rng=rng), bar, beat + 0.67, 0.13)
    for _ in range(70):
        add(track, noise(0.006, 400, 6000, 1500, rng=rng), rng.uniform(0, BEAT * 32 - 0.1), rng.uniform(0.05, 0.2), True)
    return track


def club_loop():
    """What the Flatline plays all night: four on the floor, an acid line, and a
    heart monitor that keeps the tune. Eight bars at 124 beats a minute."""
    beat, rng = 60 / 124, random.Random(55)
    track = silence(beat * 32)
    roots = (0, 0, 3, 3, 5, 5, -2, -2)
    line = (12, 12, 24, 12, 15, 12, 22, 24, 12, 19, 12, 24, 15, 12, 10, 22)
    kick = add(tone(165, 44, 0.3, 11), noise(0.02, 160, 7000, 1500, rng=rng), gain=0.5)
    clap = smooth(noise(0.2, 17, 5200, 900, rng=rng), 5200)
    for bar, root in enumerate(roots):
        for b in range(4):
            at = (bar * 4 + b) * beat
            if not (bar == 7 and b == 3):
                add(track, kick, at, 1.7, True)
            add(track, noise(0.07, 42, 9500, 5200, rng=rng), at + beat / 2, 0.75, True)
            for q in range(4):
                add(track, noise(0.03, 110, 9500, 6000, rng=rng), at + q * beat / 4, 0.2, True)
            if b % 2:
                add(track, clap, at, 1.0, True)
            pitch = note(root)
            add(track, smooth(tone(pitch, pitch, beat * 0.42, 5, "saw", 0.01), 480), at + beat / 2, 1.0, True)
        for i, step in enumerate(line):
            pitch = note(root + step)
            open_ = 420 + 2300 * (0.5 - 0.5 * math.cos(TAU * (bar * 16 + i) / 128))
            add(track, smooth(smooth(tone(pitch, pitch, 0.13, 13, "saw"), open_), open_ * 1.5), (bar * 4 + i / 4) * beat, 0.5, True)
        for b, high in ((0, 48), (1.5, 48), (3, 51 if bar % 2 else 46)):
            pitch = note(root + high)
            add(track, tone(pitch, pitch, 0.16, 9, attack=0.004), (bar * 4 + b) * beat, 0.32, True)
            add(track, tone(pitch, pitch, 0.16, 9), (bar * 4 + b + 0.75) * beat, 0.11, True)
        for step in (24, 27, 31):
            pitch = note(root + step)
            add(track, smooth(tone(pitch, pitch * 1.002, beat * 0.5, 4, "saw", 0.02), 900), (bar * 4 + 2.5) * beat, 0.24, True)
    return track


# --- Saving ---

# --- Handling weapons, and people ---

def _clicks(seconds, seed, *hits):
    """Small metal parts. hits: (at, pitch, seconds, loudness)."""
    rng, track = random.Random(seed), silence(seconds)
    for at, pitch, length, gain in hits:
        add(track, metal(pitch, length, 4.5 / length, rng=rng), at, gain)
        add(track, noise(0.03, 90, 6000, 900, rng=rng), at, gain * 0.7)
    return track


def mag_out():
    track = _clicks(0.4, 201, (0.0, 1500, 0.05, 0.7), (0.05, 520, 0.09, 0.5))
    return add(track, noise(0.16, 14, 3200, 700, 0.03, random.Random(201)), 0.05, 0.5)


def mag_in():
    track = _clicks(0.4, 202, (0.1, 430, 0.12, 1.0), (0.13, 1250, 0.06, 0.7))
    add(track, noise(0.1, 14, 3000, 700, 0.04, random.Random(202)), 0.0, 0.35)
    return add(track, tone(130, 70, 0.08, 40), 0.1, 0.6)


def bolt():
    track = _clicks(0.45, 203, (0.0, 900, 0.07, 0.6), (0.17, 620, 0.11, 1.0), (0.185, 1700, 0.05, 0.5))
    return add(track, noise(0.13, 16, 4000, 900, 0.02, random.Random(203)), 0.03, 0.4)


def pump():
    track = _clicks(0.5, 204, (0.02, 380, 0.12, 0.9), (0.2, 330, 0.14, 1.0), (0.215, 1100, 0.06, 0.5))
    add(track, noise(0.12, 13, 2600, 500, 0.02, random.Random(204)), 0.0, 0.6)
    return add(track, noise(0.12, 13, 2600, 500, 0.02, random.Random(205)), 0.17, 0.6)


def shell_in():
    track = _clicks(0.3, 206, (0.06, 760, 0.07, 0.8), (0.11, 1300, 0.04, 0.6))
    return add(track, noise(0.09, 22, 2400, 500, 0.02, random.Random(206)), 0.0, 0.4)


def string():
    rng, track = random.Random(207), silence(0.6)
    for i in range(6):
        add(track, noise(0.04, 60, 2600, 500, rng=rng), i * 0.055, 0.3 + i * 0.08)
    return add(track, _clicks(0.2, 208, (0.0, 700, 0.1, 1.0)), 0.36, 1.0)


def casing():
    return add(add(silence(0.35), metal(3100, 0.14, 26)), metal(3400, 0.1, 36), 0.1, 0.4)


def casings():
    rng, track = random.Random(209), silence(0.7)
    for i in range(5):
        add(track, metal(rng.uniform(2700, 3600), 0.14, 26), rng.uniform(0, 0.3), rng.uniform(0.5, 1.0))
    return track


def mask():
    """A visor that seals: cloth, a clack, then electronics waking up."""
    track = _clicks(0.9, 210, (0.3, 480, 0.1, 1.0), (0.34, 1400, 0.05, 0.5))
    add(track, noise(0.28, 7, 1800, 250, 0.1, random.Random(210)), 0.0, 0.5)
    return add(track, tone(420, 1500, 0.3, 7, "triangle", 0.05), 0.42, 0.3)


def throw():
    return smooth(noise(0.35, 9, 1900, 260, 0.08, random.Random(211)), 2400)


def tie():
    rng, track = random.Random(212), silence(0.6)
    for i in range(11):
        add(track, noise(0.016, 160, 5200, 1500, rng=rng), 0.05 + i * 0.026, 0.8)
    return add(track, metal(1900, 0.05, 60), 0.36, 0.5)


def shout():
    return _voice([(0.0, 0.2, 165, 205, 700, 1250), (0.25, 0.16, 190, 175, 560, 1050), (0.44, 0.42, 225, 150, 780, 1300)], 0.95, 213, 0.28)


def psst():
    rng, track = random.Random(214), silence(0.6)
    add(track, noise(0.3, 6, 9000, 3400, 0.05, rng), 0.0, 1.0)
    return add(track, noise(0.03, 70, 7000, 1500, rng=rng), 0.31, 0.6)


def gasp():
    return add(_voice([(0.02, 0.3, 300, 390, 820, 1500)], 0.6, 215, 0.5), noise(0.3, 6, 5200, 900, 0.09, random.Random(215)), 0.0, 0.4)


def scream():
    track = _voice([(0.0, 0.16, 360, 520, 900, 1500), (0.15, 0.85, 540, 400, 1000, 1700)], 1.2, 216, 0.22)
    return [math.tanh(v * 2.2) for v in track]


def whimper():
    return _voice([(i * 0.3, 0.2, 310 - i * 14, 260 - i * 12, 460, 1900) for i in range(4)], 1.35, 217, 0.3)


def crowd_loop():
    """A room with a few people talking low."""
    rng, track = random.Random(218), silence(9.0)
    at = 0.0
    while at < 9.0:
        who = rng.choice((104, 118, 176, 201))
        notes = [(i * 0.17, rng.uniform(0.09, 0.2), who * rng.uniform(0.92, 1.12), who * rng.uniform(0.85, 1.05),
                  rng.choice((420, 560, 690)), rng.choice((1050, 1500, 1850))) for i in range(rng.randint(3, 8))]
        add(track, smooth(_voice(notes, 1.7, rng.randint(1, 9999), 0.2), 900), at, rng.uniform(0.25, 0.7), True)
        at += rng.uniform(0.5, 1.2)
    return track


def phone_ring():
    track = silence(1.6)
    for i in range(2):
        ring = [a * b for a, b in zip(tone(820, 820, 0.55, 0.5, "triangle"), [0.6 + 0.4 * math.sin(TAU * 22 * i / RATE) for i in range(int(0.55 * RATE))])]
        add(track, ring, i * 0.7, 0.8)
    return track


def whiz():
    return smooth(noise(0.22, 12, 7000, 1500, 0.03, random.Random(219)), 5200)


def ricochet():
    track = add(silence(0.6), metal(1500, 0.12, 40), gain=0.7)
    return add(track, tone(2900, 1100, 0.45, 7, "triangle", 0.01), 0.015, 0.5)


def armor_break():
    rng, track = random.Random(220), silence(0.7)
    for i in range(9):
        add(track, metal(rng.uniform(1400, 3800), 0.16, 24), rng.uniform(0, 0.22), rng.uniform(0.3, 0.8))
    return add(track, tone(240, 60, 0.3, 11), gain=1.0)


def armor_back():
    track = add(silence(0.6), tone(330, 660, 0.3, 6, "triangle", 0.03), gain=0.6)
    return add(track, tone(660, 990, 0.25, 9, "triangle", 0.02), 0.16, 0.5)


def heart_loop():
    track = silence(1.0)
    add(track, tone(72, 42, 0.18, 14), 0.02, 1.0)
    return add(track, tone(62, 38, 0.2, 14), 0.26, 0.7)


def wave_start():
    """A police horn over the whole block."""
    track = silence(2.2)
    for pitch in (98, 147, 196):
        add(track, smooth(tone(pitch, pitch * 0.99, 1.9, 0.9, "saw", 0.06), 1300), 0.0, 0.4)
    return add(track, noise(0.6, 5, 700, 0, 0.01, random.Random(221)), 0.0, 0.5)


def wave_end():
    track = silence(1.6)
    for i, pitch in enumerate((392, 330, 262)):
        add(track, tone(pitch, pitch, 0.7, 4, "triangle", 0.02), i * 0.22, 0.5)
    return track


def zipper():
    rng, count = random.Random(222), int(0.5 * RATE)
    raw = noise(0.5, 1, 6000, 900, 0.05, rng)
    return [raw[i] * (0.4 + 0.6 * abs(math.sin(TAU * (30 + 60 * i / count) * i / RATE))) for i in range(count)]


def lever():
    return _clicks(0.35, 223, (0.0, 260, 0.18, 1.0), (0.09, 540, 0.1, 0.6))


def typing_loop():
    rng, track = random.Random(224), silence(2.4)
    at = 0.0
    while at < 2.3:
        add(track, noise(0.02, 130, 4600, 900, rng=rng), at, rng.uniform(0.5, 1.0), True)
        at += rng.choice((0.07, 0.09, 0.11, 0.13, 0.28))
    for at in (0.6, 1.7):
        add(track, tone(1250, 1250, 0.05, 30), at, 0.2)
    return track


EFFECTS = (
    club_loop,
    ui_hover, ui_click, step_1, step_2, step_3, step_4, guard_step_1, guard_step_2, land, body_fall, punch,
    bag_up, bag_drop, safe_open, safe_tear, case_open, slide, shutter, paper, key, smash, power_down,
    work_loop, force_loop, fuse_beep, blast, notice, guard_hm, guard_alert, caught, arrested, freed, cash,
    win, lose, alarm_loop, siren_loop, wind_loop, hum_loop, rain_loop,
    city_loop, car_loop, flyer_loop, train_loop,
    shot_pistol, shot_heavy, shot_smg, shot_rifle, shot_mg, shot_shotgun, shot_hush, shot_dart, shot_bolt, swing,
    ozmo_snore, ozmo_huh, ozmo_yell, ozmo_whimper, power_off, power_on, torch,
    door_open, vault_open, drill_loop, drill_jam, laser_trip,
    shield_hit, android_break, zap, smoke, drone_loop, radio_beep, draw, reload, empty, hit, hit_break, hurt,
    mag_out, mag_in, bolt, pump, shell_in, string, casing, casings, mask, throw, tie, shout, psst, gasp, scream, whimper,
    crowd_loop, phone_ring, whiz, ricochet, armor_break, armor_back, heart_loop, wave_start, wave_end, zipper, lever, typing_loop,
    power_up, power_ready, decoy_loop,
    mark, guard_talk_1, guard_talk_2, person_talk_1, person_talk_2, moth_talk_1, moth_talk_2,
)
MUSIC = (music_base, music_tune, music_tense, music_alarm, music_assault, music_lounge)


def make(name):
    sound = globals()[name]()
    average = sum(sound) / len(sound)
    peak = max(abs(v - average) for v in sound)
    folder = "music" if name.startswith("music_") else "sfx"
    path = HERE / folder / (name.removeprefix("music_") + ".wav")
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(array("h", (int((v - average) / peak * 0.85 * 32767) for v in sound)).tobytes())
    return "%-14s %5.2f s" % (name, len(sound) / RATE)


if __name__ == "__main__":
    wanted = sys.argv[1:] or [f.__name__ for f in MUSIC + EFFECTS]
    with ProcessPoolExecutor(max_workers=4) as pool:
        for line in pool.map(make, wanted):
            print(line)
