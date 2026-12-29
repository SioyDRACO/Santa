class_name Board
extends Node3D
## The pause sign: a painted board on two chains, let down in front of the camera.

const AWAY := 6.6
var game: Evening
var cam: Camera3D
var open_ := false
var pick := 0
var rows: Array[Dictionary] = []
var _k := 0.0
var _v := 0.0
var _lean := 0.0
var _lean_v := 0.0
var _arrow: Node3D
var _t := 0.0

func setup(g: Evening, c: Camera3D) -> void:
	game = g
	cam = c
	cam.add_child(self)
	var b := Toy.model("menuboard")
	b.scale = Vector3(1.12, 1.12, 1.0)
	Toy.side(b, 8)
	add_child(b)
	_arrow = Toy.model("arrow")
	Toy.side(_arrow, 8)
	_arrow.scale = Vector3.ONE * 0.24
	_arrow.rotation.z = PI / 2
	add_child(_arrow)
	var l := OmniLight3D.new()
	l.light_cull_mask = 8
	l.light_color = Color("ffdcae")
	l.light_energy = 2.6
	l.omni_range = 9.0
	l.position = Vector3(-1.2, 1.6, 3.4)
	add_child(l)
	_text("Bad Day to be Santa", 1.02, 118, Color("f0c46c"), Kit.serif(660, 100, 100, 1))
	var y := 0.60
	for id: String in ["go", "again", "house", "music", "sounds", "full", "leave"]:
		rows.append({"id": id, "label": _text("", y, 82, Color("f6e8cc"), Kit.serif(560, 40, 100)), "y": y})
		y -= 0.283
	position = Vector3(0, 5, -AWAY)
	hide()

func _text(s: String, y: float, px: int, c: Color, f: Font) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font = f
	l.font_size = px
	l.pixel_size = 0.0024
	l.modulate = c
	l.outline_size = 0
	l.position = Vector3(0, y, 0.09)
	l.layers = 8
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(l)
	return l

func words(id: String) -> String:
	match id:
		"go": return "Keep going" if game.shots.scene != "title" else "Go in"
		"again": return "Start this house again"
		"house": return "House   ‹  %d  ›" % (game.number + 1)
		"music": return "Music   ‹  %d  ›" % roundi(Sfx.music_volume * 10.0)
		"sounds": return "Sounds   ‹  %d  ›" % roundi(Sfx.effects_volume * 10.0)
		"full": return "Full screen   %s" % ("on" if Settings.fullscreen else "off")
	return "Leave"

func toggle() -> void:
	open_ = not open_
	pick = 0
	_lean_v = 1.4
	Sfx.play("creak" if open_ else "whoosh", -8)
	Sfx.muffle(open_)
	if not open_:
		Settings.save()

func nudge(d: int) -> void:
	pick = posmod(pick + d, rows.size())
	Sfx.play("tok2", -14, 0.04)

## Left and right change a number. The rest is a plain press.
func turn(d: int) -> void:
	match rows[pick].id:
		"house": game.jump(posmod(game.number + d, Homes.LIST.size()))
		"music": Settings.set_sound(clampf(snappedf(Sfx.music_volume + d * 0.1, 0.1), 0.0, 1.0), Sfx.effects_volume)
		"sounds": Settings.set_sound(Sfx.music_volume, clampf(snappedf(Sfx.effects_volume + d * 0.1, 0.1), 0.0, 1.0))
		"full": Settings.set_fullscreen(not Settings.fullscreen)
		_: return
	Sfx.play("tok1", -8)

func press() -> void:
	Sfx.play("tok3", -6)
	match rows[pick].id:
		"go": toggle()
		"again":
			toggle()
			game.jump(game.number)
		"full": turn(1)
		"leave":
			Settings.save()
			get_tree().quit()
		_: turn(1)

func _row_at(p: Vector2) -> int:
	for i in rows.size():
		var c := cam.unproject_position((rows[i].label as Node3D).global_position)
		if absf(c.y - p.y) < 21.0 * get_viewport().get_visible_rect().size.y / 900.0 and absf(c.x - p.x) < 330.0:
			return i
	return -1

func input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var i := _row_at(e.position)
		if i >= 0 and i != pick:
			pick = i
			Sfx.play("tok2", -16, 0.04)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := _row_at(e.position)
		if i >= 0:
			pick = i
			if rows[i].id in ["house", "music", "sounds"]:
				turn(1 if e.position.x > cam.unproject_position((rows[i].label as Node3D).global_position).x else -1)
			else:
				press()
	elif e.is_action_pressed("ui_down"):
		nudge(1)
	elif e.is_action_pressed("ui_up"):
		nudge(-1)
	elif e.is_action_pressed("ui_left"):
		turn(-1)
	elif e.is_action_pressed("ui_right"):
		turn(1)
	elif e.is_action_pressed("ui_accept") or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_E, KEY_SPACE]):
		press()

func looks(dt: float) -> void:
	_t += dt
	_v += ((1.0 if open_ else 0.0) - _k) * dt * 95.0
	_v *= exp(-dt * 12.0)
	_k += _v * dt
	visible = _k > 0.01 or open_
	if not visible:
		return
	_lean_v += -_lean * dt * 40.0
	_lean_v *= exp(-dt * 1.9)
	_lean += _lean_v * dt
	position = Vector3(0, lerpf(4.6, -0.12, _k), -AWAY)
	rotation.z = _lean * 0.11 + 0.006 * sin(_t * 1.3)
	rotation.x = 0.012 * sin(_t * 0.9)
	for i in rows.size():
		var l: Label3D = rows[i].label
		l.text = words(rows[i].id)
		var on := 1.0 if i == pick else 0.0
		l.modulate = l.modulate.lerp(Color("f6e8cc").lerp(Color("ffc95c"), on), 1.0 - exp(-dt * 16.0))
		l.scale = l.scale.lerp(Vector3.ONE * (1.0 + 0.09 * on), 1.0 - exp(-dt * 16.0))
	var r: Label3D = rows[pick].label
	var wide := r.font.get_string_size(r.text, HORIZONTAL_ALIGNMENT_LEFT, -1, r.font_size).x * r.pixel_size
	_arrow.position = _arrow.position.lerp(Vector3(-wide * 0.55 - 0.10 + 0.02 * sin(_t * 5.0), r.position.y, 0.12), 1.0 - exp(-dt * 18.0))
