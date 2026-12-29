class_name Village
extends Node3D
## Outside: the village, the front of the house that opens like a cupboard, and the yard under the window.

const YARD := Vector3(0, 0, -70)  # the window scene has a stage of its own, far away
const FRONTS := {  # walls, shutters, roof, four colours of fairy lights
	"teal": ["f3e2c0", "2f6b66", "9a4e3a", "ffd079", "ff984b", "7ec49e", "8db6ff"],
	"ochre": ["e2953f", "7d3f2e", "4d5b57", "ffc861", "ffe2a0", "ffb040", "fff0c8"],
	"plum": ["c4727e", "4a2c4e", "6b4a63", "ff9ab8", "ffd079", "c79aff", "ff984b"],
	"navy": ["5f8fc4", "24365c", "46587c", "bfe0ff", "8db6ff", "ffffff", "9fd0ff"],
	"sage": ["93b071", "8c3f6d", "7a5a3a", "ff9ad0", "9fe08a", "ffd079", "ff8a70"],
}
var game: Evening
var open_ := 0.0  # 0 is shut, 1 is wide open
var sled: Node3D
var team: Array[Node3D] = []  # the two deer that are supposed to pull it
var moon := {}
var snowman := {}
var deer: Array[Dictionary] = []
var roofs: Array[Dictionary] = []
var eave: Node3D
var gag := 0
var _front: Node3D
var _halves: Array[Node3D] = []
var _roof: Node3D
var _sign: Node3D
var _step: Node3D
var _flakes: Array[GPUParticles3D] = []
var _yard: Node3D
var _drops: Array[Dictionary] = []
var _face := {}
var _t := 0.0
var _swing := 0.0
var _light: DirectionalLight3D
var _snowy: Array[ShaderMaterial] = []
var _lawn: Node3D
var _sky: Node3D
var _turning: Node3D

func setup(g: Evening) -> void:
	game = g
	_village()
	_step = Node3D.new()
	add_child(_step)
	for q: Array in [["deer", 11.6, 9.3, -66], ["deer", 10.4, 10.6, -58], ["fence", -1.4, 9.6, 90], ["pine", -1.9, 7.6, 0], ["pine", 14.1, 7.2, 40], ["lamppost", 3.3, 9.6, 0]]:
		var n := _out(q[0], Vector3(q[1], -0.1, q[2]), q[3])
		_step.add_child(n)
		if q[0] == "deer":
			n.set_meta("home", n.position)
			n.set_meta("turn", q[3])
			team.push_front(n)
	sled = _out("sled", Vector3(8.6, -0.1, 9.0), -62)
	_step.add_child(sled)
	for q: Vector3 in [Vector3(4.6, 1.7, 6.1), Vector3(7.4, 1.7, 6.1), Vector3(3.3, 1.9, 9.9)]:
		_step.add_child(_lamp(q, "ffb45c", 1.7, 5.5))
	var sp := SpotLight3D.new()  # so that the sign can be read
	sp.light_color = Color("ffdca8")
	sp.light_energy = 7.0
	sp.spot_range = 9.0
	sp.spot_angle = 24
	sp.light_cull_mask = 2
	_step.add_child(sp)
	sp.look_at_from_position(Vector3(6, 7.0, 11.2), Vector3(6, 3.4, 5.9))
	_yard_set()

func _out(id: String, at: Vector3, turn := 0.0, size := 1.0, tints := {}, layer := 2) -> Node3D:
	var n := Toy.model(id, tints)
	n.position = at
	n.rotation_degrees.y = turn
	n.scale = Vector3.ONE * size
	Toy.side(n, layer)
	return n

func _lamp(at: Vector3, c: String, power: float, reach: float, mask := 2) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(c)
	l.light_energy = power
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.light_cull_mask = mask
	return l

func _snow(at: Vector3, box: Vector3, count: int, layer: int) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = count
	g.lifetime = 7.0
	g.preprocess = 7.0
	g.position = at
	g.visibility_aabb = AABB(-box * 1.5 - Vector3(0, 9, 0), box * 3.0 + Vector3(0, 12, 0))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = box
	m.direction = Vector3(0.25, -1, 0)
	m.spread = 14.0
	m.initial_velocity_min = 0.7
	m.initial_velocity_max = 1.4
	m.gravity = Vector3.ZERO
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.35
	m.turbulence_noise_scale = 3.0
	m.scale_min = 0.5
	m.scale_max = 1.3
	g.process_material = m
	var q := SphereMesh.new()
	q.radius = 0.022
	q.height = 0.044
	q.radial_segments = 6
	q.rings = 3
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.albedo_color = Color(0.80, 0.86, 0.98)
	q.material = s
	g.draw_pass_1 = q
	g.layers = layer
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	_flakes.append(g)
	return g

