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


# --- Music: eight bars in D minor at 100 beats a minute ---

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


# --- Saving ---

EFFECTS = (
    ui_hover, ui_click, step_1, step_2, step_3, step_4, guard_step_1, guard_step_2, land, body_fall, punch,
    bag_up, bag_drop, safe_open, safe_tear, case_open, slide, shutter, paper, key, smash, power_down,
    work_loop, force_loop, fuse_beep, blast, notice, guard_hm, guard_alert, caught, arrested, freed, cash,
    win, lose, alarm_loop, siren_loop, wind_loop, hum_loop, rain_loop,
)
MUSIC = (music_base, music_tune, music_tense, music_alarm)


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
