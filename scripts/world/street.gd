class_name Street
extends Node3D
## The snowy neighbourhood: sky, ground, lamps, trees, other houses, falling snow and footprints.

const LANE := 2.3
const LEFT := -5.0
const SNOW := Color("d3dcf0")
const SIGN := Vector3(0.05, 1.3, 0.1)
var env: Environment
var moon: DirectionalLight3D
var snow: GPUParticles3D
var _prints: MultiMesh
var front: Node3D  # lanterns along the front of the house
var walls: Array[OmniLight3D] = []  # lights by the house, which dim once we are looking inside it
var _next := 0
var _hole := Vector2.ZERO
var _noise := FastNoiseLite.new()

func build(space: Space2, house_x: float, house_w: float) -> void:
	_hole = Vector2(house_x - 0.6, house_x + house_w + 0.6)
	var end := house_x + house_w
	_sky()
	_ground()
	space.ledge(-40.0, 0.0, 160.0, 0.0, {kind = "snow"})
	space.wall(LEFT - 1.0, -1.0, LEFT, 30.0)
	space.wall(end + 9.0, -1.0, end + 10.0, 30.0)
	# On the street
	var post := House.put(self, "signpost", Vector3(5.2, 0, 0.7), 0, 1.0)
	var said := Label3D.new()  # the first sign of trouble
	said.text = "NO TRAPS\nthis way  >"
	said.font = Kit.hand(700)
	said.font_size = 80
	said.line_spacing = -26.0
	said.pixel_size = 0.0024
	said.modulate = Color("fff4da")
	said.outline_size = 0
	said.shaded = true
	said.position = SIGN
	said.rotation.z = 0.03
	post.add_child(said)
	House.put(self, "car", Vector3(14.9, 0, 1.0), 0, 1.0)
	space.ledge(13.8, 1.38, 15.7, 1.38, {kind = "car"})
	House.put(self, "mailbox", Vector3(18.0, 0, 0.9), -20, 1.0)
	for x in [3.0, 12.4, 19.6, end + 1.4, end + 7.5]:
		_lamp(Vector3(x, 0, 0.55))
	for x in [6.6, 8.6, 10.6, 16.6, end + 2.6, end + 4.6, end + 6.6]:
		House.put(self, "fence", Vector3(x, 0, -0.35))
	for p: Array in [[-6.4, -0.6, 1.2], [-8.0, 1.6, 1.4], [-7.2, 4.4, 1.0], [-3.2, -4.0, 1.3], [7.4, -5.0, 1.5], [11.8, -3.8, 1.15], [17.8, -5.4, 1.6], [20.6, -4.2, 1.1], [end + 3.8, -4.0, 1.3], [end + 7.0, -5.6, 1.6], [end + 10.6, -0.6, 1.3], [end + 12.0, 2.0, 1.5], [end + 11.0, 4.8, 1.1], [31.0, -8.0, 1.5], [44.0, -7.4, 1.4], [57.0, -8.2, 1.6], [3.2, -7.0, 1.6], [14.6, -7.5, 1.3]]:
		House.put(self, "pine", Vector3(p[0], -0.1, p[1]), p[0] * 47.0, p[2])
	for x in [5.4, 12.0, 18.6, end + 2.5, end + 8.0]:
		House.put(self, "candycane", Vector3(x, 0, 4.6), 0, 0.72)
		_mound(Vector3(x + 2.8, -0.12, 5.6), x * 31.0, 1.5)
	for i in 15:  # drifts against the house
		_mound(Vector3(house_x + 0.6 + i * (house_w - 1.2) / 14.0, -0.34, 2.15 + 0.25 * (i % 2)), i * 53.0, 0.8 + 0.12 * (i % 3))
	for x in [house_x - 2.1, house_x + house_w + 2.1]:
		_mound(Vector3(x, -0.05, 0.4), 0, 1.1)
	# Neighbours across the back
	var looks := [[Color("c98b5e"), Color("4d5f7a")], [Color("a9b88a"), Color("7a4a3c")], [Color("c7737a"), Color("4a6a63")], [Color("d8b56a"), Color("6b4a6e")], [Color("8f8fc0"), Color("8c4a48")]]
	for i in 6:
		var n := Node3D.new()
		n.position = Vector3(-18.0 + i * 19.5 + (i % 2) * 2.0, -0.2, -17.0 - (i % 2) * 5.0)
		add_child(n)
		var w: float = [11.0, 9.0, 12.0, 10.0, 11.0, 12.0][i]
		House.slab(n, Vector3(-0.25, 0, -4.0), Vector3(w + 0.25, 2.0 * House.D - 0.4, 1.04), Mats.textured("siding", looks[i % 5][0], 0.8))
		House.facade(n, w, looks[i % 5][0], Color("f3ead8"))
		House.roof(n, w, looks[i % 5][1], looks[i % 5][0], Color("f3ead8"))
		House.put(n, "chimney", Vector3(w - 2.4, House.roof_y(2.4, w) - 0.4, -0.6))
		_glow(Vector3(w * 0.5, 2.3, 3.4) + n.position, Color("ff9c48"), 1.5, 8.5)
		_smoke(n.position + Vector3(w - 2.4, House.roof_y(2.4, w) + 1.3, -0.6))
	for x in [3.6, 14.0, 24.0, 34.0]:
		walls.append(_glow(Vector3(house_x + x, 2.2, 3.2), Color("ffa04a"), 1.5, 6.5))
	House.put(self, "bench", Vector3(9.0, 0, 0.35), 0, 1.0)
	House.put(self, "sled", Vector3(16.9, 0, 4.9), 24, 1.1)
	House.put(self, "sled", Vector3(end + 3.5, 0, 0.7), -10, 1.1)
	for p: Array in [[4.4, 4.4, 1.1], [10.2, 4.5, 1.1], [13.6, 0.3, 1.0], [20.6, 4.2, 1.1], [end + 1.0, 4.2, 1.1], [end + 6.4, 4.4, 1.1]]:
		House.put(self, "lantern", Vector3(p[0], -0.02, p[1]), p[0] * 20.0, p[2])
		_glow(Vector3(p[0], 0.5, p[1] + 0.1), Color("ff9440"), 0.75, 2.6)
	front = Node3D.new()
	add_child(front)
	for i in 7:
		var x := house_x + 2.4 + i * (house_w - 4.8) / 6.0
		House.put(front, "lantern", Vector3(x, 0.02, 2.75), i * 31.0, 0.8)
		var l := _glow(Vector3(x, 0.45, 2.8), Color("ff9440"), 0.4, 2.2)
		l.reparent(front)
		walls.append(l)
	_forest()
	_lights(Vector3(3.0, 3.35, 0.9), Vector3(12.4, 3.35, 0.9), 0.75, 20)
	_lights(Vector3(12.4, 3.35, 0.9), Vector3(19.6, 3.35, 0.9), 0.6, 16)
	_lights(Vector3(end + 1.4, 3.35, 0.9), Vector3(end + 7.5, 3.35, 0.9), 0.5, 13)
	_snowfall()
	_footprints()

