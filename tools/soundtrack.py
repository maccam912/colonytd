"""Original two-movement score for Lanternwake. No network or external samples."""
from pathlib import Path

import numpy as np
import soundfile as sf


OUT = Path(__file__).resolve().parents[1] / "assets/audio"
RATE = 32000
TAU = 2 * np.pi

# D major. The first two bars of the A section are the keeper's call.
HARBOR = [
    [(38, 57, 62, 66, 69), (35, 54, 62, 66, 69), (31, 55, 59, 62, 69), (33, 52, 61, 64, 69),
     (38, 57, 62, 66, 71), (42, 57, 62, 66, 69), (31, 55, 59, 62, 69), (33, 55, 62, 64, 69)],
    [(35, 54, 62, 66, 69), (33, 57, 61, 64, 69), (31, 55, 59, 62, 66), (30, 57, 62, 66, 69),
     (28, 55, 59, 62, 67), (30, 54, 57, 61, 66), (31, 55, 59, 62, 69), (33, 57, 61, 64, 69)],
    [(31, 55, 59, 62, 69), (33, 57, 61, 64, 69), (35, 54, 59, 62, 69), (30, 57, 62, 66, 69),
     (28, 55, 59, 64, 67), (31, 55, 59, 62, 69), (33, 57, 62, 64, 69), (38, 54, 57, 62, 66)],
]
# Six eighths per bar. Zero holds the previous pitch. Negative marks a rest.
CALLS = [
    [[74,0,0,69,0,71], [78,0,0,76,74,0], [71,0,0,69,0,67], [69,0,0,0,0,-1],
     [66,0,69,74,0,76], [78,0,0,81,0,0], [79,78,76,74,0,71], [69,0,0,0,-1,0]],
    [[71,0,0,74,0,78], [76,0,73,69,0,0], [71,0,74,69,0,0], [66,0,0,0,0,-1],
     [67,0,0,71,0,74], [73,0,0,69,0,0], [71,0,69,74,0,76], [73,0,0,0,-1,0]],
    [[79,0,0,0,78,76], [73,0,69,76,0,0], [78,0,0,74,0,71], [69,0,0,0,-1,0],
     [67,0,71,76,0,74], [71,0,0,69,0,67], [69,0,0,73,0,0], [74,0,0,0,0,0]],
]
# A minor / D minor answer in 4/4. Bass, fifth and open voices.
SURGE = [
    (38, 45, 53, 57, 64), (38, 45, 53, 57, 62), (34, 41, 53, 57, 62), (36, 43, 52, 55, 60),
    (38, 45, 53, 57, 62), (33, 40, 52, 55, 60), (31, 38, 50, 55, 58), (33, 40, 52, 57, 62),
    (34, 41, 53, 57, 62), (36, 43, 52, 55, 60), (38, 45, 53, 57, 64), (38, 45, 53, 57, 62),
    (31, 38, 50, 55, 58), (34, 41, 53, 57, 62), (33, 40, 52, 57, 62), (33, 40, 52, 57, 61),
]
ANSWER = [74,69,65,64,62,0,58,57,62,65,72,69,67,65,64,61]


class Movement:
    def __init__(self, bars, meter, bpm, seed):
        self.rng = np.random.default_rng(seed)
        self.length = round(RATE * bars * meter * 30 / bpm)
        self.buffer = np.zeros((self.length, 2), dtype=np.float32)
        self.step = self.length / (bars * meter)

    def note(self, at, length, midi, kind, amplitude, pan=0):
        pitch = 440 * 2 ** ((midi - 69 + self.rng.normal(0, 0.018)) / 12)
        d = length * self.step / RATE
        tail = dict(harp=1.55, bell=2.2, bass=.4, reed=.38, silk=.94, drum=.26, sand=.08)[kind]
        t = np.arange(round((d + tail) * RATE), dtype=np.float32) / RATE
        phase = t * TAU * pitch
        noise = self.rng.normal(0, 1, len(t)).astype(np.float32)
        if kind == "harp":
            s = np.sin(phase) + .19 * np.sin(phase * 2.003) + .07 * np.sin(phase * 3.01)
            s += .13 * noise * np.exp(-t * 90)
            s *= np.exp(-t * 2.9) * (1 - np.exp(-t * 310))
        elif kind == "bell":
            s = np.sin(phase) + .32 * np.sin(phase * 2.003) + .12 * np.sin(phase * 2.996)
            s += .08 * np.sin(phase * 5.39) * np.exp(-t * 8)
            s *= np.exp(-t * 2.25) * (1 - np.exp(-t * 156))
        elif kind == "bass":
            s = .8 * np.sin(phase) + .44 * np.sin(phase * 2.001) + .19 * np.sin(phase * 3.003)
            s *= .8 * (1 - np.exp(-t * 23)) * np.exp(-t * .81)
        elif kind == "reed":
            phase += .38 * np.sin(t * 32) * (1 - np.exp(-t * 3.0)) + .34 * np.exp(-t * 14)
            s = np.sin(phase) + .085 * np.sin(phase * 2) + .13 * np.sin(phase * 3)
            s += .019 * noise
            s *= (1 - np.exp(-t * 15)) * (.84 + .16 * np.cos(t * 5))
        elif kind == "silk":
            s = .45 * np.sin(.997 * phase) + .55 * np.sin(1.003 * phase)
            s += .25 * np.sin(phase * 2 + .4 * np.sin(t * 22)) + .09 * np.sin(phase * 3.007)
            s *= np.sin(np.clip(t / (d + tail), 0, 1) * np.pi) ** 1.5
        elif kind == "drum":
            phase += 8 * (1 - np.exp(-t * 49))
            s = np.sin(phase) + .57 * np.sin(phase * 1.55) + .23 * np.sin(phase * 2.29)
            s += .14 * noise * np.exp(-t * 52)
            s *= np.exp(-t * 10) * (1 - np.exp(-t * 540))
        else:
            s = (noise - np.roll(noise, 1)) * np.exp(-t * 32) * (1 - np.exp(-t * 70))
        s *= np.exp(-np.maximum(t - d, 0) * (7 / tail))
        s *= amplitude * self.rng.uniform(.90, 1.06)
        left = round(self.step * at + RATE * self.rng.uniform(-.009, .009)) % self.length
        n = min(self.length - left, len(s))
        gains = np.sqrt([1 - pan, 1 + pan])
        self.buffer[left:left+n] += s[:n, None] * gains
        self.buffer[:len(s)-n] += s[n:, None] * gains

    def render(self, name):
        # A short stereo space with circular delay lines, including the loop seam.
        wet = self.buffer.copy()
        for i, ms in enumerate([72, 137, 219, 341, 479, 657, 831, 1047, 1253]):
            wet += np.roll(self.buffer[:, ::-1 if i % 2 else 1], round(ms * RATE / 1000), axis=0) * (.19 * .79 ** i)
        wet *= .095 / np.std(wet)
        wet = .95 * np.tanh(wet)
        sf.write(OUT / (name + ".ogg"), wet, RATE)
        print(name, self.length / RATE, np.max(abs(wet)), np.std(wet))


