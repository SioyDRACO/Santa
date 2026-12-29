extends Node3D
## A small stage for photographing toys. Run with -- <picture name> <view> <model> [model...]
var cam: Camera3D

static func world(parent: Node3D, soft := 1.0) -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1b2338")
	var img := Image.create(256, 128, false, Image.FORMAT_RGBF)
	for y in 128:
		for x in 256:
			var c := Color("26304a").lerp(Color("4a3a34"), y / 127.0) * 0.5
			for q: Array in [[60, 40, 16.0, Color(2.6, 1.7, 0.9)], [150, 30, 22.0, Color(1.7, 1.3, 0.9)], [215, 48, 12.0, Color(0.7, 0.9, 1.5)], [105, 70, 9.0, Color(2.0, 1.1, 0.5)]]:
				c += (q[3] as Color) * exp(-(pow(x - q[0], 2) + pow((y - q[1]) * 1.3, 2)) / (q[2] * q[2]))
			img.set_pixel(x, y, c)
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = ImageTexture.create_from_image(img)
	sky.sky_material = pm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8d9cc4")
	e.ambient_light_energy = 0.42 * soft
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_white = 6.0
	e.tonemap_exposure = 1.12
	e.ssao_enabled = true
	e.ssao_radius = 0.7
	e.ssao_intensity = 1.6
	e.ssil_enabled = true
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.1
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("1b2744")
	e.fog_depth_begin = 20.0
	e.fog_depth_end = 46.0
	e.fog_density = 0.9
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.05
	var w := WorldEnvironment.new()
	w.environment = e
	parent.add_child(w)

func _lamp(at: Vector3, c: String, power: float, reach: float, shade := true, size := 0.25) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(c)
	l.light_energy = power
	l.omni_range = reach
	l.shadow_enabled = shade
	l.light_size = size
	add_child(l)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	world(self)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().positional_shadow_atlas_size = 4096
	var floor_ := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(14, 0.1, 9)
	floor_.mesh = b
	floor_.position = Vector3(0, -0.05, 0)
	floor_.material_override = Toy.stuff("bare", Color("8a6a4e"), 0.6)
	add_child(floor_)
	var wall := MeshInstance3D.new()
	var b2 := BoxMesh.new()
	b2.size = Vector3(14, 5, 0.1)
	wall.mesh = b2
	wall.position = Vector3(0, 2.5, -1.8)
	wall.material_override = Toy.stuff("cloth", Color("2f5b5c"), 0.95)
	add_child(wall)
	_lamp(Vector3(-2.6, 2.6, 2.4), "ffc98a", 5.5, 9.0)
	_lamp(Vector3(2.8, 1.0, -0.9), "ff8f42", 3.0, 6.0)
	_lamp(Vector3(1.2, 3.6, 3.0), "bcd0ff", 1.3, 9.0, false)
	cam = Camera3D.new()
	add_child(cam)
	cam.make_current()
	var ids := a.slice(2)
	if a[1].begins_with("grid"):
		_grid(ids, int(a[1].trim_prefix("grid")))
		ids = PackedStringArray()
		wall.hide()
	var x := -(ids.size() - 1) * 0.6
	for id in ids:
		var bits: PackedStringArray = id.split(":")
		var n := Toy.model(bits[0])
		n.position.x = x
		x += 1.2
		add_child(n)
		pose(n, bits[0], bits[1] if bits.size() > 1 else "")
	match a[1]:
		"face":
			cam.fov = 28
			cam.position = Vector3(0.15, 1.35, 4.4)
			cam.look_at(Vector3(0, 0.95, 0))
		"close":
			cam.fov = 24
			cam.position = Vector3(0.35, 1.5, 3.0)
			cam.look_at(Vector3(0, 1.22, 0))
		"low":
			cam.fov = 24
			cam.position = Vector3(0.3, 0.95, 3.0)
			cam.look_at(Vector3(0, 0.78, 0))
		"turn":
			cam.fov = 28
			cam.position = Vector3(3.0, 1.9, -2.9)
			cam.look_at(Vector3(0, 0.95, 0))
			wall.hide()
		"game":
			cam.fov = 34
			cam.position = Vector3(0, 6.2, 7.8)
			cam.rotation_degrees.x = -38.5
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % a[0])
	get_tree().quit()

## Many things at once, in rows, seen the way the game sees them.
func _grid(ids: PackedStringArray, across: int) -> void:
	var step := 1.7
	var rows := ceili(ids.size() / float(across))
	for i in ids.size():
		var bits: PackedStringArray = ids[i].split(":")
		var n := Toy.model(bits[0])
		n.position = Vector3((i % across - (across - 1) / 2.0) * step, 0, (i / across - (rows - 1) / 2.0) * step * 1.15)
		n.rotation_degrees.y = float(bits[1]) if bits.size() > 1 and bits[1].is_valid_float() else 18.0
		if bits.size() > 2:
			n.scale = Vector3.ONE * float(bits[2])
		add_child(n)
		if bits[0] in ["mia", "leo", "nils", "yuki", "ada", "grandma"]:
			pose(n, bits[0], "awake" if bits.size() > 1 and bits[1] == "awake" else "")
	cam.fov = 30
	cam.rotation_degrees.x = -32
	var far := maxf(across * step * 0.95, rows * step * 1.5) * 1.35
	cam.position = Vector3(0, 0.45, 0) + cam.basis.z * far

func pose(n: Node3D, id: String, how: String) -> void:
	var p := Toy.parts(n)
	if id == "santa":
		p.ArmR.rotation = Vector3(-0.5, 0, 0.55)
		p.ArmL.rotation = Vector3(-0.35, 0, -0.5)
		p.ForeR.rotation = Vector3(-0.9, 0, 0)
		p.ForeL.rotation = Vector3(-0.6, 0, 0)
		n.rotation.y = 0.18
		if how == "yell":
			p.Jaw.rotation.x = -0.1
			p.Jaw.position += Vector3(0, -0.23, 0.08)
			p.Head.rotation.x = -0.25
			for q in ["BrowR", "BrowL"]:
				p[q].position.y += 0.05
			p.ArmR.rotation = Vector3(-0.3, 0, 1.5)
			p.ArmL.rotation = Vector3(-0.3, 0, -1.5)
	else:
		var awake := how == "awake"
		p.Open.visible = awake
		p.Shut.visible = not awake
		p.Grin.visible = awake
		p.Oh.visible = not awake
		n.rotation.y = -0.3
		if awake:
			p.ArmR.rotation = Vector3(0, 0, 2.5)
			p.ArmL.rotation = Vector3(0, 0, -2.5)
		else:
			p.ArmR.rotation.x = -1.45
			p.ArmL.rotation.x = -1.4
			p.Head.rotation = Vector3(-0.08, 0, 0.12)
