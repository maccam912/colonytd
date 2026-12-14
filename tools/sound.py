"""Recreate missing Lanternwake effects with ElevenLabs. See docs/audio.md."""
import argparse
from io import BytesIO
import json
import os
from pathlib import Path
import urllib.request

import numpy as np
import soundfile as sf

OUT = Path(__file__).resolve().parents[1] / "assets/audio"
AMBIENCE = {"shore", "tide"}
CUES = {
    "tap": (0.5, "Immediate single tactile button click, small wooden tile flicked against another with a bright hollow clok. Soft and friendly."),
    "build": (1.0, "Snug wooden cabin construction. A quick series of two mallet knocks followed by a chunky heavy wood clunk and a small rustle."),
    "upgrade": (1.2, "A mechanical clockwork brass latch winds up then locks into place with a shimmering ascending chime."),
    "sell": (0.7, "Two old brass coins slide together then drop into a small soft leather purse. Crisp metallic clink."),
    "collect": (0.55, "Quick soft rattle of seeds landing in a basket with a little bell jingle at the end. Cheerful."),
    "bell": (3.2, "A single beautiful deep bronze bell sounds across the water. Old lighthouse keeper bell with a long warm resonant tail."),
    "dusk": (3.5, "Old harbor foghorn through a thick mysterious fog. One lonely distant resonant low tone, slowly swells then fades."),
    "win": (3.1, "Dawn breaking, a soft magical whoosh into a cascade of ascending joyful glittering wind chimes and songbird chirps."),
    "lose": (2.8, "A large lantern flame is snuffed out with a sudden gust of wind and a sad descending ghostly sigh fading into silence."),
    "bow": (0.55, "Single short soft woody elastic twang and airy whistle past, fast attack. Tiny and playful."),
    "frost": (0.85, "A sudden frosty magic spell. Sharp cold breath, little crunchy crystalline crackles receding quickly."),
    "burst": (0.95, "Sudden compact bassy magic impact with a quick spray of rattling pebbles falling to the ground."),
    "spark": (0.65, "One little arc of electricity whips and snaps with a fizzy crackling tail. Gentle and bright."),
    "hit": (0.5, "Quick single tiny wet thup sound, a little water balloon pops. Dry close mic."),
    "leak": (1.3, "A menacing little ghost makes a low watery growl, followed by a dull wooden crash and splash."),
    "skill": (1.4, "A powerful magical wave sweeps by in a warm velvet rising whoosh with a sparkling glassy resonance."),
    "research": (1.35, "Quick flutter of old parchment pages turning, followed by two bright celesta discovery notes."),
    "shore": (18, "Seamless loop of a peaceful seaside village on a breezy summer morning. Quiet rippling water lapping at a wooden jetty, leaves rustling in a light wind, sparse distant seabirds."),
    "tide": (18, "Seamless loop of a windswept rocky shore at midnight. Distant waves breaking on a beach with a low steady rumble, eerie moaning sea breeze. Spacious, dark and atmospheric."),
}


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def generate(name, duration, prompt):
    payload = {"text": prompt + " Fantasy game sound effect. No speech, no music.",
               "loop": name in AMBIENCE, "duration_seconds": duration,
               "model_id": "eleven_text_to_sound_v3"}
    request = urllib.request.Request(
        "https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128",
        data=json.dumps(payload).encode(),
        headers={"xi-api-key": os.environ["ELEVENLABS_API_KEY"], "Content-Type": "application/json"})
    with urllib.request.build_opener(NoRedirect()).open(request, timeout=150) as response:
        return response.read()


