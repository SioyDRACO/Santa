extends Node
## Sound effects, carols that cross-fade, wind, the fireplace and a quiet room.

const TRACKS := ["menu", "street", "house", "escape"]
var music_volume := 0.7
var effects_volume := 1.0
var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _next := 0
var _music := {}
var _beds := {}
var _want := ""
var _want_bed := {"wind": 0.0, "fire": 0.0, "room": 0.0}
var _speed := 1.0
var _silent := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_silent = DisplayServer.get_name() == "headless"
	for bus in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var far := AudioEffectLowPassFilter.new()
	far.cutoff_hz = 620.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), far)
	muffle(false)
	apply_volumes()
	for i in 20:
		_players.append(_player("Effects"))
	for t in TRACKS:
		_music[t] = _looped("music_" + t, "Music")
	for b in _want_bed:
		_beds[b] = _looped(b, "Effects")

func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func _looped(id: String, bus: String) -> AudioStreamPlayer:
	var p := _player(bus)
	var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % id)
	s.loop = true
	p.stream = s
	p.volume_db = -60
	return p

func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(0.0001, music_volume * 0.75)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Effects"), linear_to_db(maxf(0.0001, effects_volume)))

## Music from the next room, while a menu is open.
func muffle(on: bool) -> void:
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 0, on)

func _process(delta: float) -> void:
	if _silent:
		return
	for t in TRACKS:
		var p: AudioStreamPlayer = _music[t]
		p.volume_db = move_toward(p.volume_db, 0.0 if t == _want else -60.0, delta * (90.0 if t == _want else 70.0))
		if p.volume_db <= -59.0 and t != _want:
			p.stop()
		p.pitch_scale = _speed
	for b in _want_bed:
		var p: AudioStreamPlayer = _beds[b]
		if not p.playing:
			p.play()
		p.volume_db = move_toward(p.volume_db, linear_to_db(maxf(0.001, _want_bed[b])), delta * 40.0)

func music(track: String, speed := 1.0) -> void:
	_speed = speed
	if track == _want:
		return
	_want = track
	if track != "" and not _silent:
		_music[track].play()

func bed(wind: float, fire: float, room: float) -> void:
	_want_bed = {"wind": wind, "fire": fire, "room": room}

func play(id: String, volume := 0.0, vary := 0.05, pitch := 1.0) -> void:
	if _silent:
		return
	if not _streams.has(id):
		_streams[id] = load("res://assets/audio/%s.ogg" % id)
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[id]
	p.volume_db = volume
	p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	p.play()
