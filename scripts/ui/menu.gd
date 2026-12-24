class_name Menu
extends Control
## A quiet column of choices over a softened picture: options, pause and both endings.
## Rows: {text, act} to choose, {text, bar, set} for a volume, {text, flip, set} for a switch. note is optional.

signal back
const ROW := 58.0
var heading := ""
var note := ""  # a sentence under the heading
var lines: Array = []  # small facts under that: [name, value]
var reach := 0.62  # how far across the picture stays dark
var rows: Array = []
var at := 0
var left := 128.0
var top := 0.0  # 0 centres it
var _k := 0.0
var _mark := 0.0
var _drag := -1
var _age := 0.0
var _gone := false
var _veil: ColorRect

func setup(head: String, choices: Array, facts := []) -> Menu:
	heading = head
	rows = choices
	lines = facts
	process_mode = PROCESS_MODE_ALWAYS
	Kit.full(self)
	_veil = ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/ui/veil.gdshader")
	_veil.material = m
	_veil.show_behind_parent = true
	add_child(Kit.full(_veil))
	return self

## Swaps in another set of rows without closing.
func turn_to(head: String, choices: Array, start := 0) -> void:
	heading = head
	rows = choices
	at = start
	_mark = start
	_age = 0.12

static func options(done: Callable) -> Array:
	return [
		{text = "Music", bar = func(): return Sfx.music_volume, set = func(v): Settings.set_sound(v, Sfx.effects_volume)},
		{text = "Effects", bar = func(): return Sfx.effects_volume, set = func(v):
			Settings.set_sound(Sfx.music_volume, v)
			Sfx.play("cookie", -4)},
		{text = "Full screen", flip = func(): return Settings.fullscreen, set = func(v): Settings.set_fullscreen(v)},
		{text = "Camera shake", flip = func(): return Settings.shake, set = func(v): Settings.shake = v},
		{text = "Back", act = done, gap = true},
	]

func close() -> void:
	_gone = true
	Settings.save()

func _process(dt: float) -> void:
	_age += dt
	_k = move_toward(_k, 0.0 if _gone else 1.0, dt * 4.0)
	_mark = lerpf(_mark, at, 1.0 - exp(-18.0 * dt))
	(_veil.material as ShaderMaterial).set_shader_parameter("k", _k * _k * (3.0 - 2.0 * _k))
	(_veil.material as ShaderMaterial).set_shader_parameter("reach", reach)
	if _gone and _k <= 0.0:
		queue_free()
	queue_redraw()

## How much room the note and the facts take up.
func _extra() -> float:
	return (note.count("\n") + 1) * 32.0 * float(note != "") + lines.size() * 34.0 + (26.0 if note != "" or not lines.is_empty() else 0.0)

func _start() -> Vector2:
	return Vector2(left, top if top > 0.0 else (size.y - 104.0 - _extra() - rows.size() * ROW) * 0.5)

func _row_y(i: int) -> float:
	var y := _start().y + 128.0 + _extra() + i * ROW
	for q in i + 1:
		if rows[q].has("gap"):
			y += 22.0
	return y

