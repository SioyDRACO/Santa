class_name Fx
extends Node3D
## Puffs and stars, plus the list of comic words and speech bubbles for the screen layer to draw.

const WORD_COLORS := [Color("ffd24a"), Color("ff8a5c"), Color("8fe3ff"), Color("ffffff")]
const SPARKLE := 4  # a layer the newspaper camera does not see
static var _dot: Mesh
static var _star: Mesh
static var _bit: Mesh
var _live: Array[Dictionary] = []
var comics: Array[Dictionary] = []

static func dot_mesh() -> Mesh:
	if _dot == null:
		var q := QuadMesh.new()
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/dot.png")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		q.material = m
		_dot = q
	return _dot

static func star_mesh() -> Mesh:
	if _star == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in [1.0, -1.0]:
			for i in 10:
				var a := i * TAU / 10.0
				var b := (i + 1) * TAU / 10.0
				var ra := 1.0 if i % 2 == 0 else 0.48
				var rb := 0.48 if i % 2 == 0 else 1.0
				var pts := [Vector3(0, 0, 0.32 * side), Vector3(sin(a) * ra, cos(a) * ra, 0), Vector3(sin(b) * rb, cos(b) * rb, 0)]
				if side < 0.0:
					pts.reverse()
				for q in pts:
					st.add_vertex(q)
		st.generate_normals()
		st.set_material(Mats.plain(Color("ffd24a"), 0.4, 0.1, 0.9))
		_star = st.commit()
	return _star

func puff(at: Vector3, color := Color.WHITE, count := 14, speed := 2.5, size := 0.5, life := 0.6, gravity := 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p := CPUParticles3D.new()
	p.mesh = dot_mesh()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 85.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.gravity = Vector3(0, -gravity, 0)
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	p.color = color
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = g
	p.position = at
	add_child(p)
	p.emitting = true
	_live.append({node = p, t = life + 0.2, kind = "puff"})

func stars(at: Vector3, count := 7, speed := 5.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in count:
		var s := MeshInstance3D.new()
		s.mesh = star_mesh()
		s.layers = SPARKLE
		s.position = at
		s.scale = Vector3.ONE * randf_range(0.07, 0.15)
		add_child(s)
		var a := TAU * i / count + randf() * 0.5
		_live.append({node = s, t = 0.8, kind = "star", v = Vector3(cos(a), sin(a) + 0.5, randf_range(0.0, 0.6)) * speed * randf_range(0.6, 1.0)})

## Little round things flying off and bouncing once.
func bits(at: Vector3, colors: Array, count := 12, speed := 5.0, size := 0.1) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in count:
		var b := MeshInstance3D.new()
		b.mesh = _bit_mesh()
		b.material_override = Mats.plain(colors[i % colors.size()], 0.2)
		b.position = at + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.2, 0.2))
		b.scale = Vector3.ONE * size * randf_range(0.7, 1.2)
		add_child(b)
		var a := randf_range(0.15, PI - 0.15)
		_live.append({node = b, t = randf_range(1.0, 1.5), kind = "bit", floor = at.y - 0.12, v = Vector3(cos(a), sin(a), randf_range(-0.2, 0.35)) * speed * randf_range(0.5, 1.0)})

static func _bit_mesh() -> Mesh:
	if _bit == null:
		var m := SphereMesh.new()
		m.radial_segments = 14
		m.rings = 7
		m.radius = 1.0
		m.height = 2.0
		_bit = m
	return _bit

## A big hand-lettered word. The screen layer draws these, so they stay crisp.
func word(text: String, at: Vector3, color := Color.TRANSPARENT, size := 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	comics.append({kind = "word", text = text, at = at, color = color if color.a > 0.0 else WORD_COLORS.pick_random(), size = size, t = 0.0, life = 1.0, tilt = randf_range(-0.14, 0.14), seed = randi() % 99, follow = null})

## A speech bubble. style: say, dream (asleep), cat. With follow, at is an offset from that node.
func say(text: String, at: Vector3, style := "say", life := 2.4, follow: Node3D = null) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for c: Dictionary in comics.duplicate():  # nobody talks over themselves
		if c.kind != "word" and c.follow == follow and follow != null:
			comics.erase(c)
	comics.append({kind = style, text = text, at = at, t = 0.0, life = life, follow = follow, size = 1.0})

func step(dt: float) -> void:
	for c: Dictionary in comics.duplicate():
		c.t += dt
		if c.kind == "word":
			c.at.y += dt * 0.6
		if c.t > c.life:
			comics.erase(c)
	for e: Dictionary in _live.duplicate():
		e.t -= dt
		var n: Node3D = e.node
		if e.t <= 0.0:
			n.queue_free()
			_live.erase(e)
			continue
		match e.kind:
			"bit":
				e.v.y -= 17.0 * dt
				n.position += e.v * dt
				if n.position.y < e.floor and e.v.y < 0.0:
					n.position.y = e.floor
					e.v = Vector3(e.v.x * 0.6, -e.v.y * 0.45, e.v.z * 0.6)
				if e.t < 0.25:
					n.scale *= 1.0 - minf(1.0, dt * 8.0)
			"star":
				e.v.y -= 11.0 * dt
				n.position += e.v * dt
				n.rotate_z(dt * 7.0)
				if e.t < 0.25:
					n.scale *= 1.0 - dt * 7.0
