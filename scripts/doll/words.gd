class_name Words
extends Node3D
## Shouts cut out of plywood, and puffs of cotton wool.

const MOST := 220
const INK := {"word_snap": "a01804", "word_boing": "a84400", "word_choo": "0a5054", "word_whoops": "14529c", "word_santa": "a00c0c", "word_aaargh": "a00c0c", "word_caught": "a00c0c"}
var cam: Camera3D
var dark := 0.0  # the lights are off, so things glow a little more
var _bits: Array[Dictionary] = []
var _pool: Array[MeshInstance3D] = []
var _shouts: Array[Dictionary] = []
var _ball: SphereMesh
var _mats := {}

func _ready() -> void:
	_ball = SphereMesh.new()
	_ball.radius = 1.0
	_ball.height = 2.0
	_ball.radial_segments = 16
	_ball.rings = 9
	for q: Array in [["wool", "f1ede6", 0.0], ["dust", "cdb79c", 0.0], ["soot", "4a4340", 0.0], ["snow", "eef4fc", 0.0], ["gold", "ffc860", 1.6], ["crumb", "a86a34", 0.0], ["star", "ffe9a8", 2.4]]:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(q[1])
		m.roughness = 0.95
		if q[2] > 0.0:
			m.emission_enabled = true
			m.emission = Color(q[1])
			m.emission_energy_multiplier = q[2]
		_mats[q[0]] = m

func _bit(what: String, at: Vector3, v: Vector3, size: float, life: float, grav := 0.0, drag := 3.0, late := 0.0) -> void:
	var n: MeshInstance3D
	if _pool.is_empty():
		if _bits.size() >= MOST:
			return
		n = MeshInstance3D.new()
		n.mesh = _ball
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	else:
		n = _pool.pop_back()
	n.material_override = _mats[what]
	n.layers = 3
	n.position = at
	n.scale = Vector3.ONE * 0.001
	n.hide()
	_bits.append({"n": n, "v": v, "s": size, "life": life, "t": -late, "g": grav, "d": drag, "floor": at.y > 0.02 and grav > 0.0})

# ---------------------------------------------------------------- cotton wool
func dust(at: Vector3, count := 5, size := 0.16) -> void:
	for i in count:
		var a := randf() * TAU
		_bit("dust", at + Vector3(sin(a), 0.2, cos(a)) * size * 0.5, Vector3(sin(a) * 1.5, randf_range(0.3, 1.0), cos(a) * 1.5), size * randf_range(0.6, 1.15), randf_range(0.35, 0.6))

func ring(at: Vector3, count := 12, size := 0.2, fast := 3.2, what := "dust") -> void:
	for i in count:
		var a := (i + randf() * 0.5) / count * TAU
		_bit(what, at + Vector3(sin(a), 0.15, cos(a)) * 0.3, Vector3(sin(a) * fast, randf_range(0.2, 0.9), cos(a) * fast), size * randf_range(0.45, 1.1), randf_range(0.4, 0.75), 0.0, 4.5)

func steam(at: Vector3, d: Vector3, power: float) -> void:
	_bit("wool", at, d * lerpf(1.6, 3.8, power) + Vector3(0, 0.6, 0), lerpf(0.05, 0.13, power), lerpf(0.35, 0.6, power), -1.0, 2.5)

func smoke(at: Vector3) -> void:
	_bit("wool", at, Vector3(randf_range(-0.2, 0.2), 1.3, randf_range(-0.2, 0.2)), randf_range(0.09, 0.15), 0.9, -0.6, 1.5)

## Something is burning.
func smoulder(at: Vector3) -> void:
	_bit("soot", at, Vector3(randf_range(-0.35, 0.35), 1.9, 0.1), randf_range(0.10, 0.19), 0.95, -1.2, 1.3)

func burst(at: Vector3, what := "gold", count := 16, fast := 3.4, size := 0.05, grav := 7.0) -> void:
	for i in count:
		var a := randf() * TAU
		var u := randf_range(0.25, 1.0)
		_bit(what, at, Vector3(sin(a) * (1.0 - u * 0.5), u * 1.3, cos(a) * (1.0 - u * 0.5)) * fast * randf_range(0.6, 1.1), size * randf_range(0.6, 1.3), randf_range(0.5, 0.95), grav, 1.2)

