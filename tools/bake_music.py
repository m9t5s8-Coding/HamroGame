#!/usr/bin/env python3
"""Synthesises the game's music from scratch and writes looping Ogg files.

Needs numpy and ffmpeg. Run from the project root: python3 tools/bake_music.py
Every layer of a theme has the same length, so layers can fade in and out in step.
"""
import subprocess
import sys
import numpy as np

RATE = 32000
rng = np.random.default_rng(7)


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


class Track:
    def __init__(self, beats, bpm):
        self.beat = 60.0 / bpm
        self.out = np.zeros(int(beats * self.beat * RATE))

    def add(self, at, sound, level=1.0):
        """Tails wrap round to the start, which keeps the loop seamless."""
        start = int(at * self.beat * RATE)
        place = (start + np.arange(len(sound))) % len(self.out)
        np.add.at(self.out, place, sound * level)

    def save(self, name, wet=0.25, seconds=1.8):
        n = len(self.out)
        tail = rng.standard_normal(n) * np.exp(-np.arange(n) / RATE * 6.9 / seconds)
        spectrum = np.fft.rfft(tail)
        # A dull room: high frequencies die away.
        spectrum /= 1 + (np.fft.rfftfreq(n, 1 / RATE) / 1800) ** 2
        room = np.fft.irfft(np.fft.rfft(self.out) * spectrum, n)
        room *= np.abs(self.out).max() / max(np.abs(room).max(), 1e-9)
        mix = self.out * (1 - wet) + room * wet
        mix *= 0.7 / max(np.abs(mix).max(), 1e-9)
        pcm = (mix * 32767).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "3", f"audio/music/{name}.ogg"], input=pcm, check=True)


def clock(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def pluck(note, seconds=1.4):
    t, f = clock(seconds), hz(note)
    s = sum(np.sin(2 * np.pi * f * k * t) / k ** 1.3 * np.exp(-t * (2.2 + 1.5 * k)) for k in range(1, 8))
    return s * np.minimum(t / 0.004, 1)


def flute(note, seconds):
    t, f = clock(seconds + 0.15), hz(note)
    vibrato = 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(t / 0.5, 1)
    phase = 2 * np.pi * f * (t + np.cumsum(vibrato) / RATE)
    breath = np.convolve(rng.standard_normal(len(t)), np.ones(6) / 6, "same") * 0.05
    s = np.sin(phase) + 0.25 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase) + breath
    return s * np.minimum(t / 0.06, 1) * np.clip((seconds + 0.15 - t) / 0.15, 0, 1)


def pad(note, seconds):
    t, f = clock(seconds), hz(note)
    s = sum(np.sin(2 * np.pi * f * d * k * t + k) / k ** 1.8 for d in (0.997, 1.0, 1.004) for k in range(1, 6))
    return s / 3 * np.sin(np.pi * t / seconds) ** 0.7


def bell(note, seconds=4.0):
    t, f = clock(seconds), hz(note)
    parts = [(0.5, .5, .7), (1, 1, 1.0), (1.19, .5, 1.4), (2.0, .5, 2.0), (2.74, .3, 3.0), (3.76, .15, 4.5)]
    return sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) for r, a, d in parts) * np.minimum(t / 0.003, 1)


def drum(low=62.0, seconds=0.5, snap=0.15):
    t = clock(seconds)
    body = np.sin(2 * np.pi * (low * t + low * 0.09 * (1 - np.exp(-t * 26)))) * np.exp(-t * 9)
    return body + rng.standard_normal(len(t)) * np.exp(-t * 60) * snap


def tick(seconds=0.07):
    t = clock(seconds)
    return np.diff(rng.standard_normal(len(t) + 1)) * np.exp(-t * 70) * 0.3


