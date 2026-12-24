class_name Parlour
extends Node3D
## The living room from above: walls, furniture, light, and where there is room to walk.
## Places on the floor are Vector2(x, z). x goes right, z comes towards the viewer.

const W := 12.0
const BACK := -3.0
const FRONT := 5.0
const TALL := 4.6
const HEARTH := Vector2(5.7, -1.25)  # where Santa lands and leaves
const WINDOW := Vector2(2.5, -2.05)  # where he can let it out
const TREE := Vector2(9.55, -0.95)
const LOOP := 1.62  # how far the rails are from the tree
const CELL := 0.25
const NX := 48
const NZ := 32
const LOW := 1.1  # furniture lower than this can be dived over

var blocks: Array[Dictionary] = []  # {c, h} is a box, {c, r} is round; tall, and soft for things that bounce
var bump := Vector2.ZERO  # which way the last push went
var cat: Node3D
var _fire: OmniLight3D
var _grid := AStarGrid2D.new()
var _t := 0.0

func build() -> void:
	_shell()
	_furniture()
	_light()

## Works out where sleepwalkers can go, once everything is standing in its place.
func chart() -> void:
	_grid.region = Rect2i(0, 0, NX, NZ)
	_grid.cell_size = Vector2.ONE * CELL
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for i in NX:
		for j in NZ:
			_grid.set_point_solid(Vector2i(i, j), not clear_at(_mid(Vector2i(i, j)), Walker.R + 0.06))

# ---------------------------------------------------------------- where people can go
func _mid(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5) * CELL, BACK + (c.y + 0.5) * CELL)

func _cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(p.x / CELL), 0, NX - 1), clampi(floori((p.y - BACK) / CELL), 0, NZ - 1))

## The closest square somebody could stand on.
func _open(p: Vector2) -> Vector2i:
	var c := _cell(p)
	var best := c
	var near := INF
	for i in range(c.x - 5, c.x + 6):
		for j in range(c.y - 5, c.y + 6):
			var q := Vector2i(i, j)
			if _grid.is_in_boundsv(q) and not _grid.is_point_solid(q) and _mid(q).distance_to(p) < near:
				near = _mid(q).distance_to(p)
				best = q
	return best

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
	for turn in 2:
		for b in blocks:
			if flying and b.tall < LOW:
				continue
			var gap := r - _out(b, p)
			if gap <= 0.0:
				continue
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
		p = Vector2(clampf(p.x, 0.1 + r, W - 0.1 - r), clampf(p.y, BACK + 0.1 + r, FRONT - 0.05 - r))
	bump = (p - from).normalized() if p.distance_to(from) > 0.0005 else Vector2.ZERO
	return p

## The low thing under somebody flying past, or nothing.
func under(p: Vector2) -> Dictionary:
	for b in blocks:
		if b.tall < LOW and _out(b, p) < 0.12:
			return b
	return {}

## Makes a stretch of floor somewhere sleepwalkers only step when it is where they are going.
func avoid(ok: Callable) -> void:
	for i in NX:
		for j in NZ:
			var c := Vector2i(i, j)
			if not _grid.is_point_solid(c) and ok.call(_mid(c)):
				_grid.set_point_weight_scale(c, 7.0)

func route(a: Vector2, b: Vector2) -> PackedVector2Array:
	var cells := _grid.get_id_path(_open(a), _open(b))
	var raw := PackedVector2Array()
	for c in cells:
		raw.append(_mid(c))
	if clear_at(b, Walker.R):
		raw.append(b)
	var out := PackedVector2Array()
	var from := a
	var i := 0
	while i < raw.size():  # straight lines where there is nothing in the way
		var far := i
		for j in range(i + 1, raw.size()):
			if not _clear(from, raw[j], b):
				break
			far = j
		out.append(raw[far])
		from = raw[far]
		i = far + 1
	return out

func _clear(a: Vector2, b: Vector2, goal: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.12)
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxi(1, n))
		var c := _cell(p)
		if _grid.is_point_solid(c) or (_grid.get_point_weight_scale(c) > 1.0 and p.distance_to(goal) > 1.1 and p.distance_to(a) > 0.5):
			return false
	return true

