extends Node
## Makes the picture shown while the game starts, and Santa's portrait for the app icon (art_source/build_icon.py frames it).
const Main := preload("res://scripts/main.gd")

func _ready() -> void:
	get_window().size = Vector2i(1600, 900)
	var f := Main.Fade.new()
	f.dark = 1.0
	f.words = 1.0
	f.text = Main.WAIT
	add_child(Kit.full(f))
	await _shoot(get_viewport(), "res://assets/icons/start.png")
	f.free()
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8a6b4")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.08
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 0.3
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for q: Array in [[Vector3(-34, -36, 0), "ffd9a6", 1.15, true], [Vector3(-20, 150, 0), "8fb0ff", 1.5, false], [Vector3(-8, 62, 0), "ff9d55", 0.7, false]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_color = Color(q[1] as String)
		l.light_energy = q[2]
		l.shadow_enabled = q[3]
		vp.add_child(l)
	var s := Toy.model("santa")
	vp.add_child(s)
	s.rotation.y = 0.30
	var p := Toy.parts(s)
	(p.Head as Node3D).rotation = Vector3(-0.04, 0.0, 0.05)
	(p.HatTip as Node3D).rotation.z = -0.12
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.62
	cam.position = Vector3(0.03, 1.36, 8)
	vp.add_child(cam)
	await _shoot(vp, "res://shots/_face.png")
	get_tree().quit()

func _shoot(vp: Viewport, path: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)
