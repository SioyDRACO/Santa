extends Node
## From the fireside to the street and back, with a slow fade in between.

const WAIT := "One moment. Santa is looking for his other boot."  # tests/icon.tscn paints this for the start-up picture
const LINES := ["Take two.", "Again. From the penguin.", "He is very stubborn.", "Same street. Same penguin.", "Santa has been doing this for 1,750 years."]
var level: Level
var home: Fireside
var _fade: Fade
var _busy := false
var _waking := true  # still showing the start-up line
var _said := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Hud.real = get_tree().current_scene == self
	Settings.load_all()
	var top := CanvasLayer.new()
	top.layer = 50
	add_child(top)
	_fade = Fade.new()
	_fade.dark = 1.0
	_fade.words = 1.0
	_fade.text = WAIT
	top.add_child(Kit.full(_fade))
	_open_home()
	for i in 3:
		await get_tree().process_frame
	await _words(0.0, 0.45)
	_waking = false
	if not _busy:
		_to(0.0, 1.4)

func _open_home() -> void:
	home = Fireside.new()
	home.play.connect(func(): change("play"))
	add_child(home)

## where: play (the whole evening), quick (from the penguin), home.
func change(where: String) -> void:
	if _busy:
		return
	_busy = true
	while _waking:  # somebody is keen
		await get_tree().process_frame
	var line := ""
	if where == "play":
		line = "Christmas Eve, 11:42 pm"
	elif where == "quick":
		line = LINES[_said % LINES.size()]
		_said += 1
	if home:
		await get_tree().create_timer(0.62).timeout  # the camera is on its way into the fire
	else:
		Sfx.music("")
	await _to(1.0, 0.5 if home else 0.3)
	_fade.text = line
	var from := Time.get_ticks_msec()
	if line != "":
		await _words(1.0, 0.35)
	if home:
		remove_child(home)
		home.queue_free()
		home = null
	if level:
		remove_child(level)
		level.queue_free()
		level = null
	get_tree().paused = false
	if where == "home":
		_open_home()
	else:
		level = Level.new()
		level.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(level)
		level.build(where == "quick")
		level.hud.again.connect(func(quick: bool): change("quick" if quick else "play"), CONNECT_DEFERRED)
		level.hud.home.connect(change.bind("home"), CONNECT_DEFERRED)
	for i in 3:
		await get_tree().process_frame
	var left := (1.7 if where == "play" else 0.9) - (Time.get_ticks_msec() - from) / 1000.0
	if line != "" and left > 0.0:
		await get_tree().create_timer(left).timeout
	if line != "":
		await _words(0.0, 0.3)
	_busy = false
	_to(0.0, 0.9)

func _to(k: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "dark", k, time).set_trans(Tween.TRANS_SINE)
	await tw.finished

func _words(k: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "words", k, time)
	await tw.finished

class Fade extends Control:
	var dark := 0.0
	var words := 0.0
	var text := ""
	func _process(_dt: float) -> void:
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.028, 0.018, 0.016, dark))
		if words > 0.0:
			Kit.write(self, Kit.serif(460, 36, 100), Vector2(size.x * 0.5, size.y * 0.5), text, 36, Color(Kit.CREAM, words), 0, 0.0)
			Kit.spark(self, Vector2(size.x * 0.5, size.y * 0.5 + 38.0), 9.0, Color(Kit.GOLD, words))