def valley():
    beats, bpm = 64, 96
    # Bright pentatonic on D. The tune stops short; the last phrase is its own layer.
    chords = [(50, 57, 62, 66), (47, 54, 59, 62), (43, 50, 59, 62), (45, 52, 57, 64)] * 4
    base = Track(beats, bpm)
    for bar, notes in enumerate(chords):
        for step, pick in enumerate((0, 2, 3, 2, 1, 2, 3, 2)):
            base.add(bar * 4 + step / 2, pluck(notes[pick]), 0.55 if step % 4 else 0.8)
    base.save("valley_base")
    tune = Track(beats, bpm)
    phrase = [(0, 74, 1.5), (1.5, 76, .5), (2, 78, 2), (4, 81, 1), (5, 78, 1), (6, 76, 2),
              (8, 74, 1), (9, 71, 1), (10, 74, 2), (12, 76, 3.5)]
    for at, note, long in phrase:
        tune.add(at, flute(note, long * tune.beat), 0.6)
        tune.add(32 + at, flute(note, long * tune.beat), 0.6)
    for at, note, long in [(16, 81, 1.5), (17.5, 83, .5), (18, 81, 2), (20, 78, 2), (22, 76, 2), (24, 74, 2), (26, 76, 1), (27, 78, 1)]:
        tune.add(at, flute(note, long * tune.beat), 0.55)
    tune.save("valley_tune", 0.35)
    ending = Track(beats, bpm)
    for at, note, long in [(28, 76, 1), (29, 74, 3), (48, 81, 1.5), (49.5, 83, .5), (50, 86, 2), (52, 83, 1), (53, 81, 1), (54, 78, 2),
                           (56, 76, 1), (57, 78, 1), (58, 76, 1), (59, 74, 1), (60, 74, 3.5)]:
        ending.add(at, flute(note, long * ending.beat), 0.6)
        ending.add(at, pluck(note - 12, 1.8), 0.35)
    ending.save("valley_ending", 0.35)
    fight = Track(beats, bpm)
    for bar in range(16):
        for at, low in ((0, 58), (1.5, 74), (2, 58), (3, 74), (3.5, 74)):
            fight.add(bar * 4 + at, drum(low), 1.0 if at == 0 else 0.65)
        for half in range(8):
            fight.add(bar * 4 + half / 2, tick(), 0.6)
        fight.add(bar * 4, pad(chords[bar][0] - 12, 4 * fight.beat), 0.5)
    fight.save("valley_fight", 0.12)


def cistern():
    beats, bpm = 40, 60
    roots = [38, 38, 41, 36, 38, 38, 34, 36, 38, 33]
    drone = Track(beats, bpm)
    for bar, note in enumerate(roots):
        drone.add(bar * 4, pad(note, 5.5), 0.8)
        drone.add(bar * 4, pad(note + 7, 5.5), 0.4)
    drone.save("cistern_1", 0.5, 4.0)
    bells = Track(beats, bpm)
    for at, note in [(0, 74), (3, 69), (8, 72), (10, 77), (16, 74), (19, 69), (24, 70), (27, 65), (32, 74), (36, 73)]:
        bells.add(at, bell(note), 0.6)
    bells.save("cistern_2", 0.5, 4.0)
    drops = Track(beats, bpm)
    for bar, note in enumerate(roots):
        for at, step in ((0.5, 24), (1.5, 31), (2.5, 36), (3.5, 31)):
            drops.add(bar * 4 + at, pluck(note + step, 1.8), 0.5)
    drops.save("cistern_3", 0.45, 3.0)
    voice = Track(beats, bpm)
    for at, note, long in [(4, 74, 3), (7, 77, 1), (8, 76, 4), (14, 72, 2), (16, 74, 6), (24, 74, 2), (26, 77, 2), (28, 79, 3), (31, 77, 1), (32, 74, 6)]:
        voice.add(at, flute(note - 12, long * voice.beat), 0.5)
    voice.save("cistern_4", 0.5, 4.0)


