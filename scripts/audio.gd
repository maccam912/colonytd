extends Node
## Lanternwake's offline mix. The simulation never depends on audio randomness.

# Nominal dB, pitch variation, minimum interval in milliseconds.
const CUES := {
	"tap": [-11.0, 0.055, 45],
	"build": [-8.0, 0.06, 85],
	"upgrade": [-11.0, 0.0, 100],
	"sell": [-11.0, 0.025, 80],
	"collect": [-15.0, 0.0, 140],
	"bell": [-12.0, 0.0, 750],
	"dusk": [-10.0, 0.0, 750],
	"win": [-8.0, 0.0, 1100],
	"lose": [-8.0, 0.0, 1100],
	"bow": [-21.0, 0.15, 150],
	"frost": [-17.0, 0.08, 230],
	"burst": [-13.0, 0.11, 200],
	"spark": [-20.0, 0.12, 170],
	"hit": [-19.0, 0.14, 120],
	"leak": [-10.0, 0.05, 350],
	"skill": [-10.0, 0.035, 350],
	"research": [-10.0, 0.0, 200],
}
const COMBAT := ["bow", "frost", "burst", "spark", "hit"]
const TRACKS := ["shore", "tide", "watch", "squall"]
# Waves and score are separate loops so recurring birds and waves drift across bars.
const MIX := {
	"title": [0.30, 0.0, 0.66, 0.0],
	"day": [0.35, 0.0, 0.44, 0.0],
	"night": [0.0, 0.28, 0.0, 0.49],
	"off": [0.0, 0.0, 0.0, 0.0],
}
const ROOT := "res://assets/audio/"

var _scene := "off"
var _sfx := 1.0
var _music := 1.0
var _rng := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer] = []
var _beds: Array[AudioStreamPlayer] = []
var _streams := {}
var _ready_at := {}
var _faders := [0.0, 0.0, 0.0, 0.0]
var _duck := 1.0
var _duck_time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in CUES:
		_streams[key] = load(ROOT + key + ".wav")
	for i in 10:
		var player := AudioStreamPlayer.new()
		_voices.append(player)
		add_child(player)
	for key in TRACKS:
		var player := AudioStreamPlayer.new()
		var stream: AudioStreamOggVorbis = load(ROOT + key + ".ogg")
		stream.loop = true
		player.stream = stream
		player.volume_db = -80.0
		_beds.append(player)
		add_child(player)


func volume(sfx: float, music: float) -> void:
	_sfx = clampf(sfx, 0.0, 1.0)
	_music = clampf(music, 0.0, 1.0)
	for player in _voices:
		if player.playing:
			player.volume_db = float(player.get_meta("gain")) + linear_to_db(_sfx)


func ambience(scene: String) -> void:
	if MIX.has(scene):
		_scene = scene


func play(key: String) -> void:
	if _sfx <= 0.0 or not _streams.has(key):
		return
	var now := Time.get_ticks_msec()
	if now < int(_ready_at.get(key, 0)):
		return
	var settings: Array = CUES[key]
	_ready_at[key] = now + settings[2]
	# Reserve voices for notifications even when many towers fire together.
	var start := 0
	var limit := 5
	if key in COMBAT:
		start = 5
		limit = 10
	elif key in ["win", "lose", "dusk", "bell"]:
		limit = 1
		_duck_time = 2.0
	else:
		start = 1
	var slot := start
	for i in range(start, limit):
		if not _voices[i].playing:
			slot = i
			break
		if _voices[i].get_playback_position() > _voices[slot].get_playback_position():
			slot = i
	var voice := _voices[slot]
	voice.stream = _streams[key]
	voice.set_meta("gain", settings[0])
	voice.volume_db = settings[0] + linear_to_db(_sfx)
	voice.pitch_scale = 1.0 + _rng.randf_range(-settings[1], settings[1])
	voice.play()


func _process(delta: float) -> void:
	_duck_time -= delta
	_duck = move_toward(_duck, 0.45 if _duck_time > 0.0 else 1.0, delta * (3.5 if _duck_time > 0.0 else 0.5))
	for i in _beds.size():
		var bed := _beds[i]
		var target: float = MIX[_scene][i]
		_faders[i] = move_toward(_faders[i], target, delta * 0.29)
		var gain: float = _faders[i] * _music * _duck
		if gain <= 0.0:
			if bed.playing:
				bed.stream_paused = true
			continue
		bed.volume_linear = gain
		# Resume each movement where it left off after a change of tide.
		if bed.stream_paused:
			bed.stream_paused = false
		elif not bed.playing:
			bed.play()


func _exit_tree() -> void:
	# Godot retires stopped Vorbis playbacks on the mixer thread. App shutdown
	# can skip the usual last frames. Allow two mix blocks, with a timeout if
	# the audio device has already shut down.
	for player in _voices + _beds:
		player.stop()
		player.stream = null
	var capture := AudioEffectCapture.new()
	var slot := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, capture, slot)
	var stop_at := Time.get_ticks_msec() + 200
	while capture.get_frames_available() < 1024 and Time.get_ticks_msec() < stop_at:
		OS.delay_msec(2)
	AudioServer.remove_bus_effect(0, slot)