## Three rows of far-off firs along the hills, no more than shapes in the dark.
func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for row in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var z := [-31.0, -38.0, -46.0][row] as float
		var x := -62.0
		while x < 118.0:
			x += rng.randf_range(0.9, 2.6)
			var tall := rng.randf_range(3.2, 7.0)
			var y := _h(x, z) - 0.4
			for tier in 4:  # stacked skirts, each narrower than the last
				var a := tall * tier * 0.2
				var w := tall * (0.25 - tier * 0.052)
				for p in [Vector3(x - w, y + a, z), Vector3(x, y + a + tall * 0.42, z), Vector3(x + w, y + a, z)]:
					st.set_normal(Vector3.BACK)
					st.add_vertex(p)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = [Color("0b1430"), Color("121d42"), Color("1a2752")][row]
		m.disable_fog = true
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

## A sagging string of coloured bulbs.
func _lights(a: Vector3, b: Vector3, sag: float, n: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINE_STRIP)
	var bulbs: Array = [[], [], [], []]
	for i in n * 3 + 1:
		var k := float(i) / (n * 3)
		var p := a.lerp(b, k) - Vector3(0, sag * 4.0 * k * (1.0 - k), 0)
		st.add_vertex(p)
		if i % 3 == 1:
			bulbs[(i / 3) % 4].append(p - Vector3(0, 0.09, 0))
	var wire := MeshInstance3D.new()
	wire.mesh = st.commit()
	wire.material_override = Mats.plain(Color("16382a"), 0.9)
	add_child(wire)
	var ball := SphereMesh.new()
	ball.radius = 0.06
	ball.height = 0.17
	ball.radial_segments = 10
	ball.rings = 5
	for c in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ball
		mm.instance_count = bulbs[c].size()
		for i in bulbs[c].size():
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, bulbs[c][i]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Mats.plain([Color("ff4d42"), Color("ffd25a"), Color("53d67a"), Color("5ab8ff")][c], 0.4, 0.0, 3.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

## A heap of the same snow the ground is made of.
func _mound(at: Vector3, turn: float, size: float) -> void:
	var n := House.put(self, "mound", at, turn, size)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = Mats.textured("snow", SNOW, 0.92, true)
		mi.layers = House.OUTDOORS

func _smoke(at: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p := CPUParticles3D.new()
	p.mesh = Fx.dot_mesh()
	p.amount = 16
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.direction = Vector3(0.35, 1, 0)
	p.spread = 6.0
	p.gravity = Vector3(0.12, 0.05, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.75
	p.scale_amount_min = 1.1
	p.scale_amount_max = 1.7
	var c := Curve.new()
	c.add_point(Vector2(0, 0.3))
	c.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = c
	p.color = Color(0.72, 0.74, 0.92, 0.2)
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.75, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = g
	p.position = at
	add_child(p)

## 0 is moonlit street, 1 is firelit house.
func mood(indoor: float) -> void:
	env.ambient_light_color = Color("4a62b8").lerp(Color("a2706c"), indoor)
	env.ambient_light_energy = lerpf(0.42, 0.36, indoor)
	env.tonemap_exposure = lerpf(1.0, 1.08, indoor)
	moon.light_energy = lerpf(0.34, 0.0, indoor)
	moon.visible = indoor < 1.0  # its shadows are costly, and nobody indoors can see them
	for l in walls:
		l.light_energy = (1.5 if l.omni_range > 4.0 else 0.4) * lerpf(1.0, 0.0 if l.omni_range > 4.0 else 0.35, indoor)
		l.visible = l.light_energy > 0.01

func _glow(at: Vector3, c: Color, energy: float, far: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = c
	l.light_energy = energy
	l.omni_range = far
	add_child(l)
	return l

func _lamp(at: Vector3) -> void:
	House.put(self, "lamppost", at)
	_glow(at + Vector3(0, 3.15, 0.9), Color("ffa552"), 2.3, 7.0)

func _sky() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type sky;
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(vec3(0.045, 0.06, 0.17), vec3(0.007, 0.014, 0.055), smoothstep(0.0, 0.42, h));
	c = mix(c, vec3(0.13, 0.085, 0.17), exp(-h * 11.0) * 0.7);
	float band = sin(EYEDIR.x * 5.0 + sin(EYEDIR.x * 11.0) * 0.5) * 0.09 + 0.36;
	float a = exp(-pow((h - band) * 8.0, 2.0)) * (0.55 + 0.45 * sin(EYEDIR.x * 38.0 + TIME * 0.25));
	c += vec3(0.05, 0.30, 0.24) * a * 0.3;
	vec2 g = vec2(atan(EYEDIR.x, -EYEDIR.z), EYEDIR.y) * 62.0;
	vec2 id = floor(g);
	float r = hash(id);
	vec2 o = vec2(hash(id + 3.1), hash(id + 7.7)) * 0.6 + 0.2;
	float d = length(fract(g) - o);
	c += vec3(1.0, 0.95, 0.85) * step(0.86, r) * smoothstep(0.11 * r, 0.0, d) * (0.65 + 0.35 * sin(TIME * (1.0 + r * 3.0) + r * 60.0)) * smoothstep(0.04, 0.2, h) * 1.4;
	COLOR = c;
}
"""
	m.shader = sh
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("4a62b8")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.3
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color("1f2a58")
	env.fog_density = 0.013
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 28, 0)
	moon.light_color = Color("9db8ff")
	moon.light_energy = 0.34
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 60.0
	moon.shadow_blur = 1.6
	add_child(moon)
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 3.6
	sm.height = 7.2
	ball.mesh = sm
	var bm := Mats.plain(Color("ffeebf"), 1.0, 0.0, 1.35)
	bm.disable_fog = true
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = Color(1.5, 1.4, 1.12)
	ball.material_override = bm
	ball.position = Vector3(12, 22, -90)
	add_child(ball)

func _h(x: float, z: float) -> float:
	if x > _hole.x and x < _hole.y and z < 1.5 and z > -3.4:
		return -0.4  # nothing pokes up through the house floor
	var n := _noise.get_noise_2d(x * 3.0, z * 3.0)
	var back := smoothstep(-3.5, -9.0, z)
	var fore := smoothstep(3.6, 5.6, z)
	return n * (0.75 * back + 0.45 * fore) + back * 0.15 + smoothstep(-26.0, -44.0, z) * (7.0 + 5.0 * sin(x * 0.07) + 3.0 * sin(x * 0.17 + 1.0))

func _ground() -> void:
	_noise.seed = 5
	_noise.frequency = 0.04
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var x0 := -60
	var nx := 160
	var zs: Array[float] = []
	var z := 14.0
	while z > -60.0:
		zs.append(z)
		z -= 0.8 if z > -8.0 else 2.0
	for zi in zs.size():
		for i in nx + 1:
			st.add_vertex(Vector3(x0 + i, _h(x0 + i, zs[zi]) - 0.0, zs[zi]))
	for zi in zs.size() - 1:
		for i in nx:
			var a := zi * (nx + 1) + i
			for k in [a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2]:
				st.add_index(k)
	st.generate_normals()
	var g := MeshInstance3D.new()
	g.mesh = st.commit()
	g.material_override = Mats.textured("snow", SNOW, 0.92, true)
	g.layers = House.OUTDOORS  # lamps inside the house leave the snow alone
	add_child(g)

func _snowfall() -> void:
	if DisplayServer.get_name() == "headless":
		return
	snow = GPUParticles3D.new()
	snow.amount = 900
	snow.lifetime = 9.0
	snow.preprocess = 9.0
	snow.local_coords = false
	snow.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(18, 0.5, 12)
	m.direction = Vector3(0.2, -1, 0)
	m.spread = 12.0
	m.initial_velocity_min = 1.0
	m.initial_velocity_max = 1.9
	m.gravity = Vector3.ZERO
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.5
	m.turbulence_noise_scale = 3.0
	m.turbulence_influence_min = 0.02
	m.turbulence_influence_max = 0.06
	m.scale_min = 0.03
	m.scale_max = 0.1
	snow.process_material = m
	snow.draw_pass_1 = Fx.dot_mesh()
	add_child(snow)

func _footprints() -> void:
	_prints = MultiMesh.new()
	_prints.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.34)
	q.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/dot.png")
	m.albedo_color = Color(0.32, 0.42, 0.68, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	_prints.mesh = q
	_prints.instance_count = 240
	for i in 240:
		_prints.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -50, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _prints
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-20, -60, -10), Vector3(120, 80, 20))
	add_child(mi)

func footprint(x: float, z: float, facing: int) -> void:
	var side := 0.13 if _next % 2 == 0 else -0.13
	_prints.set_instance_transform(_next, Transform3D(Basis(Vector3.UP, PI * 0.5 * facing), Vector3(x, 0.012, z + side)))
	_next = (_next + 1) % 240
