extends SceneTree
## Optional real-time playback check for the audio mix, including the dummy driver.
## Run after importing with godot --headless --script tools/sound_check.gd.

var capture := AudioEffectCapture.new()
var audio := preload("res://scripts/audio.gd").new()


func _initialize() -> void:
	call_deferred("_check")


func _check() -> void:
	capture.buffer_length = 1.0
	var slot := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, capture, slot)
	root.add_child(audio)
	audio._rng.seed = 87
	audio.ambience("title")
	for key in audio.CUES:
		audio.play(key)
		await create_timer(0.06).timeout
	var ok := audio._beds[0].playing and audio._beds[2].playing
	for stream in audio._streams.values():
		ok = ok and is_instance_valid(stream) and stream.get_length() > 0
	audio.ambience("night")
	await create_timer(2.5).timeout
	ok = ok and audio._beds[1].playing and audio._beds[3].playing and audio._beds[2].stream_paused
	capture.clear_buffer()
	var peak := 0.0
	var frames := 0
	for i in 80:
		for key in audio.COMBAT:
			audio.play(key)
		if i % 8 == 0:
			audio.play("leak")
			audio.play("tap")
		if i % 27 == 1:
			audio.play("skill")
			audio.play("win")
		await create_timer(0.055).timeout
		var buffer := capture.get_buffer(capture.get_frames_available())
		frames += buffer.size()
		for frame in buffer:
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	print("Frames ", frames, "   peak ", peak)
	ok = ok and frames > 0 and peak > 0.01 and peak < 1.0
	audio.volume(0.0, 0.0)
	await create_timer(0.15).timeout
	capture.clear_buffer()
	await create_timer(0.4).timeout
	ok = ok and capture.get_frames_available() > 0
	for frame in capture.get_buffer(capture.get_frames_available()):
		ok = ok and frame.is_zero_approx()
	audio.volume(0.8, 0.65)
	audio.ambience("day")
	await create_timer(2.0).timeout
	ok = ok and audio._beds[0].playing and audio._beds[2].playing and audio._beds[3].stream_paused
	AudioServer.remove_bus_effect(0, slot)
	print("Audio check passed" if ok else "Audio check failed")
	quit(0 if ok else 1)