# ---------------------------------------------------------------- how it looks
func _shell() -> void:
	var st: Array = House.STYLES.living
	var paper := Mats.textured(st[0], House.WALL, 0.95)
	var wood := Mats.textured("wood", st[4], 0.55, false, 1.3)
	var rail := Mats.textured("wood", Color("f6dcae"), 0.55)
	var cut := Mats.textured("wood", Color("b06f3f"), 0.6)
	House.slab(self, Vector3(0, -0.1, BACK), Vector3(W, 0, FRONT), Mats.textured(st[1], st[2], 0.5))
	House.slab(self, Vector3(-0.25, -0.1, FRONT), Vector3(W + 0.25, 0.09, FRONT + 0.2), cut)
	# Back wall, then the two sides. The right one has a doorway.
	House.slab(self, Vector3(-0.25, 0, BACK - 0.25), Vector3(W + 0.25, TALL, BACK - 0.03), cut)
	House.slab(self, Vector3(0, 0, BACK - 0.03), Vector3(W, TALL, BACK), paper)
	House.slab(self, Vector3(-0.25, -0.1, BACK), Vector3(-0.03, TALL, FRONT + 0.2), cut)
	House.slab(self, Vector3(-0.03, 0, BACK), Vector3(0, TALL, FRONT), paper)
	for q: Array in [[BACK, 0.95, 0.0], [2.75, FRONT, 0.0], [0.95, 2.75, 3.0]]:
		House.slab(self, Vector3(W + 0.03, q[2], q[0]), Vector3(W + 0.25, TALL, q[1]), cut)
		House.slab(self, Vector3(W, q[2], q[0]), Vector3(W + 0.03, TALL, q[1]), paper)
	for z in [0.86, 2.75]:
		House.slab(self, Vector3(W - 0.05, 0, z), Vector3(W + 0.3, 3.1, z + 0.1), rail)
	House.slab(self, Vector3(W - 0.05, 3.0, 0.86), Vector3(W + 0.3, 3.12, 2.85), rail)
	# Panelling and rails
	var long := [[Vector3(0, 0, BACK), Vector3(W, 0, BACK + 0.05)], [Vector3(0, 0, BACK), Vector3(0.05, 0, FRONT)], [Vector3(W - 0.05, 0, BACK), Vector3(W, 0, 0.86)], [Vector3(W - 0.05, 0, 2.85), Vector3(W, 0, FRONT)]]
	for q: Array in long:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var out := Vector3(0.04, 0, 0.04)
		House.slab(self, a, b + Vector3(0, 0.75, 0), wood)
		House.slab(self, a - out * Vector3(1, 0, 0) * float(a.x > 1.0) + Vector3(0, 0.75, 0), b + Vector3(0, 0.84, 0) + out * Vector3(float(a.x < 1.0 and b.x < 1.0), 0, float(b.x - a.x > 1.0)), rail)
		House.slab(self, a - out * Vector3(1, 0, 0) * float(a.x > 1.0), b + Vector3(0, 0.16, 0) + out * Vector3(float(a.x < 1.0 and b.x < 1.0), 0, float(b.x - a.x > 1.0)), rail)
	for i in int(W / 0.62):
		House.slab(self, Vector3(0.3 + i * 0.62, 0.16, BACK + 0.04), Vector3(0.36 + i * 0.62, 0.75, BACK + 0.08), rail)
	House.slab(self, Vector3(0, TALL - 0.3, BACK), Vector3(W, TALL - 0.14, BACK + 0.12), rail)
	# A bit of hallway, so the door leads somewhere
	House.slab(self, Vector3(W + 0.25, -0.1, 0.4), Vector3(W + 3.2, 0, 3.4), Mats.textured("tiles", Color("fff3e0"), 0.3))
	House.slab(self, Vector3(W + 0.25, 0, 0.2), Vector3(W + 3.2, TALL, 0.4), Mats.textured("paper_hall", House.WALL, 0.95))
	# Snow and firs outside
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(70, 46)
	ground.mesh = pm
	ground.position = Vector3(6, -0.5, 2)
	ground.material_override = Mats.textured("snow", Street.SNOW, 0.92, true)
	ground.layers = House.OUTDOORS
	add_child(ground)
	for q: Array in [[-2.4, -3.4, 1.5], [-4.0, -0.6, 1.25], [-2.9, 2.6, 0.95], [16.8, -1.6, 1.4], [15.6, 5.4, 1.0], [-5.6, 4.6, 1.3], [18.4, 3.0, 1.5]]:
		House.put(self, "pine", Vector3(q[0], -0.55, q[1]), q[0] * 47.0, q[2])

func solid(c: Vector2, h: Vector2, tall: float, soft := false) -> void:
	blocks.append({c = c, h = h, tall = tall, soft = soft})

func _round(c: Vector2, r: float, tall: float, soft := false) -> void:
	blocks.append({c = c, r = r, tall = tall, soft = soft})