def ondru():
    beats, bpm = 64, 104
    roots = [38, 38, 34, 36, 38, 38, 41, 33] * 2
    base = Track(beats, bpm)
    for bar, note in enumerate(roots):
        base.add(bar * 4, bell(note + 12, 3.5), 0.7)
        base.add(bar * 4, pad(note, 4.2 * base.beat), 0.8)
        for at in (0, 0.75, 1.5, 2, 2.75, 3.5):
            base.add(bar * 4 + at, drum(52), 1.0 if at in (0, 2) else 0.55)
    base.save("ondru_1", 0.2)
    strings = Track(beats, bpm)
    for bar, note in enumerate(roots):
        for step in range(8):
            strings.add(bar * 4 + step / 2, pluck(note + 24 + (0, 7, 12, 7, 3, 7, 12, 15)[step], 0.7), 0.6)
    strings.save("ondru_2", 0.2)
    lead = Track(beats, bpm)
    for half in (0, 32):
        for at, note, long in [(0, 74, 3), (3, 77, 1), (4, 76, 2), (6, 74, 2), (8, 70, 4), (12, 72, 3), (15, 74, 1),
                               (16, 81, 3), (19, 79, 1), (20, 77, 4), (24, 77, 2), (26, 79, 2), (28, 76, 4)]:
            lead.add(half + at, flute(note, long * lead.beat), 0.6)
            lead.add(half + at, bell(note - 12, 2.0), 0.3)
    lead.save("ondru_3", 0.3)


def voice(note, seconds, bright=0.0):
    """A wordless singer: harmonics shaped by two formants."""
    t, f = clock(seconds + 0.3), hz(note)
    sway = f * t + 0.012 * f / 5.0 * np.sin(2 * np.pi * 5.0 * t) * np.minimum(t / 0.6, 1)
    s = np.zeros(len(t))
    for k in range(1, 14):
        h = f * k
        s += np.sin(2 * np.pi * sway * k) * (np.exp(-((h - 600 - bright) / 240) ** 2) + 0.55 * np.exp(-((h - 1020 - bright) / 260) ** 2) + 0.18 / k)
    return s * 0.6 * np.minimum(t / 0.22, 1) * np.clip((seconds + 0.3 - t) / 0.3, 0, 1)


def wood(note, seconds=0.35):
    t, f = clock(seconds), hz(note)
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 16) + 0.4 * np.sin(2 * np.pi * f * 3.9 * t) * np.exp(-t * 40)) * np.minimum(t / 0.002, 1)


def mossgrave():
    # Dorian on D, slow, with the top voice missing near the tree.
    beats, bpm = 48, 72
    roots = [38, 38, 43, 38, 41, 36, 43, 38, 38, 45, 43, 38]
    low = Track(beats, bpm)
    for bar, note in enumerate(roots):
        low.add(bar * 4, pad(note, 5.2 * low.beat), 0.9)
        low.add(bar * 4 + 2, pad(note + 7, 3.4 * low.beat), 0.4)
        for at, step in ((0, 24), (1.5, 31), (2.5, 26), (3, 33)):
            low.add(bar * 4 + at, wood(note + step), 0.5)
    low.save("moss_strings", 0.35, 2.6)
    top = Track(beats, bpm)
    for at, note, long in [(2, 69, 2), (4, 72, 3), (8, 71, 2), (10, 69, 2), (12, 65, 4), (18, 69, 2), (20, 74, 3), (24, 72, 2), (26, 71, 2),
                           (28, 67, 4), (34, 69, 2), (36, 72, 2), (38, 71, 2), (40, 69, 5)]:
        top.add(at, voice(note, long * top.beat), 0.6)
    top.save("moss_voices", 0.5, 3.4)
    answer = Track(beats, bpm)
    for at, note, long in [(0, 74, 2), (6, 77, 2), (14, 74, 1), (15, 76, 1), (16, 77, 2), (22, 79, 2), (30, 74, 2), (32, 77, 2), (44, 74, 4)]:
        answer.add(at, voice(note, long * answer.beat, 120), 0.45)
        answer.add(at, pluck(note, 1.8), 0.35)
    answer.save("moss_answer", 0.45, 3.0)
    fight = Track(beats, bpm)
    for bar in range(12):
        for at, deep in ((0, 50), (0.75, 66), (1.5, 50), (2, 66), (2.75, 50), (3.5, 74)):
            fight.add(bar * 4 + at, drum(deep), 1.0 if at == 0 else 0.6)
        for half in range(8):
            fight.add(bar * 4 + half / 2, wood(roots[bar] + 36 + (0, 7, 3, 10)[half % 4], 0.2), 0.4)
    fight.save("moss_fight", 0.15)


