# Sound of the islands

Lanternwake plays all of its sound locally. The APK ships with the finished tracks and has no dependency on a sound service. The effects slider controls actions and announcements. The music slider controls both the sea and the score.

## Sources

* ElevenLabs generated 17 one-shot effects and the two shore recordings for this game with `eleven_text_to_sound_v3`. The complete prompts are in [sound.py](../tools/sound.py). The one-shots are leveled mono WAVs. The generator trims silence, adjusts pitch and frequency balance for small speakers and doubles some cues with a celesta. The shore and tide loops use a half-second crossfade at their joins.
* [soundtrack.py](../tools/soundtrack.py) contains the original score, instruments and stereo rendering code. The two Ogg movements use no sampled recordings. **Watch** runs 2 minutes 11 seconds in a rocking six-eight. The high opening notes form the keeper's call, which comes back in the victory chimes. **Squall** runs 1 minute 56 seconds. It answers the call in a minor key over low drums and plucked strings.

The day and night movements each resume where they faded out. The shorter sea loops drift against the score, so waves land at different places in a phrase. In [audio.gd](../scripts/audio.gd), five of the ten effect voices handle combat. The others keep interface sounds and the warning bell audible when towers are busy. Major announcements temporarily lower the background mix.

## Checking playback

After Git LFS has fetched the assets, run the following from the root of the project.

```sh
godot --headless --import
godot --headless --script tools/sound_check.gd
```

The optional check takes about 11 seconds. It plays every cue, changes the time of day, checks the peak during simultaneous attacks, verifies silence at zero volume and resumes the daytime mix.

## Rebuilding audio

These steps are optional. A normal game build uses the committed assets.

Install NumPy and SoundFile in a Python environment. Run `python3 tools/soundtrack.py` to render both instrumental movements locally. For effects, supply `ELEVENLABS_API_KEY` in the environment. Running `python3 tools/sound.py` makes paid API calls for missing effects only. Give it individual names, such as `python3 tools/sound.py tap bell`, to limit the request. Use `--cache` with a directory outside the repository to retain raw generations for mixing. Regenerating a prompt can produce a different performance.