func _village() -> void:
	var field := _out("snowfield", Vector3(6, -0.3, 1))
	add_child(field)
	_snowy = Toy.own(field)
	for q: Array in [["cottage_a", 4.0, -19, 12, 2.0], ["cottage_b", 11.6, -20, -14, 2.1], ["cottage_c", -8.0, -13, 38, 2.0], ["cottage_a", 21.5, -13, -38, 2.0], ["cottage_b", -14.0, -5, 62, 2.0], ["cottage_c", 27.0, -5, -60, 2.0],
			["pine", 4.6, -7.4, 0, 1.1], ["pine", 7.9, -8.2, 40, 1.3], ["pine", 9.2, -10.0, 80, 1.6], ["pine", -2.4, -5.2, 10, 1.2], ["pine", -3.4, -2.4, 70, 1.0], ["pine", 14.4, -4.6, 30, 1.2], ["pine", 15.6, -1.4, 50, 1.0], ["pine", 1.5, -9.0, 0, 1.4], ["pine", 12.4, -8.4, 0, 1.5], ["pine", -4.6, 3.0, 0, 1.2], ["pine", 16.8, 3.4, 0, 1.2]]:
		add_child(_out(q[0], Vector3(q[1], -0.3, q[2]), q[3], q[4]))
	add_child(_out("lamppost", Vector3(6.9, -0.3, -5.9), 0, 1.15))
	var m := _out("moon", Vector3(21.5, 13.2, -20), -16, 1.75)
	add_child(m)
	_face = Toy.parts(m)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-38, 42, 0)
	light.light_color = Color("9db8ff")
	light.light_energy = 0.55
	light.light_cull_mask = 6
	light.shadow_caster_mask = 6
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 40
	add_child(light)
	_light = light
	for q: Vector3 in [Vector3(6.9, 1.9, -5.6), Vector3(4.2, 1.2, -15.6), Vector3(11.0, 1.2, -16.6), Vector3(-5.6, 1.2, -10.4), Vector3(19.4, 1.2, -10.6)]:
		add_child(_lamp(q, "ffb45c", 2.6, 6.5))
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 70:
		add_child(_blur(Vector3(r.randf_range(-20, 32), r.randf_range(0.2, 9.5), r.randf_range(-30, -22)), r, 2))
	for i in 34:  # and across the street, for when he looks out of the front
		add_child(_blur(Vector3(r.randf_range(-22, 34), r.randf_range(0.5, 12.0), r.randf_range(-16, -9)), r, 2))
	_sky = Node3D.new()
	add_child(_sky)
	_stars(Vector3(6, 1.5, -40), 2, _sky)
	_snow(Vector3(6, 7, -10), Vector3(16, 0.5, 5), 420, 2)
	_snow(Vector3(6, 9, 13), Vector3(11, 0.5, 6), 420, 2)

func _blur(at: Vector3, r: RandomNumberGenerator, layer: int) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * r.randf_range(0.35, 1.1)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = load("res://assets/textures/bokeh.png")
	var tone: Color = [Color("ffb45e"), Color("ffcf8a"), Color("ff8c4a"), Color("8fb4ff")][r.randi() % 4]
	tone.a = r.randf_range(0.06, 0.3)
	m.albedo_color = tone
	q.material_override = m
	q.position = at
	q.layers = layer
	return q