## Seats round the fire, a lamp to read by, toys under the tree.
func _furniture() -> void:
	House.put(self, "fireplace", Vector3(5.7, 0, -2.4))
	Flame.hearth(self, Vector3(5.7, 0.24, -2.42), 1.0, 0.86)
	solid(Vector2(5.7, -2.6), Vector2(1.45, 0.62), 3.1)
	House.put(self, "rug", Vector3(5.7, 0, 0.35), 0, 1.55)
	House.put(self, "sofa", Vector3(5.7, 0, 2.75), 180, 1.15)
	solid(Vector2(5.7, 2.76), Vector2(1.45, 0.58), 1.0, true)
	House.put(self, "armchair", Vector3(2.55, 0, 1.65), 76, 1.1)  # far enough forward to see the floor behind it
	_round(Vector2(2.55, 1.65), 0.6, 1.0, true)
	var low := House.put(self, "table", Vector3(5.7, 0, 0.7))
	low.scale = Vector3(0.9, 0.48, 0.9)
	House.put(self, "milk_cookies", Vector3(5.72, 0.52, 0.7), 20, 1.1)
	_round(Vector2(5.7, 0.7), 0.55, 0.55)
	House.put(self, "lamp", Vector3(0.95, 0, -2.2), 0, 1.15)
	_round(Vector2(0.95, -2.2), 0.24, 2.0)
	House.put(self, "bookshelf", Vector3(0.36, 0, 2.5), 90, 1.05)
	solid(Vector2(0.3, 2.5), Vector2(0.3, 0.82), 2.4)
	House.put(self, "puppy", Vector3(3.72, 0, -2.2), 22, 0.9)
	_round(Vector2(3.72, -2.25), 0.46, 0.7)
	House.put(self, "logs", Vector3(7.5, 0, -2.6), 8, 0.95)
	_round(Vector2(7.5, -2.65), 0.3, 0.6)
	House.put(self, "poinsettia", Vector3(0.55, 0, 4.55), 0, 1.15)
	_round(Vector2(0.5, 4.6), 0.28, 0.6)
	House.put(self, "tree", Vector3(TREE.x, 0, TREE.y), 0, 1.02)
	_round(TREE, 0.98, 3.0)
	for q: Array in [["gift_b", 0.15, 24, 0.85], ["gift_a", 0.8, -14, 0.8], ["gift_c", 2.75, 30, 0.85], ["gift_a", 3.4, 8, 0.75]]:
		var a: float = q[1]
		House.put(self, q[0], Vector3(TREE.x + cos(a) * 1.02, 0, TREE.y + sin(a) * 1.02), q[2], q[3])
	House.put(self, "window", Vector3(WINDOW.x, 2.35, BACK + 0.12), 0, 1.15)
	House.put(self, "cuckoo", Vector3(8.0, 2.75, BACK + 0.15), 0, 1.1)
	House.put(self, "picture", Vector3(W - 0.08, 2.5, 3.9), -90, 1.25)
	cat = House.put(self, "cat", Vector3(6.62, 1.42, 3.12), 0, 0.82)
	for i in 6:
		House.put(self, "garland", Vector3(1.0 + i * 2.0, TALL - 0.5, BACK + 0.14), 0, 1.0)

func _lamp(at: Vector3, c: String, power: float, reach: float, shade := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(c)
	l.light_energy = power
	l.omni_range = reach
	l.shadow_enabled = shade
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.light_cull_mask = House.INDOOR_MASK
	add_child(l)
	return l

func _light() -> void:
	_fire = _lamp(Vector3(5.7, 0.75, -1.55), "ff8c3a", 4.4, 7.5, true)
	_lamp(Vector3(0.95, 2.05, -1.6), "ffb05a", 1.9, 5.0)
	_lamp(Vector3(TREE.x, 2.3, 0.35), "ffc27a", 1.7, 5.2)
	_lamp(Vector3(6.0, 4.4, 2.6), "ffcf96", 2.9, 9.0, true)
	_lamp(Vector3(2.5, 3.9, 3.9), "ffc890", 1.5, 5.4)
	_lamp(Vector3(10.2, 3.9, 3.6), "ffc890", 1.6, 5.4)
	_lamp(Vector3(WINDOW.x, 2.2, -2.0), "7f9cff", 0.8, 2.6)
	_lamp(Vector3(W + 1.6, 2.6, 1.9), "ffcf8c", 1.6, 4.0)

func looks(dt: float, santa: Vector3) -> void:
	_t += dt
	_fire.light_energy = 4.4 * Flame.flicker(_t)
	# The cat is the only one awake, and she is judging him.
	var head := cat.find_child("Head", true, false) as Node3D
	var to := santa + Vector3(0, 0.9, 0) - (cat.position + head.position)
	head.rotation.y = lerp_angle(head.rotation.y, clampf(atan2(to.x, to.z), -1.35, 1.35), dt * 5.0)
	(cat.find_child("Tail", true, false) as Node3D).rotation = Vector3(sin(_t * 1.7) * 0.15, 0, sin(_t * 1.3) * 0.35)
