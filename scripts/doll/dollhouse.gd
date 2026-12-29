class_name Dollhouse
extends Node3D
## One house: walls, furniture, light, the tree, and where there is room to walk.
## Places on the floor are Vector2(x, z). x goes right, z comes towards the viewer.

const W := 12.0
const BACK := -3.0
const FRONT := 5.0
const CELL := 0.25
const NX := 48
const NZ := 32
const LOW := 1.1  # anything lower can be dived over

const DOORS := {"teal": "c98a2c", "ochre": "2f6f74", "plum": "76906a", "navy": "d9b45c", "sage": "7a4a66"}
var home := {}
var flip := false
var blocks: Array[Dictionary] = []
var bump := Vector2.ZERO  # which way the last push went
var hit_soft := false
var beds: Array[Vector2] = []  # where a sleepwalker will lie down again
var hearth := Vector2(2.75, -1.45)
var sack_at := Vector2(4.45, -1.75)
var window_at := Vector2(6.1, -2.3)
var tree_at := Vector2(10.45, -1.35)
var spots: Array[Vector2] = []  # where the presents go
var toys: Array[Dictionary] = []  # blocks and wool, to be kicked about
var tree := {}
var sack := {}
var window := {}
var lit := 0.0  # how much of the tree is shining
var dark := 0.0  # the power is out
var dawn := 0.0  # Christmas morning
var fuel := 1.0  # how high the fire burns; it goes flat when somebody stands on it
var _grid := AStarGrid2D.new()
var _flames: Array = []
var _spin: Node3D
var _fire: OmniLight3D
var _lamp: OmniLight3D
var _glow: OmniLight3D
var _sun: DirectionalLight3D
var _moon: SpotLight3D
var _bulbs: Array = []
var _shade: Array[ShaderMaterial] = []
var _t := 0.0

func build(h: Dictionary) -> void:
	home = h
	flip = h.flip
	Toy.paper = h.paper
	hearth = place(hearth)
	sack_at = place(sack_at)
	window_at = place(window_at)
	tree_at = place(Homes.TREE[h.plan])
	_shell()
	for f: Dictionary in Homes.PLANS[h.plan]:
		_put(f)
	_tree()
	_light()
	for i in 5:
		var id: String = ["cube", "cube", "yarn", "cube", "cube"][i]
		var n := Toy.model(id, {} if id == "cube" else {"cloth__ballyarn": Color("d98e5a")})
		add_child(n)
		toys.append({"node": n, "at": place([Vector2(4.2, 4.2), Vector2(4.75, 3.95), Vector2(6.3, 1.95), Vector2(8.7, 2.6), Vector2(3.6, 4.4)][i]), "up": 0.0, "v": Vector3.ZERO, "r": 0.12 if id == "cube" else 0.17, "turn": Vector3(0, i * 1.3, 0), "still": false})

func place(p: Vector2) -> Vector2:
	return Homes.flipped(p, flip)

func _put(f: Dictionary) -> Node3D:
	var tints := {}
	for k: String in Homes.COVERS[home.paper]:
		tints["cloth__" + k] = Color(Homes.COVERS[home.paper][k])
	var n := Toy.model(f.id, tints)
	var at := place(f.at)
	n.position = Vector3(at.x, f.get("y", 0.0), at.y)
	n.rotation_degrees.y = f.get("turn", 0.0) * (-1.0 if flip else 1.0)
	n.scale = Vector3.ONE * f.get("size", 1.0)
	add_child(n)
	if f.has("r"):
		blocks.append({"c": at, "r": f.r, "tall": f.tall, "soft": f.get("soft", false), "node": n})
	elif f.has("box"):
		blocks.append({"c": at, "h": f.box, "tall": f.tall, "soft": f.get("soft", false), "node": n})
	if f.get("bed", false):
		beds.append(at)
	if f.id == "pyramid":
		_spin = n.find_child("Spin", true, false)
	elif f.id == "lamp":
		_shade = Toy.own(n, "shade")
		_lamp = _light_at(Vector3(at.x, 1.62, at.y), "ffc27a", 2.3, 6.0)
	return n

