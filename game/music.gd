extends Node
## Stream a single soundscape with a short crossfade and a bounded cue pool.
var pool := []
var fields := {}
var clips := {}
var recent := {}
var music: AudioStreamPlayer
var idx := 0


func _ready():
	for id in ["pasture", "rain", "owls", "air"]:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://sounds/" + id + ".ogg")
		player.stream.loop = true
		player.volume_db = -75
		add_child(player)
		if id == "air":
			music = player
		else:
			fields[id] = player
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		pool.append(p)


func ambience(id: String, dt: float, volume: float, tune: float):
	for key in fields:
		var p: AudioStreamPlayer = fields[key]
		var gain := volume * 0.5 if key == id else 0.0
		if gain > 0 and not p.playing:
			p.play()
		p.volume_linear = move_toward(p.volume_linear, gain, dt * 0.28)
		if gain == 0 and p.volume_linear < 0.001:
			p.stop()
	if tune > 0 and not music.playing:
		music.play()
	music.volume_linear = move_toward(music.volume_linear, tune * 0.47, dt * 0.37)
	if tune == 0 and music.volume_linear < 0.001:
		music.stop()


func play(id: String, volume: float):
	var now := Time.get_ticks_msec()
	if (
		volume <= 0
		or pool.is_empty()
		or now - recent.get(id, -5000) < (1150 if id in ["bell", "harvest", "grab", "snare"] else 85)
	):
		return
	recent[id] = now
	if not clips.has(id):
		clips[id] = load("res://sounds/" + id + ".ogg")
	var p: AudioStreamPlayer = pool[idx]
	idx = (idx + 1) % pool.size()
	p.stream = clips[id]
	p.pitch_scale = randf_range(.955, 1.04) if id not in ["dawn", "alarm"] else 1.0
	p.volume_linear = volume * (0.35 if id in ["harvest", "bell"] else 0.8)
	p.play()


func _exit_tree():
	# Allow the mix thread to retire its Vorbis streams before shutdown.
	var playing := false
	for voice in pool + fields.values() + [music]:
		if not voice:
			continue
		playing = playing or voice.stream != null
		voice.stop()
		voice.stream = null
	if playing:
		var drain := AudioEffectCapture.new()
		var slot := AudioServer.get_bus_effect_count(0)
		AudioServer.add_bus_effect(0, drain)
		var until := Time.get_ticks_msec() + 200
		while drain.get_frames_available() < 1024 and Time.get_ticks_msec() < until:
			OS.delay_msec(2)
		AudioServer.remove_bus_effect(0, slot)
