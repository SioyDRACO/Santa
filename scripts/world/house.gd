class_name House
extends Node3D
## Builds a dollhouse from data: rooms, stairs, roof, and a front wall that sinks into the snow.

const D := Houses.FLOOR
const LIGHT := 1.4
const GLOW := 1.7  # lamps, trees and night lights, against the light of the room itself
const WALL := Color(0.76, 0.72, 0.75)  # a little dim, so whatever stands in front stands out
const OUTDOORS := 2
const INDOOR_MASK := 0xFFFFF & ~OUTDOORS
## Small or flat things whose shadows nobody would miss.
const NO_SHADOW := ["garland", "picture", "window", "shelf", "rug", "ext_window", "eave_snow", "roof_snow", "track", "syrup", "tripwire", "door", "mound", "snowflake", "paperstar", "cocoa", "marbles", "coatrack", "cuckoo"]
const STYLES := {
	# wallpaper, floor, floor colour, light, panelling
	"living": ["paper_living", "planks", Color("b47a45"), Color("ffb469"), Color("9a5f35")], "kitchen": ["paper_kitchen", "tiles", Color("fff3e0"), Color("ffcf8c"), Color("f0d6a2")],
	"bed": ["paper_bed", "planks", Color("a86e42"), Color("ffae6b"), Color("a86c42")], "play": ["paper_play", "planks", Color("cf9857"), Color("ffcd8f"), Color("e9c78e")],
}
var def := {}
var width := 0.0
var front: Node3D
var inside: Node3D
var openness := 0.0
var kids: Array[Kid] = []
var cat: Node3D
var puppy: Node3D
var clocks: Array[Node3D] = []
var _dust: CPUParticles3D
var _hung: Array[Node3D] = []
var fire: OmniLight3D
var room_lights: Array[OmniLight3D] = []
var _t := 0.0
var _windows: Array[Node3D] = []
var _lamps: Array = []  # [light, full strength, floor], so the floor he is not on can dim