func _shell() -> void:
	var tints := {}
	var n := Toy.model("house")
	add_child(n)
	if flip:
		n.scale.x = -1
		n.position.x = W
	var c := place(Vector2(2.75, -2.62))
	for id: String in ["fireplace", "mantel"]:
		var q := Toy.model(id)
		q.position = Vector3(c.x, 0, c.y)
		add_child(q)
	var wr := Toy.model("wreath")
	wr.position = Vector3(c.x, 2.55, -2.28)
	add_child(wr)
	var f := Toy.model("flame")
	f.position = Vector3(c.x, 0.2, c.y)
	add_child(f)
	_flames = [f.find_child("Flame1", true, false), f.find_child("Flame2", true, false), f.find_child("Flame3", true, false)]
	blocks.append({"c": Vector2(c.x, -2.6), "h": Vector2(1.16, 0.4), "tall": 4.0, "soft": false})
	for k: String in Homes.COVERS[home.paper]:
		tints["cloth__" + k] = Color(Homes.COVERS[home.paper][k])
	var wx := window_at.x
	var win := Toy.model("window")
	win.position = Vector3(wx, 0.96, BACK)
	add_child(win)
	window = Toy.parts(win)
	var rail := Toy.model("rail")
	rail.position = Vector3(wx, 3.14, -2.62)
	add_child(rail)
	for s: float in [-1.0, 1.0]:
		var q := Toy.model("curtain", tints)
		q.position = Vector3(wx + s * 1.18, 0.52, -2.62)
		q.scale.x = -s
		add_child(q)
	for a: Array in [["art_plan", 0.03, 2.15, 1.9, 90.0], ["art_hill", 0.03, 1.95, -0.6, 90.0], ["art_grandfather", 11.97, 2.1, -0.9, -90.0], ["art_hill", 11.97, 1.9, 4.0, -90.0]]:
		if home.plan == "b" and a[0] == "art_plan":
			a[3] = 3.4
		var q := Toy.model(a[0])
		var at := place(Vector2(a[1], a[3]))
		q.position = Vector3(at.x, a[2], at.y)
		q.rotation_degrees.y = a[4] * (-1.0 if flip else 1.0)
		add_child(q)
	var d := place(Vector2(12.06, 2.15))
	var door := Toy.model("door", {"paint__door": Color(DOORS[home.paper])})
	door.position = Vector3(d.x, 0, d.y)
	door.rotation_degrees.y = -90.0 if not flip else 90.0
	add_child(door)
	var dw := Toy.model("wreath")
	dw.position = Vector3(0, 2.02, 0.03)
	dw.scale = Vector3.ONE * 0.62
	door.add_child(dw)
	var s := Toy.model("sack")
	s.position = Vector3(sack_at.x, 0, sack_at.y)
	s.rotation.y = 0.4
	add_child(s)
	sack = Toy.parts(s)
	sack["node"] = s
	blocks.append({"c": sack_at, "r": 0.42, "tall": 0.9, "soft": true, "node": s})
	blocks.append({"c": sack_at + Vector2(0, -0.72), "h": Vector2(0.40, 0.55), "tall": 4.0, "soft": true})  # nobody gets in behind it

func _tree() -> void:
	var n := Toy.model("fir")
	n.position = Vector3(tree_at.x, 0, tree_at.y)
	add_child(n)
	tree = Toy.parts(n)
	tree["node"] = n
	blocks.append({"c": tree_at, "r": 0.66, "tall": 2.8, "soft": true, "node": n})
	for g in 5:
		_bulbs.append(Toy.own(tree["Lights%d" % (g + 1)]))
	_bulbs.append(Toy.own(tree.Star))
	var side := -1.0 if flip else 1.0
	var turns := [-22.0, 28.0, -68.0, 72.0, 180.0] if home.plan == "c" else [-20.0, 25.0, -62.0, 66.0, -100.0]
	for i in int(home.gifts):
		var a := deg_to_rad(turns[i])
		var reach := 1.12 if home.plan == "c" else 1.22
		spots.append(tree_at + Vector2(sin(a) * side, cos(a)) * reach)

