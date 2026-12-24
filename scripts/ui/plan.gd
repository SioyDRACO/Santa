class_name Plan
extends Control
## The kid's own crayon drawing of how to catch Santa. It shows the traps before you meet them.

const PAPER := preload("res://assets/textures/paper.png")
const SIZE := Vector2(800, 520)
const CRAYONS := [Color("d0353b"), Color("2f6fc0"), Color("2f8a4a"), Color("e08a1e"), Color("7a4fb0"), Color("3a2a2a")]
var _def := {}
var _rng := RandomNumberGenerator.new()

func setup(def: Dictionary) -> Plan:
	_def = def
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = SIZE * 0.5
	mouse_filter = MOUSE_FILTER_IGNORE
	return self

func _draw() -> void:
	_rng.seed = 11
	draw_rect(Rect2(Vector2(10, 14), SIZE), Color(0, 0, 0, 0.35))
	draw_texture_rect(PAPER, Rect2(Vector2.ZERO, SIZE), true)
	for x in [40.0, SIZE.x - 130.0]:  # tape
		draw_rect(Rect2(x, -14, 90, 30), Color(1.0, 0.93, 0.6, 0.75))
	_write("How to Catch Santa", Vector2(44, 10), 74.0)
	_write("by %s, age %d" % [_def.owner, _def.age], Vector2(48, 452), 44.0, 5)
	var kinds: Array = []
	for t: Dictionary in _def.traps:
		if not t.kind in kinds and t.kind != "bauble":  # she keeps the big one secret
			kinds.append(t.kind)
	kinds.append("santa")
	var across := 5 if kinds.size() > 6 else 3
	var step_x := (SIZE.x - 40.0) / across
	for i in kinds.size():
		var at := Vector2(20.0 + step_x * (i % across + 0.5), 180.0 + floorf(i / float(across)) * 168.0 + 8.0 * sin(i * 2.4))
		draw_set_transform(at, _rng.randf_range(-0.08, 0.08), Vector2.ONE * (0.9 if across == 5 else 1.12))
		call("_" + kinds[i])
	draw_set_transform(Vector2.ZERO)

func _write(text: String, at: Vector2, size_px: float, crayon := -1) -> void:
	var f := Kit.hand(700)
	var x := at.x
	for i in text.length():
		draw_set_transform(Vector2(x, at.y + _rng.randf_range(-2, 2)), _rng.randf_range(-0.07, 0.07))
		draw_string(f, Vector2(0, f.get_ascent(int(size_px))), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size_px), CRAYONS[(i + int(size_px)) % 5 if crayon < 0 else crayon])
		x += f.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(size_px)).x + size_px * 0.02
	draw_set_transform(Vector2.ZERO)

## Three shaky passes look like wax on paper.
func _line(pts: Array, c: Color, w := 6.0) -> void:
	for pass_i in 3:
		var p := PackedVector2Array()
		for i in pts.size():
			var a: Vector2 = pts[i]
			p.append(a + Vector2(_rng.randf_range(-1.8, 1.8), _rng.randf_range(-1.8, 1.8)))
			if i < pts.size() - 1:
				p.append(a.lerp(pts[i + 1], 0.5) + Vector2(_rng.randf_range(-1.6, 1.6), _rng.randf_range(-1.6, 1.6)))
		draw_polyline(p, Color(c, 0.62), w * _rng.randf_range(0.5, 0.9), true)

func _loop(at: Vector2, r: Vector2, c: Color, w := 6.0) -> void:
	var pts: Array = []
	for i in 15:
		pts.append(at + Vector2(cos(i * TAU / 13.0), sin(i * TAU / 13.0)) * r)
	_line(pts, c, w)

func _scribble(r: Rect2, c: Color) -> void:
	var pts: Array = []
	var n := int(r.size.x / 7.0)
	for i in n:
		pts.append(Vector2(r.position.x + i * 7.0 + (6.0 if i % 2 else 0.0), r.position.y if i % 2 else r.end.y))
	_line(pts, c, 4.0)

func _box(r: Rect2, c: Color) -> void:
	_line([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position], c)

func _glove() -> void:
	_scribble(Rect2(-78, -8, 48, 44), CRAYONS[3])
	_box(Rect2(-80, -10, 52, 48), CRAYONS[5])
	_line([Vector2(-28, 14), Vector2(-18, 2), Vector2(-8, 26), Vector2(2, 2), Vector2(12, 26), Vector2(20, 12)], CRAYONS[5], 5.0)
	_loop(Vector2(46, 12), Vector2(27, 22), CRAYONS[0], 9.0)
	_scribble(Rect2(28, 0, 38, 24), CRAYONS[0])
	_line([Vector2(76, -28), Vector2(66, -14)], CRAYONS[3])
	_line([Vector2(86, 6), Vector2(74, 10)], CRAYONS[3])