# ---------------------------------------------------------------- the front of the house
## Paints the front for whoever lives here.
func paint(home: Dictionary, title: bool) -> void:
	sled.position = Vector3(8.6, -0.1, 9.0)
	sled.rotation = Vector3(0, deg_to_rad(-62), 0)
	for d in team:
		d.position = d.get_meta("home")
		d.rotation = Vector3(0, deg_to_rad(d.get_meta("turn")), 0)
	for n: Node3D in [_front, _roof, _sign, _lawn]:
		if n:
			n.queue_free()
	var c: Array = FRONTS[home.paper]
	_front = _out("front", Vector3.ZERO, 0, 1, {"paint__plaster": Color(c[0]), "paint__leaf": Color(c[1]), "paint__teal": Color(c[1]), "paint__slat": Color(c[1]).lightened(0.12),
		"glow__eave0": Color(c[3]), "glow__eave1": Color(c[4]), "glow__eave2": Color(c[5]), "glow__eave3": Color(c[6])})
	var tiles := {"paint__plaster": Color(c[0])}
	for hex: String in ["7d4a3a", "8a5443", "734234"]:  # the bricks of the chimney keep their own colour
		tiles["paint__#" + hex] = Color(c[2]) * (Color(hex).v / 0.50)
	_roof = _out("roof", Vector3.ZERO, 0, 1, tiles)
	_lawn = _lawn_of(home)
	_step.add_child(_lawn)
	day(0.0)
	add_child(_front)
	add_child(_roof)
	_halves = [_front.find_child("FrontL", true, false), _front.find_child("FrontR", true, false)]
	if title:
		_sign = _out("sign", Vector3(6, 3.3, 5.9))
	else:
		_sign = _out("menuboard", Vector3(6, 3.05, 5.9), 0, 0.78)
		var l := Label3D.new()
		l.text = home.who
		l.font = Kit.serif(640, 72, 100, 1)
		l.font_size = 150
		l.pixel_size = 0.0034
		l.modulate = Color("f6e2b4")
		l.outline_size = 0
		l.shaded = true
		l.position = Vector3(0, 0.02, 0.075)
		l.layers = 2
		l.width = 700
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.line_spacing = -46
		_sign.add_child(l)
	add_child(_sign)
	(_face.Open as Node3D).visible = game.screams >= 5  # somebody kept the moon up
	(_face.Shut as Node3D).visible = game.screams < 5

## What this family has put out in the snow.
func _lawn_of(home: Dictionary) -> Node3D:
	var lawn := Node3D.new()
	var put := func(id: String, at: Vector3, turn: float, size: float, tints := {}) -> Node3D:
		var n := _out(id, at, turn, size, tints)
		lawn.add_child(n)
		return n
	_turning = null
	match String(home.paper):
		"teal":
			put.call("snowman", Vector3(1.7, -0.1, 8.4), 20, 1.0)
		"ochre":  # one each
			put.call("snowman", Vector3(0.9, -0.1, 8.2), 26, 0.86, {"cloth__sm_scarf": Color("2f8f86")})
			put.call("snowman", Vector3(2.25, -0.1, 8.9), -14, 0.66, {"cloth__sm_scarf": Color("e07f9c")})
		"plum":  # he likes everything big
			put.call("horse", Vector3(1.5, -0.1, 8.4), 52, 1.85)
		"navy":
			var n: Node3D = put.call("pyramid", Vector3(1.5, -0.1, 8.4), 0, 2.7)
			_turning = Toy.parts(n).Spin
			lawn.add_child(_lamp(Vector3(1.5, 1.2, 9.2), "ffb45c", 1.3, 3.0))
		"sage":  # Grandma's bear likes some fresh air
			put.call("armchair", Vector3(1.3, -0.1, 8.3), 24, 1.12, {"cloth__chair": Color("a8628a"), "cloth__chair_dark": Color("7c4266")})
			put.call("teddy", Vector3(1.38, 0.52, 8.45), 24, 1.35)
			var lamp: Node3D = put.call("lamp", Vector3(0.1, 0.1, 7.9), 0, 1.15)
			lawn.add_child(_lamp(lamp.position + Vector3(0.2, 1.75, 0.5), "ffc27a", 1.5, 3.6))
	return lawn

## Christmas morning, outside as well.
func day(k: float) -> void:
	var e: Environment = game.shots.env
	e.background_color = Color("1b2338").lerp(Color("c3d3ea"), k)
	e.fog_light_color = Color("1b2744").lerp(Color("c6d2e6"), k)
	_light.light_color = Color("9db8ff").lerp(Color("ffdcb4"), k)
	if k > 0.0:
		_light.light_energy = lerpf(0.22, 1.5, k)
		for m in _snowy:
			m.set_shader_parameter("tint", Color("747988").lerp(Color.WHITE, k))
	_sky.visible = k < 0.4

