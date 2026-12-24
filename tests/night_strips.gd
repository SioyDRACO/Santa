extends "res://tests/night_shots.gd"
## The slapstick, a tenth of a second at a time: one row for each gag, following whoever it happens to.
const ROWS := ["save", "slip", "ride", "toasted", "bonked", "tangled"]
var _row: Array[Image] = []
var _who: Node3D

func _ready() -> void:
	get_window().size = Vector2i(1600, 900)
	var want := Array(OS.get_cmdline_user_args())
	n = load("res://scenes/sleepwalkers.tscn").instantiate()
	n.auto = func(_n): return _none()
	add_child(n)
	n.set_process(false)
	n.hud._dark.color.a = 0.0
	var sheet: Image = null
	var rows: Array = ROWS if want.is_empty() else want
	for r in rows.size():
		seed(7)
		Night.seen = {bump = true, dive = true, throw = true}
		n.begin(2)
		n._t = 0.0
		n.head_t = 99.0
		_row = []
		await _work()
		n.head_t = 99.0
		await call("_" + rows[r])
		for i in _row.size():
			if sheet == null:
				sheet = Image.create(12 * 165, rows.size() * 165, false, _row[0].get_format())
			sheet.blit_rect(_row[i], Rect2i(0, 0, 165, 165), Vector2i(i * 165, r * 165))
	sheet.save_png("res://shots/night_strips.png")
	get_tree().quit()

func _film(gap := 0.1, c := {}) -> void:
	for i in 12:
		await _run(gap, c)
		c = {}
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var p := n._cam.unproject_position(_who.position + Vector3(0, 0.9, 0))
		var at := Vector2i(clampi(int(p.x) - 170, 0, 1260), clampi(int(p.y) - 200, 0, 560))
		img = img.get_region(Rect2i(at, Vector2i(340, 340)))
		img.resize(165, 165, Image.INTERPOLATE_LANCZOS)
		_row.append(img)

func _save() -> void:
	await _send(0, "glove", Vector2(8.8, 3.7))
	n.santa.put(Vector2(6.9, 3.6))
	_who = n.santa
	await _until(func(): return _snare("glove").heat > 0.72)
	await _film(0.1, {dive = true, move = Vector2(1, 0.05)})
func _slip() -> void:
	n.santa.put(Vector2(3.9, 4.2))
	_who = n.santa
	await _run(0.15, {move = Vector2(1, 0)})
	await _film(0.12, {move = Vector2(1, 0)})
func _ride() -> void:
	n.santa.put(Vector2(8.6, 0.95))
	_who = n.santa
	await _until(func(): return n.santa.doing == "ride", {move = Vector2(0.02, -0.06)})
	await _film(0.2)
func _toasted() -> void:
	n.santa.put(Vector2(3.0, -0.55))
	n.santa.turn = 1.6
	_who = n.santa
	await _until(func(): return _snare("toast").state == "fire")
	await _film(0.1)
func _bonked() -> void:
	n.santa.put(Vector2(2.0, 3.4))
	await _send(0, "glove", Vector2(8.8, 3.7))
	_who = n.kids[0]
	await _until(func(): return n.kids[0].doing == "bonked" or _snare("glove").heat > 0.95)
	await _film(0.14)
func _tangled() -> void:
	n.kids[0].seat = Vector3.ZERO
	n.kids[0].high = 0.0
	n.kids[0].p = Vector2(9.0, 2.0)
	n.note.why = "burst"
	n.wake()
	n.santa.put(Vector2(8.6, 4.4))
	_who = n.kids[0]
	await _until(func(): return n.kids[0].doing == "chase")
	n.kids[0].p = Vector2(9.2, 3.9)
	_snare("glove").early()
	await _film(0.12)