func _draw() -> void:
	var o := _start()
	var a := smoothstep(0.0, 0.35, _age) * _k
	var slide := (1.0 - smoothstep(0.0, 0.4, _age)) * -18.0
	Kit.write(self, Kit.serif(600, 120, 100, 1), o + Vector2(slide, 62), heading, 68, Color(Kit.CREAM, a))
	draw_line(o + Vector2(slide + 3, 88), o + Vector2(slide + 420, 88), Color(Kit.GOLD, 0.5 * a), 1.5, true)
	var told := note.split("\n") if note != "" else PackedStringArray()
	for i in told.size():
		Kit.write(self, Kit.serif(420, 20), o + Vector2(3, 126 + i * 32), told[i], 25, Color(Kit.CREAM, 0.9 * a))
	for i in lines.size():
		var y := o.y + 130.0 + told.size() * 32.0 + (10.0 if told.size() else 0.0) + i * 34.0
		Kit.write(self, Kit.serif(400, 18), Vector2(o.x + 3, y), lines[i][0], 23, Color(Kit.CREAM, 0.62 * a))
		Kit.write(self, Kit.serif(520, 18), Vector2(o.x + 420, y), lines[i][1], 23, Color(Kit.CREAM, 0.95 * a), 1)
	for i in rows.size():
		var r: Dictionary = rows[i]
		var on := clampf(1.0 - absf(_mark - i), 0.0, 1.0)
		var b := smoothstep(0.05 + i * 0.045, 0.32 + i * 0.045, _age) * _k
		var y := _row_y(i) + 12.0
		var x := o.x + 3.0 + on * 26.0 + (1.0 - b) * -14.0
		Kit.spark(self, Vector2(o.x + 8.0, y - 11.0), 11.0 * on, Color(Kit.GOLD, on * b))
		Kit.write(self, Kit.serif(500, 36), Vector2(x, y), r.text, 35, Color(Kit.CREAM.lerp(Color("fff7e6"), on), (0.6 + 0.4 * on) * b))
		if r.has("bar"):
			var v: float = r.bar.call()
			var p := Vector2(o.x + 290.0, y - 11.0)
			draw_line(p, p + Vector2(200, 0), Color(Kit.CREAM, 0.28 * b), 3.0, true)
			draw_line(p, p + Vector2(200.0 * v, 0), Color(Kit.GOLD, (0.65 + 0.35 * on) * b), 3.0, true)
			draw_circle(p + Vector2(200.0 * v, 0), 7.0 + 2.0 * on, Color(Kit.CREAM, b), true, -1, true)
		elif r.has("flip"):
			Kit.write(self, Kit.serif(500, 24), Vector2(o.x + 290.0, y - 1), "On" if r.flip.call() else "Off", 28, Color(Kit.CREAM, (0.6 + 0.4 * on) * b))

## Where a row is, for clicking on it.
func spot(i: int) -> Vector2:
	return Vector2(left + 40.0, _row_y(i))

func _hit(p: Vector2) -> int:
	for i in rows.size():
		if p.y > _row_y(i) - 28.0 and p.y < _row_y(i) + 28.0 and p.x > left - 30.0 and p.x < left + 540.0:
			return i
	return -1

func _pick(i: int) -> void:
	if i != at:
		at = i
		Sfx.play("tick", -20, 0.0, 1.5)

func _nudge(d: int) -> void:
	var r: Dictionary = rows[at]
	if r.has("bar"):
		r.set.call(clampf(snappedf(r.bar.call() + d * 0.1, 0.1), 0.0, 1.0))
	elif r.has("flip"):
		r.set.call(not r.flip.call())
		Sfx.play("click", -8)

func _go() -> void:
	var r: Dictionary = rows[at]
	if r.has("act"):
		Sfx.play("click", -4)
		r.act.call()
	elif r.has("flip"):
		_nudge(1)

func _slide(p: Vector2) -> void:
	rows[_drag].set.call(clampf(snappedf((p.x - left - 290.0) / 200.0, 0.05), 0.0, 1.0))

func _input(e: InputEvent) -> void:
	if _gone or _k < 0.5:
		if e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton:
			get_viewport().set_input_as_handled()
		return
	var step := 0
	var side := 0
	if e is InputEventMouseMotion:
		if _drag >= 0:
			_slide(e.position)
		else:
			var i := _hit(e.position)
			if i >= 0:
				_pick(i)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var i := _hit(e.position)
			if i >= 0:
				_pick(i)
				if rows[i].has("bar"):
					_drag = i
					_slide(e.position)
				else:
					_go()
		else:
			_drag = -1
	elif e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_W, KEY_UP: step = -1
			KEY_S, KEY_DOWN: step = 1
			KEY_A, KEY_LEFT: side = -1
			KEY_D, KEY_RIGHT: side = 1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				if not e.echo:
					_go()
			KEY_ESCAPE:
				if not e.echo:
					back.emit()
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: step = -1
			JOY_BUTTON_DPAD_DOWN: step = 1
			JOY_BUTTON_DPAD_LEFT: side = -1
			JOY_BUTTON_DPAD_RIGHT: side = 1
			JOY_BUTTON_A: _go()
			JOY_BUTTON_B, JOY_BUTTON_START: back.emit()
	if step:
		_pick(posmod(at + step, rows.size()))
	if side:
		_nudge(side)
	if not e is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