func opening(k: float) -> void:
	open_ = k
	if _roof == null:  # tests never go outside
		return
	var a := smoothstep(0.18, 0.95, k)
	if _halves.size() == 2:
		_halves[0].rotation.y = deg_to_rad(-152.0) * a
		_halves[1].rotation.y = deg_to_rad(152.0) * a
	var up := smoothstep(0.0, 0.75, k)
	_roof.position = Vector3(0, up * up * 13.0, -up * 3.0)
	_roof.rotation.x = -0.10 * sin(up * PI)
	_sign.position.y = (3.3 if _sign.name.contains("sign") else 3.05) + smoothstep(0.0, 0.4, k) * 9.0
	_dim(a)
	var shut := k < 0.999
	_front.visible = shut
	_roof.visible = shut
	_sign.visible = shut
	_step.visible = shut
	_flakes[1].visible = shut
	_flakes[1].emitting = shut

## The night outside goes darker once the front is open, so that the room is the bright thing in the picture.
func _dim(k: float) -> void:
	_light.light_energy = lerpf(0.55, 0.22, k)
	for m in _snowy:
		m.set_shader_parameter("tint", Color.WHITE.lerp(Color("747988"), k))

func chimney() -> Vector3:
	return Vector3(2.75, 7.15, -1.35)

# ---------------------------------------------------------------- the yard, for when he needs some air
func _yard_set() -> void:
	_yard = Node3D.new()
	_yard.position = YARD
	add_child(_yard)
	var put := func(id: String, at: Vector3, turn := 0.0, size := 1.0) -> Node3D:
		var n := _out(id, at, turn, size, {}, 4)
		_yard.add_child(n)
		return n
	put.call("yardwall", Vector3.ZERO)
	put.call("snowfield", Vector3(0, -0.3, 7))
	var win: Node3D = put.call("window", Vector3(0, 0.96, 0.02), 180)
	var w := Toy.parts(win)
	(w.CaseR as Node3D).rotation.y = -2.2
	(w.CaseL as Node3D).rotation.y = 2.2
	snowman = Toy.parts(put.call("snowman", Vector3(-2.7, -0.2, 2.6), 150, 1.05))
	for i in 3:
		var n: Node3D = put.call("deer", Vector3(2.3 + i * 1.15, -0.25, 3.2 + i * 0.75), 205 - i * 8, 1.0)
		var d := Toy.parts(n)
		d["node"] = n
		deer.append(d)
	for q: Array in [["pine", -4.8, 1.6, 0, 1.4], ["pine", 5.6, 1.2, 40, 1.5], ["pine", -6.4, 4.6, 20, 1.2], ["pine", 7.6, 5.0, 70, 1.3], ["pine", -5.5, 15, 0, 1.5], ["pine", 6.5, 14, 0, 1.4]]:
		put.call(q[0], Vector3(q[1], -0.3, q[2]), q[3], q[4])
	for q: Array in [["cottage_a", -4.6, 19, 196], ["cottage_b", 2.6, 21, 172], ["cottage_c", 9.6, 17, 146]]:
		var n: Node3D = put.call(q[0], Vector3(q[1], -0.3, q[2]), q[3], 2.0)
		var d := Toy.parts(n)
		d["lit"] = Toy.own(n, "window")
		roofs.append(d)
	var m: Node3D = put.call("moon", Vector3(-1.2, 7.6, 22), 180, 1.2)
	moon = Toy.parts(m)
	moon["node"] = m
	eave = Node3D.new()
	_yard.add_child(eave)
	var lump := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 1.0
	b.height = 1.2
	lump.mesh = b
	lump.scale = Vector3(1.05, 0.62, 0.62)
	lump.material_override = Toy.stuff("paint", Color("eef3fb"), 0.85)
	lump.layers = 4
	eave.add_child(lump)
	_yard.add_child(_lamp(Vector3(0, 1.6, -0.5), "ffb866", 3.2, 4.5, 4))
	_yard.add_child(_lamp(Vector3(0.6, 2.4, 3.2), "ffd9a8", 1.3, 6.0, 4))
	for q: Vector3 in [Vector3(-3.6, 1.2, 15.6), Vector3(2.4, 1.2, 17.4), Vector3(8.6, 1.2, 13.8)]:
		_yard.add_child(_lamp(q, "ffb45c", 2.6, 6.0, 4))
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for i in 40:
		_yard.add_child(_blur(Vector3(r.randf_range(-20, 20), r.randf_range(0.3, 9.0), r.randf_range(25, 32)), r, 4))
	_snow(YARD + Vector3(0, 7, 8), Vector3(12, 0.5, 9), 420, 4)
	_stars(Vector3(0, 0, 34), 4, _yard)
	_bulbs(Vector3(-3.6, 4.02, 0.52), Vector3(3.6, 4.02, 0.52), 26, 4, _yard)
	reset_yard()

