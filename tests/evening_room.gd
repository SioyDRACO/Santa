extends Node3D
## The whole dolls' house, furnished, for judging the look. Run with -- <picture name> <view>
var cam: Camera3D

func put(id: String, x: float, z: float, turn := 0.0, y := 0.0, size := 1.0) -> Node3D:
	var n := Toy.model(id)
	n.position = Vector3(x, y, z)
	n.rotation_degrees.y = turn
	n.scale = Vector3.ONE * size
	add_child(n)
	return n

func lamp(at: Vector3, c: String, power: float, reach: float, shade := true, size := 0.12) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(c)
	l.light_energy = power
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.shadow_enabled = shade
	l.light_size = size
	l.shadow_bias = 0.04
	add_child(l)
	return l

func out(id: String, x: float, z: float, turn := 0.0, size := 1.0) -> void:
	var n := put(id, x, z, turn, -0.3, size)
	for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		q.layers = 2

func outside() -> void:
	out("snowfield", 6, 1)
	for q: Array in [["cottage_a", 4.4, -13.5, 12], ["cottage_b", 8.6, -15.0, -14], ["cottage_c", -5.0, -9.0, 38], ["cottage_a", 17.5, -8.5, -38], ["cottage_b", -11.0, -3.5, 62], ["cottage_c", 23.0, -3.0, -60],
			["pine", 5.0, -7.2, 0], ["pine", 7.6, -8.4, 40], ["pine", 6.4, -11.0, 80], ["pine", -2.4, -5.2, 10], ["pine", -3.4, -2.4, 70], ["pine", 14.4, -4.6, 30], ["pine", 15.6, -1.4, 50], ["pine", 1.5, -8.8, 0], ["pine", 11.4, -8.0, 0], ["pine", -4.6, 3.0, 0], ["pine", 16.8, 3.4, 0]]:
		out(q[0], q[1], q[2], q[3], 1.0 + 0.13 * fmod(q[1] * 7.3, 2.0))
	out("lamppost", 6.95, -6.0)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 42, 0)
	moon.light_color = Color("9db8ff")
	moon.light_energy = 0.5
	moon.light_cull_mask = 2
	moon.shadow_caster_mask = 2
	moon.shadow_enabled = true
	add_child(moon)
	for q: Vector3 in [Vector3(6.95, 1.7, -5.8), Vector3(4.4, 0.7, -11.8), Vector3(8.4, 0.7, -13.3), Vector3(-4.0, 0.7, -7.4), Vector3(16.4, 0.7, -7.0)]:
		var l := lamp(q, "ffb45c", 2.2, 5.0, false)
		l.light_cull_mask = 2
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 70:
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
		q.position = Vector3(r.randf_range(-16, 28), r.randf_range(0.2, 9.5), r.randf_range(-24, -16))
		add_child(q)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_MEDIUM, true)
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().positional_shadow_atlas_size = 4096
	preload("res://tests/evening_look.gd").world(self, 1.0)
	put("house", 0, 0)
	put("fireplace", 2.75, -2.62)
	put("flame", 2.75, -2.62, 0, 0.2)
	put("window", 6.1, -3.0, 0, 0.96)
	put("curtain", 4.92, -2.62, 0, 0.52)
	var c := put("curtain", 7.28, -2.62, 0, 0.52)
	c.scale.x = -1
	put("rug", 3.0, 0.1, 0)
	put("table", 3.0, 0.05, 20)
	put("sofa", 0.72, 0.15, 90)
	put("armchair", 5.2, 0.25, -62)
	put("bookcase", 8.55, -2.78)
	put("lamp", 0.62, -1.75)
	put("fir", 10.55, -1.55)
	var santa := put("santa", 6.5, 1.1, 24)
	var mia := put("mia", 8.4, 1.7, -40)
	put("rail", 6.1, -2.62, 0, 3.14)
	var leo := put("leo", 9.6, 2.9, -75)
	var pose: Script = preload("res://tests/evening_look.gd")
	var helper: Node3D = pose.new()
	helper.pose(santa, "santa", "")
	helper.pose(mia, "mia", "")
	helper.pose(leo, "leo", "")
	mia.rotation_degrees.y = -40
	leo.rotation_degrees.y = -75
	helper.free()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_color = Color("ffdcb4")
	sun.light_energy = 0.62
	sun.light_cull_mask = 1
	sun.shadow_caster_mask = 1
	sun.light_angular_distance = 3.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40
	add_child(sun)
	lamp(Vector3(2.75, 0.75, -1.95), "ff8a3a", 2.6, 7.5)
	lamp(Vector3(0.62, 1.62, -1.75), "ffc27a", 2.4, 6.0)
	lamp(Vector3(10.3, 1.6, -0.5), "ffce86", 1.6, 5.0, false)
	outside()
	var beam := SpotLight3D.new()  # the moon, coming in through the window
	beam.position = Vector3(9.2, 7.2, -9.5)
	add_child(beam)
	beam.look_at(Vector3(6.0, 0.6, -0.6))
	beam.spot_range = 20
	beam.spot_angle = 16
	beam.light_color = Color("a9c4ff")
	beam.light_energy = 14.0
	beam.spot_attenuation = 0.6
	beam.shadow_enabled = true
	beam.light_cull_mask = 1
	beam.shadow_caster_mask = 1
	cam = Camera3D.new()
	add_child(cam)
	cam.make_current()
	cam.fov = 30
	cam.position = Vector3(6.0, 9.62, 13.35)
	cam.rotation_degrees.x = -35.0
	var at := CameraAttributesPractical.new()
	at.dof_blur_far_enabled = true
	at.dof_blur_far_distance = 19.0
	at.dof_blur_far_transition = 7.0
	at.dof_blur_amount = 0.09
	if a[1] == "game":
		cam.attributes = at
	match a[1]:
		"near":
			cam.fov = 26
			cam.position = Vector3(6.6, 5.6, 9.6)
			cam.look_at(Vector3(6.6, 0.8, 0.8))
		"fire":
			cam.fov = 30
			cam.position = Vector3(5.2, 3.2, 5.6)
			cam.look_at(Vector3(2.4, 0.9, -1.4))
		"tree":
			cam.fov = 30
			cam.position = Vector3(8.0, 3.2, 5.6)
			cam.look_at(Vector3(9.6, 1.1, -1.4))
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % a[0])
	print("fps-ish ms ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