def choir():
    beats, bpm = 40, 60
    floor = Track(beats, bpm)
    for bar, note in enumerate([38, 38, 34, 41, 36, 38, 38, 43, 41, 38]):
        floor.add(bar * 4, pad(note, 5.4), 0.8)
    floor.save("choir_floor", 0.5, 4.0)
    parts = {"choir_low": [(0, 50, 4), (4, 53, 4), (8, 46, 4), (12, 48, 4), (16, 48, 3), (19, 50, 5), (24, 50, 4), (28, 55, 4), (32, 53, 4), (36, 50, 4)],
             "choir_middle": [(2, 57, 3), (6, 60, 2), (8, 58, 4), (14, 57, 2), (16, 55, 4), (22, 57, 2), (24, 62, 4), (30, 58, 2), (32, 57, 4), (38, 57, 2)],
             "choir_high": [(1, 65, 3), (5, 69, 3), (9, 70, 3), (13, 69, 2), (17, 67, 3), (21, 65, 3), (25, 69, 3), (29, 74, 3), (33, 72, 3), (37, 69, 3)]}
    for i, (name, notes) in enumerate(parts.items()):
        track = Track(beats, bpm)
        for at, note, long in notes:
            track.add(at, voice(note, long * track.beat, 70 * i), 0.7)
        track.save(name, 0.55, 4.5)


def sylvane():
    # Three in a bar, so it never quite feels like walking.
    beats, bpm = 48, 126
    roots = [38, 38, 36, 36, 34, 34, 33, 33] * 2
    one = Track(beats, bpm)
    for bar, note in enumerate(roots):
        one.add(bar * 3, pad(note, 3.4 * one.beat), 0.8)
        one.add(bar * 3, drum(50), 1.0)
        one.add(bar * 3 + 1, drum(78), 0.5)
        one.add(bar * 3 + 2, drum(78), 0.5)
        for step in range(6):
            one.add(bar * 3 + step / 2, pluck(note + 24 + (0, 7, 12, 15, 12, 7)[step], 0.6), 0.45)
    one.save("sylvane_1", 0.25)
    two = Track(beats, bpm)
    for half in (0, 24):
        for at, note, long in [(0, 62, 3), (3, 65, 3), (6, 64, 3), (9, 60, 3), (12, 62, 2), (14, 65, 4), (18, 61, 3), (21, 57, 3)]:
            two.add(half + at, voice(note, long * two.beat), 0.6)
            two.add(half + at, voice(note + 7, long * two.beat, 60), 0.35)
    two.save("sylvane_2", 0.4, 2.4)
    three = Track(beats, bpm)
    for half in (0, 24):
        for at, note, long in [(0, 74, 2), (2, 77, 1), (3, 81, 3), (6, 79, 2), (8, 76, 1), (9, 72, 3), (12, 77, 2), (14, 74, 1), (15, 70, 3), (18, 73, 3), (21, 76, 3)]:
            three.add(half + at, voice(note, long * three.beat, 160), 0.7)
        for beat in range(24):
            three.add(half + beat, tick(), 0.7)
    three.save("sylvane_3", 0.35)


if __name__ == "__main__":
    # Name themes on the command line to bake only those.
    every = [valley, cistern, ondru, mossgrave, choir, sylvane]
    for theme in every:
        if len(sys.argv) < 2 or theme.__name__ in sys.argv[1:]:
            theme()