## A painted night: dots of light, a few of them bigger.
func _stars(at: Vector3, layer: int, to: Node3D) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := SphereMesh.new()
	q.radius = 0.5
	q.height = 1.0
	q.radial_segments = 8
	q.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	q.material = m
	mm.mesh = q
	mm.instance_count = 150
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for i in 150:
		var size := 0.05 + 0.10 * pow(r.randf(), 3)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), at + Vector3(r.randf_range(-34, 34), 3.5 + 22.0 * r.randf(), 0)))
		mm.set_instance_color(i, Color("ffe9c4").lerp(Color("bcd2ff"), r.randf()) * r.randf_range(0.5, 1.4))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.layers = layer
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(n)

## Coloured bulbs on a string that sags between hooks.
func _bulbs(a: Vector3, b: Vector3, count: int, layer: int, to: Node3D) -> Node3D:
	var root := Node3D.new()
	to.add_child(root)
	var tones := ["ff6b4a", "ffc24a", "6fd08a", "6fb4ff", "ff8fb8"]
	for c in tones.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var q := SphereMesh.new()
		q.radius = 0.055
		q.height = 0.15
		q.radial_segments = 12
		q.rings = 7
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(tones[c])
		m.emission_enabled = true
		m.emission = Color(tones[c])
		m.emission_energy_multiplier = 1.7
		q.material = m
		mm.mesh = q
		var mine := range(count).filter(func(i): return i % tones.size() == c)
		mm.instance_count = mine.size()
		for j in mine.size():
			var k: float = (float(mine[j]) + 0.5) / float(count)
			mm.set_instance_transform(j, Transform3D(Basis.IDENTITY, a.lerp(b, k) - Vector3(0, 0.05 + 0.15 * absf(sin(k * PI * 4.0)), 0)))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.layers = layer
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(n)
	return root

func yard(p: Vector3) -> Vector3:
	return YARD + p

func reset_yard() -> void:
	_yard.hide()
	_flakes[2].emitting = false
	_flakes[2].hide()
	eave.position = Vector3(0, 4.55, 0.35)
	(moon.Shut as Node3D).show()
	(moon.Open as Node3D).hide()
	(moon.node as Node3D).position = Vector3(-1.2, 7.6, 22)
	(moon.node as Node3D).rotation.z = 0
	(snowman.Head as Node3D).position = Vector3(0, 1.3, 0)
	(snowman.Head as Node3D).rotation = Vector3.ZERO
	(snowman.Body as Node3D).rotation = Vector3.ZERO
	for d in deer:
		(d.node as Node3D).rotation.z = 0
		(d.node as Node3D).position.y = -0.25
		(d.Head as Node3D).rotation = Vector3.ZERO
	for d in roofs:
		for s: String in ["SnowR", "SnowL"]:
			(d[s] as Node3D).show()
			if d.has(s + "_at"):
				(d[s] as Node3D).position = d[s + "_at"]
			else:
				d[s + "_at"] = (d[s] as Node3D).position
		for m: ShaderMaterial in d.lit:
			m.set_shader_parameter("glowing", 0.10)

func show_yard(which: int) -> void:
	gag = which
	reset_yard()
	_yard.show()
	_flakes[2].show()
	_flakes[2].emitting = true