func _light_at(at: Vector3, c: String, power: float, reach: float, shade := true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(c)
	l.light_energy = power
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.shadow_enabled = shade
	l.shadow_blur = 3.5
	l.shadow_bias = 0.04
	l.light_cull_mask = 1
	l.shadow_caster_mask = 1
	add_child(l)
	return l

func _light() -> void:
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-52, -28 if not flip else 28, 0)
	_sun.light_color = Color("ffdcb4")
	_sun.light_angular_distance = 3.0
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 32
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.light_cull_mask = 1
	_sun.shadow_caster_mask = 1
	add_child(_sun)
	var c := place(Vector2(2.75, -1.95))
	_fire = _light_at(Vector3(c.x, 0.75, c.y), "ff8a3a", 2.6, 7.5)
	_glow = _light_at(Vector3(tree_at.x, 1.5, tree_at.y + 1.25), "ffce86", 0.0, 5.5, false)
	_moon = SpotLight3D.new()
	add_child(_moon)
	_moon.position = Vector3(window_at.x + (3.1 if not flip else -3.1), 7.2, -9.5)
	_moon.look_at_from_position(_moon.position, Vector3(window_at.x, 0.6, -0.6))
	_moon.spot_range = 20
	_moon.spot_angle = 16
	_moon.light_color = Color("a9c4ff")
	_moon.light_energy = 14.0
	_moon.spot_attenuation = 0.6
	_moon.shadow_enabled = true
	_moon.light_cull_mask = 1
	_moon.shadow_caster_mask = 1

# ---------------------------------------------------------------- where people can go
## Works out where sleepwalkers can go, once everything is standing in its place.
func chart(r := 0.36) -> void:
	_grid.region = Rect2i(0, 0, NX, NZ)
	_grid.cell_size = Vector2.ONE * CELL
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for i in NX:
		for j in NZ:
			_grid.set_point_solid(Vector2i(i, j), not clear_at(_mid(Vector2i(i, j)), r))

func _mid(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5) * CELL, BACK + (c.y + 0.5) * CELL)

func _cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(p.x / CELL), 0, NX - 1), clampi(floori((p.y - BACK) / CELL), 0, NZ - 1))

func _open(p: Vector2) -> Vector2i:
	var c := _cell(p)
	var best := c
	var near := INF
	for i in range(c.x - 6, c.x + 7):
		for j in range(c.y - 6, c.y + 7):
			var q := Vector2i(i, j)
			if _grid.is_in_boundsv(q) and not _grid.is_point_solid(q) and _mid(q).distance_to(p) < near:
				near = _mid(q).distance_to(p)
				best = q
	return best

func open_near(p: Vector2) -> Vector2:
	return _mid(_open(p))

func _out(b: Dictionary, p: Vector2) -> float:
	if b.has("r"):
		return p.distance_to(b.c) - b.r
	var d := (p - (b.c as Vector2)).abs() - (b.h as Vector2)
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0)

func clear_at(p: Vector2, r: float) -> bool:
	if p.x < r or p.x > W - r or p.y < BACK + r or p.y > FRONT - r:
		return false
	return blocks.all(func(b): return _out(b, p) > r)

