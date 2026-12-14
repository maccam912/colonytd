# /// script
# requires-python = ">=3.10"
# dependencies = ["soundfile", "numpy"]
# ///
"""Generate missing Croft sound assets. Requires ELEVENLABS_API_KEY."""

import io
import json
import os
from pathlib import Path
import urllib.request
import numpy as np
import soundfile as sf

CUES = {
    "pasture": (
        19,
        "Rural English pasture in spring. Larks and sparrows, distant sheep, breeze through leaves, gentle and natural. Seamless ambience.",
    ),
    "owls": (
        18,
        "Woodland ambience at night in a medieval village, soft wind and crickets, a distant owl now and then. Seamless ambience.",
    ),
    "rain": (
        14,
        "Steady gentle rainfall on thatch, water drops falling on leaves. Seamless field recording, no thunder.",
    ),
    "build": (
        0.92,
        "Two quick wooden mallet knocks and a last little shake as a wooden frame settles.",
    ),
    "harvest": (
        0.75,
        "Apples dropping softly into a wicker basket, quick crunchy rustle of dry leaves.",
    ),
    "alarm": (
        2.2,
        "Urgent warning, a small bronze bell ringing rapidly in the distant village. Clear attack and decay.",
    ),
    "bell": (
        0.95,
        "Single mellow glockenspiel ding with a beautiful decay, rounded and soft.",
    ),
    "snare": (0.55, "Comical springy rope boing followed by a fluttering net."),
    "coin": (0.7, "Several pennies jingle as they are dropped in a leather purse."),
    "come": (
        1.7,
        "A wooden cottage door opens with a squeak, followed by the warm chime of two hanging bells.",
    ),
    "gone": (
        1.5,
        "A wooden front door swings shut. Low, woody thud with a touch of reverb.",
    ),
    "dawn": (
        2.7,
        "One distant cockerel crow in a rural English farmyard with soft birds.",
    ),
    "grab": (
        0.65,
        "A cloth sack snatched off a wooden table with a thump and a sharp rustle.",
    ),
    "tap": (
        0.5,
        "One little wooden button click. Short and tactile like a mahjong tile, dry.",
    ),
    "paper": (0.75, "Crisp single page turn in a heavy old book, intimate and quick."),
}
out = Path(__file__).resolve().parents[1] / "sounds"
out.mkdir(exist_ok=True)


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


for key, (seconds, prompt) in CUES.items():
    path = out / (key + ".ogg")
    if path.exists():
        continue
    print(key, flush=True)
    data = json.dumps(
        dict(
            text=prompt + " No speech. No music.",
            loop=seconds >= 10,
            duration_seconds=seconds,
            model_id="eleven_text_to_sound_v3",
        )
    )
    req = urllib.request.Request(
        "https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128",
        data=data.encode(),
        headers={
            "xi-api-key": os.environ["ELEVENLABS_API_KEY"],
            "Content-Type": "application/json",
        },
    )
    with urllib.request.build_opener(NoRedirect()).open(req, timeout=120) as response:
        a, hz = sf.read(io.BytesIO(response.read()))
    if a.ndim == 2:
        a = a.mean(1)
    a -= np.mean(a)
    a *= min(0.92 / max(abs(a)), 0.10 / max(np.std(a), 0.00001))
    x = np.linspace(0, 1, 440)
    a[:440] *= x
    a[-440:] *= 1 - x
    sf.write(path, a, hz, format="OGG", subtype="VORBIS")