static func slab(parent: Node3D, a: Vector3, b: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = b - a
	mi.mesh = box
	mi.material_override = m
	mi.position = (a + b) * 0.5
	parent.add_child(mi)
	return mi

static func put(parent: Node3D, id: String, at: Vector3, turn := 0.0, size := 1.0) -> Node3D:
	var n := Mats.model(id)
	n.position = at
	n.rotation_degrees.y = turn
	n.scale = Vector3.ONE * size
	if id in NO_SHADOW:
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

## Big houses get a flatter roof, or it would tower over the street.
static func slope(w: float) -> float:
	return minf(0.42, 5.6 / (w * 0.5 + 0.8))

static func roof_y(x: float, w: float) -> float:
	return 2.0 * D + (minf(x, w - x) + 0.8) * slope(w)

func build(d: Dictionary) -> void:
	def = d
	width = d.width
	inside = Node3D.new()
	add_child(inside)
	_rooms()
	for p: Array in d.props:
		var n := put(inside, p[0], Vector3(p[1], p[2], p[3]), p[4], p[5])
		if p[0] == "fireplace":
			_fire(n)
		elif p[0] == "puppy":
			puppy = n
		elif p[0] == "cuckoo":
			clocks.append(n)
		elif p[0] in ["paperstar", "snowflake"]:
			_hung.append(n)
		elif p[0] == "window":  # a little moonlight on the sill
			var l := OmniLight3D.new()
			l.position = Vector3(p[1], p[2] - 0.1, -2.1)
			l.light_color = Color("7f9cff")
			l.light_energy = 0.55
			l.omni_range = 2.3
			l.light_specular = 0.0
			l.light_cull_mask = INDOOR_MASK
			inside.add_child(l)
	_cosy()
	_stairs()
	front = Node3D.new()
	add_child(front)
	facade(front, width, d.siding, d.trim)
	for i in int(width / 3.8):
		var x := 3.0 + i * 3.8
		if absf(x - width * 0.5) > 1.7:
			put(front, "bush", Vector3(x, 0, 1.62), i * 70.0, 0.72 + 0.12 * (i % 2))
	roof(self, width, d.roof, d.siding, d.trim)
	if width > 24.0:  # smaller gables over the middle and right wings
		for q: Array in [[0.5, 9.0, Color("f0dcb4")], [0.84, 8.0, Color("c9685a")]]:
			var g := Node3D.new()
			g.position = Vector3(width * q[0] - q[1] * 0.5, 0.62, 0.42)
			add_child(g)
			roof(g, q[1], d.roof, q[2], d.trim)
	put(self, "chimney", Vector3(1.6, roof_y(1.6, width) - 0.45, -0.1))
	for k: Dictionary in d.kids:
		var kid := Kid.new().setup(k.who)
		kid.position = Vector3(k.x, k.y, k.z)
		kid.lie = k.lie
		kid.face = k.face
		inside.add_child(kid)
		kids.append(kid)
	cat = put(inside, "cat", Vector3(d.cat[0], d.cat[1], d.cat[2]), 0.0, 0.88)
	set_open(0.0)

func _rooms() -> void:
	var cut := Mats.textured("wood", Color("b06f3f"), 0.6)
	var rail := Mats.textured("wood", Color("f6dcae"), 0.55)
	for r: Dictionary in def.rooms:
		var st: Array = STYLES[r.style]
		var y := float(r.level) * D
		slab(inside, Vector3(r.x0, y, -3.2), Vector3(r.x1, y + D, -3.0), Mats.textured(st[0], WALL, 0.95))
		slab(inside, Vector3(r.x0, y, -3.0), Vector3(r.x1, y + 0.75, -2.95), Mats.textured("wood", st[4], 0.55, false, 1.3))
		slab(inside, Vector3(r.x0, y + 0.75, -3.0), Vector3(r.x1, y + 0.84, -2.9), rail)
		for i in int((r.x1 - r.x0) / 0.62):  # panelling
			slab(inside, Vector3(r.x0 + 0.3 + i * 0.62, y + 0.16, -2.96), Vector3(r.x0 + 0.36 + i * 0.62, y + 0.75, -2.92), rail)
		slab(inside, Vector3(r.x0, y, -3.0), Vector3(r.x1, y + 0.16, -2.9), rail)
		slab(inside, Vector3(r.x0, y + D - 0.42, -3.0), Vector3(r.x1, y + D - 0.25, -2.86), rail)
		var fx1: float = r.x1
		if r.level == 1:
			fx1 = minf(fx1, def.stairs.top)
		slab(inside, Vector3(r.x0, y - 0.1, -3.0), Vector3(fx1, y, 1.0), Mats.textured(st[1], st[2], 0.5 if st[1] == "planks" else 0.3))
		if r.level == 1:
			slab(inside, Vector3(r.x0, y - 0.25, -3.0), Vector3(fx1, y - 0.1, 0.98), cut)
			slab(inside, Vector3(r.x0, y - 0.25, 0.98), Vector3(fx1, y, 1.02), cut)
		# An arch between rooms.
		if r.x0 > 0.1:
			slab(inside, Vector3(r.x0 - 0.12, y, -3.0), Vector3(r.x0 + 0.12, y + D - 0.25, -1.25), Mats.textured(st[0], Color("f3e2c8"), 0.95))
			slab(inside, Vector3(r.x0 - 0.17, y, -1.3), Vector3(r.x0 + 0.17, y + 3.4, -1.05), rail)
			slab(inside, Vector3(r.x0 - 0.17, y + 3.3, -1.3), Vector3(r.x0 + 0.17, y + 3.48, 0.95), rail)
			slab(inside, Vector3(r.x0 - 0.1, y + 3.48, -1.3), Vector3(r.x0 + 0.1, y + D - 0.25, 0.9), cut)
		for half in 2:
			var l := OmniLight3D.new()
			l.position = Vector3(lerpf(r.x0, r.x1, 0.25 + 0.5 * half), y + 3.1, 1.0)
			l.light_color = st[3]
			l.light_energy = LIGHT
			l.light_cull_mask = INDOOR_MASK
			l.omni_range = 8.0
			l.omni_attenuation = 1.2
			l.shadow_enabled = r.level == 0
			l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
			inside.add_child(l)
			room_lights.append(l)
			_lamps.append([l, LIGHT, r.level])
	for x in [-0.25, width]:
		slab(inside, Vector3(x, 0, -3.2), Vector3(x + 0.25, 2 * D, 1.05), cut)
	for r: Dictionary in def.rooms:  # paper the end walls too
		var paper := Mats.textured(STYLES[r.style][0], WALL, 0.95)
		var y := float(r.level) * D
		if r.x0 < 0.1:
			slab(inside, Vector3(0, y, -3.0), Vector3(0.03, y + D - 0.25, 1.0), paper)
		if r.x1 > width - 0.1:
			slab(inside, Vector3(width - 0.03, y, -3.0), Vector3(width, y + D - 0.25, 1.0), paper)
	slab(inside, Vector3(-0.25, 2 * D - 0.2, -3.2), Vector3(width + 0.25, 2 * D, 1.05), cut)
	# The chimney runs up through the bedroom.
	slab(inside, Vector3(0.75, D, -3.0), Vector3(2.45, 2 * D - 0.2, -2.45), Mats.textured("brick", Color("b0584a"), 0.85))

## Garlands along the cut edges, small pools of warm light, and dust drifting through them.
func _cosy() -> void:
	var n := roundi(width / 2.0)
	var w := width / n
	for i in n:
		if (i + 1) * w <= def.stairs.top + 0.4:
			put(inside, "garland", Vector3((i + 0.5) * w, D - 0.34, 1.05), 0, w * 0.5)  # below the striped edges
		put(inside, "garland", Vector3((i + 0.5) * w, 2.0 * D - 0.1, 1.08), 0, w * 0.5)
	for g: Array in def.glows:
		var l := OmniLight3D.new()
		l.position = Vector3(g[0], g[1], g[2])
		l.light_color = Color("ffa552")
		l.omni_range = g[3]
		l.light_energy = g[4] * GLOW
		l.light_specular = 0.2
		l.light_cull_mask = INDOOR_MASK
		inside.add_child(l)
		_lamps.append([l, g[4] * GLOW, 1 if g[1] > D else 0] if g[0] < def.stairs.turn else [l, g[4] * GLOW, -1])
	if DisplayServer.get_name() == "headless":
		return
	_dust = CPUParticles3D.new()
	_dust.mesh = Fx.dot_mesh()
	_dust.amount = 170
	_dust.lifetime = 9.0
	_dust.preprocess = 9.0
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(width * 0.5, D, 1.4)
	_dust.position = Vector3(width * 0.5, D, -1.0)
	_dust.gravity = Vector3(0, 0.02, 0)
	_dust.direction = Vector3(1, 0.2, 0)
	_dust.spread = 180.0
	_dust.initial_velocity_min = 0.03
	_dust.initial_velocity_max = 0.14
	_dust.scale_amount_min = 0.015
	_dust.scale_amount_max = 0.045
	_dust.color = Color(1.0, 0.85, 0.55, 0.55)
	inside.add_child(_dust)

## Two flights round a landing: up the front one, turn at the wall, back up the far one.
func _stairs() -> void:
	var q: Dictionary = def.stairs
	var w := Mats.textured("wood", Color("b8793f"), 0.55)
	var dark := Mats.textured("wood", Color("8a5230"), 0.5)
	var c := Mats.textured("knit", Color("b8393b"), 0.95)
	var panel := Mats.textured("wood", Color("dcbb86"), 0.55)
	var n := 9
	var run: float = (q.turn - q.foot) / n
	var up: float = q.mid / n
	for i in n:  # front flight, solid underneath
		var x: float = q.foot + i * run
		var y := (i + 1) * up
		slab(inside, Vector3(x, 0.0, -1.0), Vector3(x + run, y - 0.05, 0.82), panel)
		slab(inside, Vector3(x - 0.05, y - 0.07, -1.05), Vector3(x + run, y - 0.02, 0.9), dark)
		slab(inside, Vector3(x - 0.07, y - 0.08, -0.62), Vector3(x + run, y, 0.5), c)
	slab(inside, Vector3(q.turn, 0.0, -3.0), Vector3(width, q.mid - 0.08, 0.82), panel)
	slab(inside, Vector3(q.turn - 0.05, q.mid - 0.08, -3.0), Vector3(width, q.mid - 0.02, 0.9), dark)
	slab(inside, Vector3(q.turn, q.mid - 0.09, -2.4), Vector3(width - 0.5, q.mid, 0.5), c)
	for i in 4:  # a cupboard door and panels under the landing
		slab(inside, Vector3(q.turn + 0.2 + i * 0.8, 0.25, 0.8), Vector3(q.turn + 0.82 + i * 0.8, q.mid - 0.35, 0.86), w)
	run = (q.turn - q.top) / n
	up = (D - q.mid) / n
	for i in n:  # far flight, open underneath
		var x: float = q.turn - i * run
		var y: float = q.mid + (i + 1) * up
		slab(inside, Vector3(x - run, y - 0.3, -2.95), Vector3(x + 0.05, y - 0.05, -1.15), panel)
		slab(inside, Vector3(x - run, y - 0.07, -2.98), Vector3(x + 0.05, y - 0.02, -1.1), dark)
		slab(inside, Vector3(x - run, y - 0.08, -2.6), Vector3(x + 0.07, y, -1.45), c)
		if i % 2 == 0:
			slab(inside, Vector3(x - run * 0.5 - 0.03, y - 0.05, -1.13), Vector3(x - run * 0.5 + 0.03, y + 0.75, -1.07), panel)
	var rail := slab(inside, Vector3(-0.5, -0.05, -0.07), Vector3(0.5, 0.05, 0.07), dark)
	var a := Vector3(q.turn, q.mid + 0.95, -1.1)
	var b := Vector3(q.top, D + 0.95, -1.1)
	rail.position = (a + b) * 0.5
	rail.rotation.z = atan2(b.y - a.y, b.x - a.x)
	rail.scale.x = a.distance_to(b)
	for p: Array in [[q.turn, q.mid, -1.1], [q.top, D, -1.1], [q.top, D, 0.85]]:  # newel posts
		slab(inside, Vector3(p[0] - 0.08, p[1], p[2] - 0.08), Vector3(p[0] + 0.08, p[1] + 1.1, p[2] + 0.08), dark)
		var k := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.12
		ball.height = 0.24
		k.mesh = ball
		k.material_override = Mats.plain(Color("eab44c"), 0.25, 0.8)
		k.position = Vector3(p[0], p[1] + 1.18, p[2])
		inside.add_child(k)
	slab(inside, Vector3(q.top - 0.05, D + 0.85, -1.0), Vector3(q.top + 0.05, D + 0.95, 0.85), dark)
	for i in 5:
		slab(inside, Vector3(q.top - 0.03, D, -0.75 + i * 0.35), Vector3(q.top + 0.03, D + 0.85, -0.69 + i * 0.35), panel)

## How high the stairs are at x: far is the second flight, the one that reaches the bedrooms.
func stair_y(x: float, far: bool) -> float:
	var q: Dictionary = def.stairs
	if x >= q.turn:
		return q.mid
	if far:
		return minf(D, q.mid + (q.turn - x) / (q.turn - q.top) * (D - q.mid))
	return maxf(0.0, (x - q.foot) / (q.turn - q.foot) * q.mid)

func _fire(n: Node3D) -> void:
	fire = OmniLight3D.new()
	fire.position = Vector3(0, 0.7, 0.75)
	fire.light_color = Color("ff8c3a")
	fire.light_energy = 3.0
	fire.omni_range = 7.5
	fire.shadow_enabled = true
	fire.light_cull_mask = INDOOR_MASK
	n.add_child(fire)
	Flame.hearth(n, Vector3(0, 0.24, -0.02), 1.0, 0.86)

static func facade(parent: Node3D, w: float, siding: Color, trim: Color) -> void:
	var t := Mats.textured("wood", trim, 0.6)
	if w > 24.0:  # a big house is three wings side by side, each its own colour
		for q: Array in [[-0.3, 0.32, siding], [0.32, 0.68, Color("f0dcb4")], [0.68, -0.3, Color("c9685a")]]:
			var a: float = q[0] if q[0] < 0.0 else w * q[0]
			var b: float = w * q[1] if q[1] > 0.0 else w + 0.3
			slab(parent, Vector3(a, -0.05, 1.05), Vector3(b, 2 * D, 1.28), Mats.textured("siding", q[2], 0.75))
			if q[0] > 0.0:
				slab(parent, Vector3(a - 0.17, 0, 1.03), Vector3(a + 0.17, 2 * D, 1.42), t)
		_porch(parent, roundf(w * 0.5), t)
	else:
		slab(parent, Vector3(-0.3, -0.05, 1.05), Vector3(w + 0.3, 2 * D, 1.28), Mats.textured("siding", siding, 0.75))
	slab(parent, Vector3(-0.4, -0.05, 1.0), Vector3(w + 0.4, 0.4, 1.36), Mats.textured("brick", Color("a89c8e"), 0.9))
	slab(parent, Vector3(-0.35, D - 0.1, 1.05), Vector3(w + 0.35, D + 0.12, 1.36), t)
	for x in [-0.36, w + 0.06]:
		slab(parent, Vector3(x, 0, 1.03), Vector3(x + 0.3, 2 * D, 1.37), t)
	var door := roundf(w * 0.5)
	put(parent, "door", Vector3(door, 0.12, 1.42))
	for i in floori(w / 3.6):
		var x := 2.0 + i * (w - 4.0) / maxf(1.0, floorf(w / 3.6) - 1.0)
		if absf(x - door) > 1.6:
			put(parent, "ext_window", Vector3(x, 2.05, 1.32), 0, 1.15)
		put(parent, "ext_window", Vector3(x, D + 2.1, 1.32), 0, 1.15)
	var n := int(w / 2.0)
	for i in n:
		put(parent, "garland", Vector3((i + 0.5) * w / n, D + 0.08, 1.42), 0, w / n * 0.5)
		put(parent, "garland", Vector3((i + 0.5) * w / n, 2 * D - 0.1, 1.42), 0, w / n * 0.5)

## A little roof on posts over the front door, with a garland and snow on top.
static func _porch(parent: Node3D, x: float, t: Material) -> void:
	for d in [-1.7, 1.7]:
		slab(parent, Vector3(x + d - 0.1, 0, 2.3), Vector3(x + d + 0.1, 3.1, 2.5), t)
		for i in 6:
			slab(parent, Vector3(x + d - 0.12, 0.3 + i * 0.5, 2.28), Vector3(x + d + 0.12, 0.5 + i * 0.5, 2.52), Mats.plain(Color("d8343c"), 0.5))
	slab(parent, Vector3(x - 2.1, 3.05, 1.2), Vector3(x + 2.1, 3.25, 2.7), t)
	slab(parent, Vector3(x - 2.15, 3.25, 1.2), Vector3(x + 2.15, 3.42, 2.75), Mats.textured("snow", Color.WHITE, 0.9))
	for i in 2:
		put(parent, "garland", Vector3(x - 1.0 + i * 2.0, 3.1, 2.74))

static func roof(parent: Node3D, w: float, color: Color, siding: Color, trim: Color) -> void:
	var half := w * 0.5 + 0.8
	var rise := half * slope(w)
	var long := sqrt(half * half + rise * rise)
	var a := atan(slope(w))
	var y := 2.0 * D
	# Gable wall
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [1.2, -3.2]:
		var pts := [Vector3(-0.3, y - 0.25, z), Vector3(w * 0.5, y + rise - 0.35, z), Vector3(w + 0.3, y - 0.25, z)]
		if z < 0.0:
			pts.reverse()
		for p in pts:
			st.set_normal(Vector3(0, 0, signf(z)))
			st.add_vertex(p)
	var g := MeshInstance3D.new()
	g.mesh = st.commit()
	g.material_override = Mats.textured("siding", siding.lightened(0.08), 0.75)
	parent.add_child(g)
	for s in [-1.0, 1.0]:
		var side := Node3D.new()
		side.position = Vector3(w * 0.5 + s * half * 0.5, y + rise * 0.5, 0)
		side.rotation.z = -s * a
		parent.add_child(side)
		var h: float = long * 0.5 + 0.02
		slab(side, Vector3(-h, -0.42, -3.6), Vector3(h, -0.12, 1.6), Mats.textured("shingle", color, 0.8))
		slab(side, Vector3(-h, -0.45, 1.6), Vector3(h, -0.1, 1.7), Mats.textured("wood", trim, 0.6))
		slab(side, Vector3(-h, -0.14, -3.65), Vector3(h, -0.02, 1.62), Mats.textured("snow", Color.WHITE, 0.9))
		var n := int(long / 2.0)
		for i in n:
			var x: float = -h + (i + 0.5) * h * 2.0 / n
			var e := put(side, "eave_snow", Vector3(x, -0.13, 1.62), 0, h / n)
			e.scale = Vector3(h / n, 0.8, 0.8)
			for b in 4:
				var bulb := MeshInstance3D.new()
				var bm := SphereMesh.new()
				bm.radius = 0.055
				bm.height = 0.15
				bm.radial_segments = 10
				bm.rings = 5
				bulb.mesh = bm
				bulb.material_override = Mats.plain([Color("ff4d42"), Color("ffd25a"), Color("53d67a"), Color("5ab8ff")][b], 0.4, 0.0, 3.0)
				bulb.position = Vector3(x + (b - 1.5) * 0.5, -0.4, 1.76)
				side.add_child(bulb)
	put(parent, "roof_snow", Vector3(w * 0.5, y + rise - 0.1, 0.4), 90, 1.0).scale = Vector3(1.6, 0.8, 0.9)
	put(parent, "ext_window", Vector3(w * 0.5, y + rise * 0.42, 1.28), 0, 0.95)

func chimney_top() -> float:
	return roof_y(1.6, width) - 0.45 + 1.62

func set_open(k: float) -> void:
	openness = k
	front.position.y = -(2.0 * D + 0.9) * k * k * (3.0 - 2.0 * k)
	front.visible = k < 0.995
	inside.visible = k > 0.001

func step(dt: float, santa: Vector3, angry: bool) -> void:
	_t += dt
	if openness <= 0.0:
		return
	fire.light_energy = 4.6 * Flame.flicker(_t)
	# The floor he is on glows; the other one waits in half light.
	var up := smoothstep(1.6, D - 0.3, santa.y)
	for i in _lamps.size():
		var q: Array = _lamps[i]
		var on: float = 1.0 if q[2] < 0 else lerpf(0.26, 1.0, up if q[2] == 1 else 1.0 - up)
		(q[0] as OmniLight3D).light_energy = q[1] * on * ((0.86 + 0.2 * sin(_t * 7.0 + i)) if angry else 1.0)
	for i in _hung.size():
		_hung[i].rotation = Vector3(0, _t * 0.35 + i, sin(_t * 0.9 + i) * 0.05)
	for k in kids:
		k.step(dt)
	# The cat is the only one awake, and she is judging him.
	var head := cat.find_child("Head", true, false) as Node3D
	var to := santa + Vector3(0, 0.9, 0) - (cat.position + position + head.position)
	head.rotation.y = lerp_angle(head.rotation.y, clampf(atan2(to.x, maxf(to.z, 0.4)), -1.25, 1.25), dt * 5.0)
	head.rotation.x = lerpf(head.rotation.x, clampf(-to.y * 0.18, -0.5, 0.3), dt * 5.0)
	(cat.find_child("Tail", true, false) as Node3D).rotation = Vector3(sin(_t * 1.7) * 0.15, 0, sin(_t * 1.3) * 0.35)