## What the whole village thinks of it. s is the time since he opened his mouth.
func react(s: float, dt: float) -> void:
	var words := game.words
	match gag % 5:
		0:  # the snow on the roof lets go
			var q := clampf((s - 1.15) / 0.28, 0.0, 1.0)
			var on := (game.nick.p.Hat as Node3D).global_position - YARD + Vector3(0, 0.36, 0.02)
			eave.position = Vector3(0, 4.55, 0.35).lerp(on, q * q)
			var squash := sin((s - 1.43) * 17.0) * exp(-(s - 1.43) * 6.0) if s > 1.43 else 0.0
			eave.scale = Vector3(lerpf(1.0, 0.66, q) * (1.0 + 0.30 * squash), 1.0 - 0.34 * squash, 1.0 + 0.20 * squash)
			if s > 1.43:
				(game.nick.p.Hat as Node3D).scale.y = 0.35
			if s - dt < 1.43 and s >= 1.43:
				game.hear("flump", 3)
				game.shake(0.5)
				game.nick.thump(0.7)
				words.ring(yard(on), 16, 0.20, 2.4, "snow")
				words.burst(yard(on), "snow", 26, 3.0, 0.09)
		1:  # the snowman loses his head
			var h: Node3D = snowman.Head
			if s > 0.75:
				var k := s - 0.75
				h.position = Vector3(minf(1.5, k * 1.5), maxf(0.22, 1.3 + 3.2 * k - 7.5 * k * k), minf(0.7, k * 0.7))
				h.rotation = Vector3(0, 0, -minf(1.0, k) * TAU * 0.98)
				(snowman.Body as Node3D).rotation.y = 0.45 * sin(k * 9.0) * smoothstep(0.7, 1.0, k)
				if k - dt < 0.0:
					game.hear("pop", 2)
				if k - dt < 0.62 and k >= 0.62:
					game.hear("flump", -4)
		2:  # every roof in the village
			for i in roofs.size():
				var k := s - 0.8 - i * 0.22
				for side: String in ["SnowR", "SnowL"]:
					var n: Node3D = roofs[i][side]
					if k > 0.0:
						var x := 1.0 if side == "SnowR" else -1.0
						n.position = (roofs[i][side + "_at"] as Vector3) + Vector3(x * k * 1.6, -k * k * 3.4, 0)
						n.visible = k < 0.75
						if k - dt < 0.0 and side == "SnowR":
							game.hear("flump", -5 + i, 0.15)
						if k - dt < 0.6 and k >= 0.6 and side == "SnowR":
							words.ring((roofs[i].House as Node3D).global_position + Vector3(0, 0.6, -2.2), 10, 0.5, 4.0, "snow")
				for m: ShaderMaterial in roofs[i].lit:
					m.set_shader_parameter("glowing", 3.6 if s > 1.6 + i * 0.3 else 0.10)
		3:  # deer are easily upset
			for i in deer.size():
				var d := deer[i]
				var k := s - 0.95 - i * 0.42
				(d.Head as Node3D).rotation.y = 0.5 * smoothstep(0.2, 0.5, s) * (1.0 if i % 2 else -1.0) if k < -0.2 else 0.0
				if k > 0.0:
					var f := clampf(k / 0.34, 0.0, 1.0)
					var node: Node3D = d.node
					node.rotation.z = (PI / 2.0) * f * f * (1.0 if i % 2 else -1.0)
					node.position.y = -0.25 + 0.22 * f
					if k - dt < 0.34 and k >= 0.34:
						game.hear("tok%d" % (i + 1), 1)
						words.ring(node.global_position + Vector3(0, 0.2, 0), 8, 0.2, 2.0, "snow")
		4:  # and somebody was trying to sleep
			var n: Node3D = moon.node
			var up := s > 1.0
			(moon.Shut as Node3D).visible = not up
			(moon.Open as Node3D).visible = up
			n.rotation.z = 0.10 * sin(s * 40.0) * exp(-maxf(0.0, s - 0.3) * 3.0) if s > 0.3 else 0.0
			if s - dt < 1.0 and up:
				game.hear("gasp", -2)
			var k := maxf(0.0, s - 1.75)
			n.position.y = 7.6 - k * k * 9.0
			if s - dt < 1.75 and s >= 1.75:
				game.hear("creak", 0)

func looks(dt: float) -> void:
	_t += dt
	_swing = lerpf(_swing, 0.0, 1.0 - exp(-dt * 0.8))
	if _turning and _step.visible:
		_turning.rotation.y += dt * 0.9
	if _sign and _sign.visible:
		_sign.rotation.z = 0.012 * sin(_t * 1.1) + _swing * sin(_t * 4.0)
		_sign.rotation.x = 0.010 * sin(_t * 0.8 + 1.0)

func nudge(power := 0.1) -> void:
	_swing = power
