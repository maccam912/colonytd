# /// script
# dependencies = ["soundfile","numpy"]
# ///
"""The Barley Mow, original pastoral in three. Plucked strings and recorder."""

from pathlib import Path
import numpy as np
import soundfile as sf

rng = np.random.default_rng(4373)
hz = 32000
beat = 0.782
n = 96
music = np.zeros((round(hz * beat * 3 * n), 2))


def note(pitch, start, length, voice, vol, pan):
    t = np.arange(int(hz * length)) / hz
    w = np.pi * 2 * 440 * 2 ** ((pitch - 69) / 12)
    if voice == "wind":
        phase = w * t + 0.14 * np.sin(2 * np.pi * 4.8 * t) * np.minimum(1, t * 3)
        envelope = (1 - np.exp(-t * 13)) * np.minimum(1, (length - t) * 4)
        y = (
            np.sin(phase) + 0.13 * np.sin(2 * phase) + 0.07 * np.sin(3 * phase)
        ) * envelope
        y *= 1 + 0.04 * np.cos(33 * t)
    else:
        y = sum(
            (1 / j**1.4)
            * np.sin(w * t * j * (1 + 0.000075 * j * j))
            * np.exp(-j * 0.84 * t)
            for j in range(1, 7)
        )
        y *= np.minimum(1, t * 72) * np.minimum(1, (length - t) * 4)
    i = int(hz * start)
    m = np.column_stack((y * (1 - pan), y * (1 + pan))) * vol
    a = min(len(m), len(music) - i)
    music[i : i + a] += m[:a]
    if a < len(m):
        music[: len(m) - a] += m[a:]


chords = [
    [43, 55, 59, 62, 67],
    [50, 57, 62, 66, 69],
    [40, 55, 59, 64, 67],
    [36, 55, 60, 64, 67],
    [45, 57, 60, 64, 69],
    [38, 54, 57, 62, 66],
]
parts = [[0, 1, 2, 3, 0, 4, 5, 0], [3, 0, 4, 1, 2, 3, 5, 0], [2, 0, 3, 4, 0, 2, 1, 5]]
airs = [
    [[71, 74], [69], [67, 64], [64, 67], [62, 59], [60, 64], [66, 69], [67]],
    [[72, 76], [74, 71], [69, 72], [74], [71, 67], [64, 67], [69, 66], [67]],
    [[64, 67], [71, 69], [67], [64, 60], [62, 67], [64, 71], [69], [66, 62]],
]
for bar in range(n):
    phrase = bar // 8
    j = [0, 1, 0, 2, 1, 2, 0, 1, 2, 0, 1, 0][phrase]
    chord = chords[parts[j][bar % 8]]
    b = bar * 3 * beat
    if phrase in [3, 7, 11] and bar % 8 > 4:
        continue
    note(chord[0], b, 3.3, "bass", 0.19, -0.12)
    for i, k in enumerate(
        [[1, 2, 3, 4, 3], [2, 3, 1, 4, 2], [1, 3, 2, 4, 3]][phrase % 3]
    ):
        if phrase % 3 == 0 and i % 2 == 0:
            continue
        note(
            chord[k],
            b + beat * (i + 1) * 0.5 + rng.random() * 0.032,
            2.1,
            "harp",
            rng.uniform(0.049, 0.097),
            (-1) ** i * 0.39,
        )
    if phrase in [0, 2, 5, 6, 8, 9]:
        for i, k in enumerate(airs[j][bar % 8]):
            length = 2.82 if len(airs[j][bar % 8]) == 1 else (1.95 if i == 0 else 1.02)
            note(
                k,
                b + beat * 2 * i + 0.015,
                length * beat,
                "wind" if phrase in [2, 6, 8] else "harp",
                0.088 if phrase in [2, 6, 8] else 0.157,
                0.15,
            )
for i in range(12):
    music += np.roll(music[:, ::-1], rng.integers(1400, 14980), axis=0) * 0.067
music *= 0.75 / np.max(abs(music))
with sf.SoundFile(
    Path(__file__).resolve().parents[1] / "sounds" / "air.ogg",
    mode="w",
    samplerate=hz,
    channels=2,
    subtype="VORBIS",
) as song:
    for block in np.array_split(music, 800):
        song.write(block)