def watch():
    score = Movement(64, 6, 88, 910)
    note = score.note
    # The sound opens up for two reprises, then dissolves into a quieter coda.
    for section, part in enumerate([0, 0, 1, 2, 0, 1, 2, 0]):
        for j, (root, *upper) in enumerate(HARBOR[part]):
            at = (section * 8 + j) * 6
            if section == 7 and j >= 4:
                if j == 4:
                    note(at, 6, 62, "bell", .24)
                continue
            if section not in [0, 7] or j % 2 == 0:
                note(at, 5, root + 12, "bass", .44)
            if section not in [0, 4, 7]:
                for i, pitch in enumerate(upper[:3]):
                    note(at - .5, 6, pitch, "silk", .145, [-.57, .3, .53][i])
            pattern = [[0,1,2,3,-1,2], [0,-1,2,1,-1,-1], [0,2,3,1,2,3]][section % 3]
            for k, voice in enumerate(pattern):
                if voice >= 0 and (section != 7 or k in [0,2,3]):
                    note(at + k, 1.7, upper[voice], "harp", .21 if k % 3 else .26, -.25)
            if section in [0, 2, 3, 5, 6]:
                phrase = CALLS[part][j]
                for k, pitch in enumerate(phrase):
                    if pitch <= 0:
                        continue
                    n = 1
                    while k + n < len(phrase) and phrase[k+n] == 0:
                        n += 1
                    if section in [0, 5]:
                        note(at + k, n, pitch, "bell", .255, .24)
                    else:
                        note(at + k, n - .16, pitch, "reed", .27, .15)
            if section in [1, 4, 6] and j % 2 == 1:
                note(at + 3, 2, upper[1] + 12, "bell", .136, .52)
                note(at + 5, 2, upper[0] + 12, "bell", .118, .23)
    score.render("watch")


def squall():
    score = Movement(48, 8, 99, 230)
    note = score.note
    for bar in range(48):
        part, j = divmod(bar, 16)
        root, fifth, *upper = SURGE[j]
        at = bar * 8
        note(at, 3.4, root + 12, "bass", .38)
        note(at + 4, 2.3, fifth + 12, "bass", .255)
        for k, pitch in enumerate(upper):
            note(at - 1, 9, pitch, "silk", .22, [-.4, .21, .45][k])
        if bar < 44:
            for k in ([0, 3, 6] if part == 0 else [0, 3, 4, 6.5]):
                note(at + k, .45, 41 if not k else 48, "drum", .39 if not k else .19, -.115)
            for k in ([1, 3, 7] if part == 0 else [1, 2, 3, 5, 6, 7]):
                note(at + k, .32, 60, "sand", .027, .35)
        if part > 0 or j % 4 < 2:
            for k, voice in enumerate([0,1,2,1,0,2,0,1]):
                if part == 2 or k % 2 == 0:
                    note(at + k, 1.0, upper[voice] + (12 if k % 2 else 0), "harp", .17, -.28)
        if ANSWER[j] and (part == 1 or (part == 2 and j < 8)):
            note(at, 6, ANSWER[j], "reed", .215, .18)
        if j % 4 == 0:
            note(at, 3, upper[1] + 12, "bell", .149, .44)
            note(at + 3, 2, upper[0] + 12, "bell", .116, .36)
    score.render("squall")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    watch()
    squall()