func _train() -> void:
	_box(Rect2(-60, -8, 78, 34), CRAYONS[2])
	_scribble(Rect2(-56, -4, 70, 26), CRAYONS[2])
	_box(Rect2(18, -30, 36, 56), CRAYONS[0])
	_line([Vector2(-44, -8), Vector2(-46, -26), Vector2(-30, -26), Vector2(-32, -8)], CRAYONS[5])
	for x in [-44, -10, 34]:
		_loop(Vector2(x, 34), Vector2(12, 12), CRAYONS[5], 5.0)
	for i in 3:
		_loop(Vector2(-34 + i * 20, -44 - i * 9), Vector2(9 + i * 3, 8 + i * 2), CRAYONS[1], 4.0)
	_line([Vector2(-84, 50), Vector2(84, 48)], CRAYONS[3])

func _bucket() -> void:
	_line([Vector2(-32, -34), Vector2(-22, 12), Vector2(18, 12), Vector2(30, -34), Vector2(-32, -34)], CRAYONS[1])
	_scribble(Rect2(-24, -28, 48, 34), CRAYONS[1])
	_line([Vector2(30, -34), Vector2(70, -48), Vector2(74, 44)], CRAYONS[5], 4.0)
	_line([Vector2(-66, 44), Vector2(74, 44)], CRAYONS[0], 5.0)
	for i in 3:
		_line([Vector2(-14 + i * 14, 18), Vector2(-16 + i * 15, 34)], CRAYONS[5], 4.0)

func _toaster() -> void:
	_box(Rect2(-44, 0, 88, 48), CRAYONS[5])
	_line([Vector2(-24, 14), Vector2(-10, 22)], CRAYONS[0])
	_line([Vector2(24, 14), Vector2(10, 22)], CRAYONS[0])
	_line([Vector2(-14, 38), Vector2(0, 32), Vector2(14, 38)], CRAYONS[0])
	for x in [-30, 26]:
		_box(Rect2(x - 12, -46, 28, 26), CRAYONS[3])
		_scribble(Rect2(x - 9, -43, 22, 20), CRAYONS[3])
		_line([Vector2(x, -14), Vector2(x, -4)], CRAYONS[1], 4.0)

func _syrup() -> void:
	_loop(Vector2(0, 28), Vector2(74, 18), CRAYONS[3], 9.0)
	_scribble(Rect2(-60, 18, 120, 20), CRAYONS[3])
	_box(Rect2(-22, -44, 40, 48), CRAYONS[0])
	_box(Rect2(-12, -58, 20, 14), CRAYONS[5])
	_line([Vector2(-6, 6), Vector2(-4, 18)], CRAYONS[3], 9.0)

func _santa() -> void:
	_loop(Vector2(0, 14), Vector2(34, 30), CRAYONS[0], 8.0)
	_scribble(Rect2(-24, -4, 48, 36), CRAYONS[0])
	_loop(Vector2(0, -30), Vector2(20, 18), CRAYONS[3])
	_line([Vector2(-22, -40), Vector2(2, -72), Vector2(22, -40)], CRAYONS[0], 9.0)
	for x in [-7, 7]:
		_loop(Vector2(x, -32), Vector2(2, 3), CRAYONS[5], 4.0)
	_line([Vector2(-9, -18), Vector2(0, -24), Vector2(9, -18)], CRAYONS[5], 4.0)
	_line([Vector2(-34, 6), Vector2(-60, -22)], CRAYONS[0])
	_line([Vector2(34, 6), Vector2(60, -22)], CRAYONS[0])
	for i in 3:  # tied up
		_line([Vector2(-38, 0 + i * 14), Vector2(38, 6 + i * 14)], CRAYONS[2], 5.0)

func _present() -> void:
	_box(Rect2(-42, -12, 84, 60), CRAYONS[2])
	_scribble(Rect2(-36, -8, 72, 52), CRAYONS[2])
	_line([Vector2(0, -12), Vector2(0, 48)], CRAYONS[3], 9.0)
	_line([Vector2(-14, -20), Vector2(-4, -34), Vector2(8, -22), Vector2(-6, -46), Vector2(6, -56)], CRAYONS[5], 5.0)
	_loop(Vector2(4, -74), Vector2(20, 17), CRAYONS[0], 9.0)

func _marbles() -> void:
	for q: Array in [[-46, 34, 0], [-18, 38, 1], [10, 34, 2], [38, 38, 3], [-30, 14, 4], [24, 14, 0]]:
		_loop(Vector2(q[0], q[1]), Vector2(12, 12), CRAYONS[q[2]], 6.0)
	_line([Vector2(-56, -52), Vector2(-20, -30), Vector2(20, -36), Vector2(54, -58)], CRAYONS[0], 7.0)
	_line([Vector2(-10, -14), Vector2(0, -4), Vector2(12, -16)], CRAYONS[5], 4.0)