## Keeps somebody out of the furniture. flying lets them pass over the low things.
func push(p: Vector2, r: float, flying := false) -> Vector2:
	var from := p
	hit_soft = false
	for turn in 2:
		for b in blocks:
			if flying and b.tall < LOW:
				continue
			var gap := r - _out(b, p)
			if gap <= 0.0:
				continue
			hit_soft = b.soft
			if b.has("node") and turn == 0:
				_shake(b)
			if b.has("r"):
				var d := p - (b.c as Vector2)
				p += (d.normalized() if d.length() > 0.001 else Vector2.DOWN) * gap
				continue
			var c: Vector2 = b.c
			var h: Vector2 = b.h
			var q := Vector2(clampf(p.x, c.x - h.x, c.x + h.x), clampf(p.y, c.y - h.y, c.y + h.y))
			if q != p:
				p = q + (p - q).normalized() * r
			elif h.x - absf(p.x - c.x) < h.y - absf(p.y - c.y):
				p.x = c.x + (1.0 if p.x > c.x else -1.0) * (h.x + r)
			else:
				p.y = c.y + (1.0 if p.y > c.y else -1.0) * (h.y + r)
		p = Vector2(clampf(p.x, 0.12 + r, W - 0.12 - r), clampf(p.y, BACK + 0.12 + r, FRONT - 0.05 - r))
	bump = (p - from).normalized() if p.distance_to(from) > 0.0005 else Vector2.ZERO
	return p

func _shake(b: Dictionary) -> void:
	b["jolt"] = maxf(b.get("jolt", 0.0), 0.5)

func jolt_all(power: float) -> void:
	for b in blocks:
		b["jolt"] = power
	for t in toys:
		t.v += Vector3(randf_range(-1, 1), randf_range(2.0, 3.6), randf_range(-1, 1)) * power
		t.still = false

func avoid(ok: Callable) -> void:
	for i in NX:
		for j in NZ:
			var c := Vector2i(i, j)
			if not _grid.is_point_solid(c) and ok.call(_mid(c)):
				_grid.set_point_weight_scale(c, 7.0)

func route(a: Vector2, b: Vector2) -> PackedVector2Array:
	var raw := PackedVector2Array()
	for c in _grid.get_id_path(_open(a), _open(b)):
		raw.append(_mid(c))
	if clear_at(b, 0.3):
		raw.append(b)
	var out := PackedVector2Array()
	var from := a
	var i := 0
	while i < raw.size():  # straight lines where there is nothing in the way
		var far := i
		for j in range(i + 1, raw.size()):
			if not _sees(from, raw[j], b):
				break
			far = j
		out.append(raw[far])
		from = raw[far]
		i = far + 1
	return out

func _sees(a: Vector2, b: Vector2, goal: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.12)
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxi(1, n))
		var c := _cell(p)
		if _grid.is_point_solid(c) or (_grid.get_point_weight_scale(c) > 1.0 and p.distance_to(goal) > 1.1 and p.distance_to(a) > 0.5):
			return false
	return true

## Somebody walked into the toys.
func kick(at: Vector2, r: float, v: Vector2) -> bool:
	var any := false
	for t in toys:
		var d: Vector2 = t.at - at
		if d.length() < r + t.r and v.length() > 0.6 and t.up < 0.6:
			var out := (d.normalized() + v.normalized() * 0.8).normalized() * (v.length() * 1.15 + 0.6)
			t.v = Vector3(out.x, 1.6 + v.length() * 0.22, out.y)
			t.still = false
			any = true
	return any

func step(dt: float) -> void:
	for t in toys:
		if t.still:
			continue
		t.v.y -= 14.0 * dt
		t.at += Vector2(t.v.x, t.v.z) * dt
		t.up += t.v.y * dt
		var q := push(t.at, t.r)
		if bump != Vector2.ZERO:
			var n := bump
			var flat := Vector2(t.v.x, t.v.z)
			flat = flat.bounce(n) * 0.55
			t.v.x = flat.x
			t.v.z = flat.y
			t.at = q
		if t.up <= 0.0:
			t.up = 0.0
			t.v.y = -t.v.y * 0.42 if t.v.y < -1.0 else 0.0
			t.v.x *= exp(-dt * (2.2 if t.r > 0.15 else 4.5))
			t.v.z *= exp(-dt * (2.2 if t.r > 0.15 else 4.5))
			if Vector2(t.v.x, t.v.z).length() < 0.06 and t.v.y == 0.0:
				t.still = true