def voice(name, audio, rate):
    # Fold sub-bass thumps up into a range small phone speakers can convey.
    if name in ("build", "burst", "leak", "hit"):
        audio = audio + .33 * np.tanh(5 * audio) + .9 * audio**2
    hz = np.fft.rfftfreq(len(audio), d=1/rate)
    high_pass = 1 - 1 / (1 + (hz / 62) ** 3)
    low_pass = 1 / (1 + (hz / 6900) ** 4)
    audio = np.fft.irfft(np.fft.rfft(audio) * high_pass * low_pass, n=len(audio))
    speed = {"bell": .706, "collect": .68, "upgrade": .76, "spark": .86, "burst": 1.47}.get(name, 1)
    if speed != 1:
        audio = np.interp(np.arange(0, len(audio), speed), np.arange(len(audio)), audio)
    # Celesta doubles the keeper's call in settlement and result cues.
    motif = {
        "collect": (.08, [81], .155),
        "upgrade": (.092, [74, 78, 81], .18),
        "research": (.14, [69, 71, 78], .18),
        "win": (.26, [74, 69, 71, 78, 81, 86], .39),
        "lose": (.33, [62, 57, 53, 52], .4),
    }
    if name in motif:
        step, notes, decay = motif[name]
        end = int((step * (len(notes) - 1) + 4 * decay) * rate)
        audio = np.pad(audio, (0, max(0, end - len(audio))))
        size = int(.05 * rate)
        gain = np.std(audio[:len(audio)//size*size].reshape(-1, size), axis=1).max()
        for i, midi in enumerate(notes):
            offset = int(i * step * rate)
            t = np.arange(len(audio) - offset) / rate
            phase = 2 * np.pi * 440 * 2 ** ((midi - 69) / 12) * t
            note = np.sin(phase) + .26 * np.sin(phase * 2.002) + .063 * np.sin(phase * 4.23)
            audio[offset:] += gain * note * (1 - np.exp(-240*t)) * np.exp(-t/decay)
    return audio


def finish(name, data, output):
    audio, rate = sf.read(BytesIO(data), always_2d=True)
    if name in AMBIENCE:
        # Wrap both sides of the encoder padding into a single smooth splice.
        count = rate // 2
        audio = audio[rate // 10 : -rate // 10]
        fade = np.linspace(0, 1, count)[:, None] * np.pi * 0.5
        audio[:count] = audio[:count] * np.sin(fade) + audio[-count:] * np.cos(fade)
        audio = audio[:-count]
        if audio.shape[1] == 1:
            audio = np.repeat(audio, 2, axis=1)
    else:
        audio = audio.mean(axis=1)
        active = np.where(np.abs(audio) > np.max(np.abs(audio)) * .023)[0]
        audio = audio[max(0, active[0] - int(rate * .007)) : active[-1] + int(rate * .15)]
        audio = voice(name, audio, rate)
        fade = min(rate // 32, len(audio) // 3)
        audio[:60] *= np.linspace(0, 1, 60)
        audio[-fade:] *= np.linspace(1, 0, fade)
    # Match the loudest ~60ms of each effect, retaining transient headroom.
    n = min(rate // 16, len(audio))
    power = np.square(audio[:len(audio) // n * n]).reshape(len(audio) // n, -1).mean(axis=1)
    audio *= min(.82 / np.max(np.abs(audio)), .17 / np.sqrt(np.max(power)))
    sf.write(output, audio, rate)
    print(f"{name:>10s}  {len(audio)/rate:.2f} s  peak {np.max(np.abs(audio)):.2f}", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cues", nargs="*", help="names of effects to make, default all missing")
    parser.add_argument("--cache", type=Path, help="optional directory outside the project for raw generations")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    for cue in args.cues or CUES.keys():
        if cue not in CUES:
            parser.error(f"unknown cue {cue}")
        path = OUT / (cue + (".ogg" if cue in AMBIENCE else ".wav"))
        if path.exists():
            continue
        raw = args.cache / f"{cue}.mp3" if args.cache else None
        if raw and raw.exists():
            blob = raw.read_bytes()
        else:
            print(f"Generating {cue}", flush=True)
            blob = generate(cue, *CUES[cue])
            if raw:
                raw.parent.mkdir(parents=True, exist_ok=True)
                raw.write_bytes(blob)
        finish(cue, blob, path)
