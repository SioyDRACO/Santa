class_name Trail
extends Node3D
## Where one sleepwalker is heading, and what it is dreaming of.

const DOTS := 40
var kid: Kiddo
var game: Evening
var _dots: MultiMeshInstance3D
var _bubble: Node3D
var _cookie: Node3D
var _a := 0.0
var _t := 0.0
var _mats: Array[ShaderMaterial] = []

func setup(g: Evening, k: Kiddo) -> void:
	game = g
	kid = k
	var c := CylinderMesh.new()
	c.top_radius = 0.075
	c.bottom_radius = 0.085
	c.height = 0.024
	c.radial_segments = 18
	c.rings = 1
	var m := StandardMaterial3D.new()
	var tone := Color(Homes.COLOURS[k.who])
	m.albedo_color = tone
	m.emission_enabled = true
	m.emission = tone
	m.emission_energy_multiplier = 0.35
	m.roughness = 0.5
	c.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = c
	mm.instance_count = DOTS
	_dots = MultiMeshInstance3D.new()
	_dots.multimesh = mm
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dots)
	_bubble = Toy.model("bubble")
	add_child(_bubble)
	var plate := Toy.model("bait")
	_cookie = (Toy.parts(plate).Cookie as Node3D).duplicate()
	plate.free()
	_bubble.add_child(_cookie)
	_cookie.position = Vector3(0, 0.02, 0.06)
	_cookie.rotation = Vector3(PI / 2, 0, 0)
	_cookie.scale = Vector3.ONE * 1.35
	for q: GeometryInstance3D in _bubble.find_children("*", "GeometryInstance3D", true, false):
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mats = Toy.own(_bubble)
	_bubble.hide()

func looks(dt: float) -> void:
	_t += dt
	var on := kid.state == "walk" and kid.goal != null and kid.goal.armed and game.mode == "play"
	_a = move_toward(_a, 1.0 if on else 0.0, dt * 6.0)
	var mm := _dots.multimesh
	var n := 0
	if on and not kid.path.is_empty():
		var gap := 0.40
		var from := kid.at
		var carry := gap * fposmod(_t * 1.6, 1.0) + 0.42
		for q in kid.path:
			var l := from.distance_to(q)
			while carry < l and n < DOTS:
				var at := from.lerp(q, carry / l)
				var left := at.distance_to(kid.goal.at)
				if left > 0.34:
					mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * _a), Vector3(at.x, 0.02, at.y)))
					n += 1
				carry += gap
			carry -= l
			from = q
	mm.visible_instance_count = n
	_bubble.visible = _a > 0.01
	if _bubble.visible:
		for m in _mats:
			m.set_shader_parameter("glowing", 0.08 + 0.5 * game.house.dark)
		var k := kid.close
		var pulse := 1.0 + 0.10 * k * sin(_t * lerpf(6.0, 24.0, k))
		var size := lerpf(0.62, 1.0, k) * pulse * _a
		_bubble.global_position = kid.global_position + Vector3(0.52, 1.95 + 0.05 * sin(_t * 2.2), 0.1)
		_bubble.global_basis = game.cam.global_basis * Basis(Vector3(0, 0, 1), 0.05 * sin(_t * 1.7) + 0.07 * k * sin(_t * 31.0)) * Basis.from_scale(Vector3.ONE * maxf(0.01, size))