func _cushion() -> void:
	_loop(Vector2(0, 24), Vector2(54, 18), Color("e85c86"), 9.0)
	_scribble(Rect2(-42, 14, 84, 20), Color("e85c86"))
	_line([Vector2(52, 24), Vector2(76, 20)], Color("e85c86"), 9.0)
	for i in 3:
		_line([Vector2(-26 + i * 26, -8), Vector2(-32 + i * 26, -24), Vector2(-20 + i * 26, -36), Vector2(-28 + i * 26, -54)], CRAYONS[2], 5.0)

func _vacuum() -> void:
	_loop(Vector2(0, 38), Vector2(58, 13), CRAYONS[5], 7.0)
	_scribble(Rect2(-46, 30, 92, 14), CRAYONS[1])
	_loop(Vector2(-4, 4), Vector2(24, 20), CRAYONS[5])
	_loop(Vector2(16, -26), Vector2(18, 15), CRAYONS[5])
	_line([Vector2(4, -36), Vector2(4, -54), Vector2(15, -42), Vector2(26, -54), Vector2(28, -36)], CRAYONS[5], 5.0)
	_line([Vector2(-28, 10), Vector2(-46, -4), Vector2(-42, -26)], CRAYONS[5])
	for x in [10, 22]:
		_loop(Vector2(x, -27), Vector2(2, 3), CRAYONS[2], 4.0)

# What the kids want. They draw about as well as they sleep.
func _guitar() -> void:
	_loop(Vector2(-6, 34), Vector2(40, 34), CRAYONS[3], 9.0)
	_loop(Vector2(-2, -6), Vector2(27, 22), CRAYONS[3], 9.0)
	_scribble(Rect2(-36, 14, 62, 40), CRAYONS[3])
	_loop(Vector2(-4, 22), Vector2(10, 9), CRAYONS[5], 6.0)
	_line([Vector2(4, -24), Vector2(16, -76)], CRAYONS[5], 10.0)
	_box(Rect2(8, -90, 20, 16), CRAYONS[5])
	for q: Array in [[-58, -40], [50, -30], [62, 20]]:  # it is very loud
		_loop(Vector2(q[0], q[1]), Vector2(6, 5), CRAYONS[4], 5.0)
		_line([Vector2(q[0] + 6, q[1]), Vector2(q[0] + 8, q[1] - 22)], CRAYONS[4], 5.0)

func _dino() -> void:
	_loop(Vector2(-6, 16), Vector2(42, 28), CRAYONS[2], 9.0)
	_scribble(Rect2(-38, -2, 64, 34), CRAYONS[2])
	_line([Vector2(26, 0), Vector2(36, -36), Vector2(30, -54)], CRAYONS[2], 11.0)
	_loop(Vector2(44, -58), Vector2(24, 15), CRAYONS[2], 9.0)
	_loop(Vector2(42, -64), Vector2(3, 3), CRAYONS[5], 5.0)
	_line([Vector2(34, -48), Vector2(40, -42), Vector2(46, -49), Vector2(52, -42), Vector2(58, -50), Vector2(64, -44)], CRAYONS[0], 4.0)
	_line([Vector2(-46, 18), Vector2(-72, 2), Vector2(-86, -22)], CRAYONS[2], 9.0)
	for x in [-30, -8, 12]:
		_line([Vector2(x, 42), Vector2(x - 2, 66), Vector2(x + 10, 66)], CRAYONS[2], 7.0)
	for i in 5:
		_line([Vector2(-44 + i * 16, -8 - i * 4), Vector2(-36 + i * 16, -28 - i * 5), Vector2(-28 + i * 16, -12 - i * 4)], CRAYONS[3], 5.0)

func _bike() -> void:
	for x in [-42, 42]:
		_loop(Vector2(x, 32), Vector2(28, 28), CRAYONS[5], 8.0)
		_line([Vector2(x - 20, 14), Vector2(x + 20, 50)], CRAYONS[5], 3.0)
		_line([Vector2(x + 20, 14), Vector2(x - 20, 50)], CRAYONS[5], 3.0)
	_line([Vector2(-42, 32), Vector2(-16, -14), Vector2(26, -14), Vector2(-2, 32), Vector2(-42, 32)], CRAYONS[1], 9.0)
	_line([Vector2(-2, 32), Vector2(-20, -28)], CRAYONS[1], 8.0)
	_line([Vector2(-34, -30), Vector2(-8, -30)], CRAYONS[0], 11.0)
	_line([Vector2(42, 32), Vector2(24, -36), Vector2(42, -46)], CRAYONS[1], 8.0)
	_loop(Vector2(50, -52), Vector2(8, 7), CRAYONS[3], 6.0)