# ---------------------------------------------------------------- what it looks like
func looks(dt: float) -> void:
	_t += dt
	for i in _flames.size():
		var f: Node3D = _flames[i]
		var k := 1.0 + 0.13 * sin(_t * (8.0 + i * 2.7) + i) + 0.07 * sin(_t * 19.0 + i * 4.0)
		f.scale = Vector3((1.0 + 0.06 * sin(_t * 6.0 + i * 2.0)) * lerpf(1.0, fuel, 0.4), k * fuel, 1.0)
		f.rotation.z = 0.09 * sin(_t * (4.0 + i) + i * 1.7)
	var day := 1.0 - dark
	_fire.light_energy = (2.6 + 0.3 * sin(_t * 11.0) + 0.18 * sin(_t * 23.0)) * (0.72 + 0.28 * day) * lerpf(1.0, fuel, 0.55)
	_sun.light_energy = 0.62 * day + 0.035 + 0.75 * dawn
	_sun.light_color = Color("ffdcb4").lerp(Color("7f9be0"), dark).lerp(Color("ffcf96"), dawn)
	_moon.light_energy = 14.0 + 10.0 * dark + 26.0 * dawn
	_moon.light_color = Color("a9c4ff").lerp(Color("ffce8c"), dawn)
	if _lamp:
		_lamp.light_energy = 2.3 * day
		for m in _shade:
			m.set_shader_parameter("glowing", 1.5 * day)
	if _spin:
		_spin.rotation.y += dt * 1.1
	var steps := lit * 5.0
	for g in 5:
		var on := clampf(steps - g, 0.0, 1.0)
		for m: ShaderMaterial in _bulbs[g]:
			m.set_shader_parameter("glowing", on * (4.6 + 1.3 * sin(_t * 3.0 + g * 1.9)))
			m.set_shader_parameter("tint", Color("6b5a40").lerp(Color("ffd48a"), on))
	for m: ShaderMaterial in _bulbs[5]:
		m.set_shader_parameter("glowing", clampf(steps - 4.4, 0.0, 0.6) * (2.0 + 0.5 * sin(_t * 4.0)))
	_glow.light_energy = lerpf(_glow.light_energy, 0.25 + 2.3 * lit, 1.0 - exp(-dt * 3.0))
	for b in blocks:
		if b.get("jolt", 0.0) > 0.001 and b.has("node"):
			b.jolt = maxf(0.0, b.jolt - dt * 1.7)
			var n: Node3D = b.node
			n.rotation.z = sin(_t * 34.0) * 0.05 * b.jolt
			n.rotation.x = cos(_t * 29.0) * 0.035 * b.jolt
	for t in toys:
		var n: Node3D = t.node
		var v := Vector3(t.v.x, 0, t.v.z)
		if not t.still:
			if t.r > 0.15 or t.up > 0.02:
				n.rotate_x(v.z / t.r * dt * 0.8)
				n.rotate_z(-v.x / t.r * dt * 0.8)
			else:
				n.rotation = n.rotation.lerp(Vector3(snappedf(n.rotation.x, PI / 2), n.rotation.y, snappedf(n.rotation.z, PI / 2)), 1.0 - exp(-dt * 14.0))
		n.position = Vector3(t.at.x, t.up + t.r, t.at.y)

## Which present is still in the sack, as far as anybody can see.
func empty_sack(left: int) -> void:
	for i in 3:
		(sack["Peek%d" % (i + 1)] as Node3D).visible = left > 2 - i or (left > 0 and i == 0)
	var k := clampf(0.62 + left * 0.13, 0.62, 1.0)
	(sack.Sack as Node3D).scale = Vector3(1.0 + (1.0 - k) * 0.25, k, 1.0 + (1.0 - k) * 0.25)
	for i in 3:
		(sack["Peek%d" % (i + 1)] as Node3D).position.y = 0.74 * k