func soot(at: Vector3, count := 22) -> void:
	for i in count * 2:
		var a := randf() * TAU
		_bit("soot", at, Vector3(sin(a) * 2.6, randf_range(0.4, 2.6), absf(cos(a)) * 3.4), randf_range(0.04, 0.13), randf_range(0.5, 1.1), -0.4, 2.6)

func zed(at: Vector3) -> void:
	_say("word_z", at, 0.34, 1.7, "zed")

func heart(at: Vector3) -> void:
	_say("heart", at, 0.75, 1.3, "zed")

# ---------------------------------------------------------------- plywood
## how: "shout" pops up and drops; "zed" drifts away; "stay" waits for hush().
func shout(id: String, at: Vector3, size := 1.0, life := 1.05) -> Node3D:
	return _say(id, at, size, life, "shout")

func _say(id: String, at: Vector3, size: float, life: float, how: String) -> Node3D:
	var n := Toy.model(id)
	add_child(n)
	Toy.side(n, 3)
	for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m in Toy.own(n):
		if how == "shout":  # mostly its own colour, whatever the lamps are doing
			var c: Color = m.get_shader_parameter("tint")
			var deep := smoothstep(0.35, 0.55, c.s)  # the letters, not the birch behind them
			if c.s > 0.35:
				m.set_shader_parameter("tint", Color(INK[id]) if INK.has(id) else c.darkened(0.4))
			m.set_shader_parameter("glowing", lerpf(0.42, 1.1, dark))
		else:
			m.set_shader_parameter("glowing", 0.6)
	if how == "shout":  # held up in front of everything, and a little smaller for it
		var d := cam.global_position - at
		at += d.normalized() * 2.2
		size *= 1.0 - 2.2 / maxf(4.0, d.length())
	n.position = at
	n.scale = Vector3.ONE * 0.001
	_shouts.append({"n": n, "at": at, "s": size, "life": life, "t": 0.0, "how": how, "lean": randf_range(-0.14, 0.14), "drift": randf_range(-0.25, 0.25)})
	return n

## Takes the big words down at once, for when the view changes.
func hush() -> void:
	for s in _shouts:
		s.t = s.life

func clear() -> void:
	for s in _shouts:
		(s.n as Node3D).queue_free()
	_shouts.clear()
	for b in _bits:
		(b.n as Node3D).hide()
		_pool.append(b.n)
	_bits.clear()

func step(dt: float) -> void:
	for i in range(_bits.size() - 1, -1, -1):
		var b := _bits[i]
		b.t += dt
		if b.t < 0.0:
			continue
		var n: MeshInstance3D = b.n
		n.show()
		var k: float = b.t / b.life
		if k >= 1.0:
			n.hide()
			_pool.append(n)
			_bits.remove_at(i)
			continue
		b.v.y -= b.g * dt
		b.v *= exp(-dt * b.d)
		n.position += b.v * dt
		if b.floor and n.position.y < 0.03:
			n.position.y = 0.03
			b.v.y = absf(b.v.y) * 0.4
		n.scale = Vector3.ONE * maxf(0.001, b.s * smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.45, 1.0, k)))
	for i in range(_shouts.size() - 1, -1, -1):
		var s := _shouts[i]
		s.t += dt
		var n: Node3D = s.n
		var k: float = s.t / s.life
		if k >= 1.0:
			n.queue_free()
			_shouts.remove_at(i)
			continue
		var size: float = s.s
		var at: Vector3 = s.at
		var lean: float = s.lean
		if s.how == "shout":
			var q := clampf(s.t / 0.20, 0.0, 1.0)
			size *= 1.0 + 2.7 * pow(q - 1.0, 3) + 1.7 * pow(q - 1.0, 2)  # overshoots, then settles
			var gone := smoothstep(0.78, 1.0, k)
			size *= 1.0 - gone
			at.y += 0.35 * q - 0.9 * gone * gone
			lean += 0.09 * sin(s.t * 21.0) * exp(-s.t * 5.0) + gone * 0.5 * signf(s.lean)
		else:
			size *= smoothstep(0.0, 0.25, k) * (1.0 - smoothstep(0.6, 1.0, k))
			at += Vector3(s.drift + 0.12 * sin(s.t * 3.2), 0.75 * s.t, 0)
			lean += 0.3 * sin(s.t * 2.6)
		n.global_position = at
		n.global_basis = cam.global_basis * Basis(Vector3(0, 0, 1), lean) * Basis.from_scale(Vector3.ONE * maxf(0.001, size))
