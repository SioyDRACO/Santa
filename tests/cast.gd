extends Node3D
## The cast up close in different poses, to check for gaps and holes. -- santa | kids | pets

var _cam: Camera3D
func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("6b5a52")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9b7a8")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -30, 0)
	sun.light_color = Color("ffe3bd")
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_cam)
	var what: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "santa"
	await call("_" + what)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/cast_%s.png" % what)
	get_tree().quit()

func _frame(w: float, h: float, size: float) -> void:
	_cam.size = size
	_cam.position = Vector3(w * 0.5, h * 0.5, 20)

func _santa() -> void:
	var i := 0
	for p: Array in [["idle", 0.0], ["idle", 0.8], ["idle", -2.6], ["run", 1.05], ["run2", 1.05], ["air", 1.05], ["hurt", 0.0], ["cast", 0.0], ["boxers", 0.5], ["wave", 0.0]]:
		var s := Santa.new()
		add_child(s)
		s.lane = 0.0
		s.at = Vector2(i % 5 * 2.6, 2.9 - i / 5 * 2.75)
		s.position = Vector3(s.at.x, s.at.y, 0)
		s.grounded = p[0] != "air" and p[0] != "hurt"
		match p[0]:
			"run", "run2":
				s.vel.x = 6.8
				s._phase = PI * (0.5 if p[0] == "run" else 1.5)
			"air": s.vel.y = -4.0
			"hurt": s.mode = "hurt"
			"cast": s.pose = "cast"
			"boxers": s.wear("boxers")
			"wave": s._idle = 9.0
		s.animate(0.0001)
		s.rotation.y = p[1]
		i += 1
	_frame(10.4, 5.0, 6.0)

func _kids() -> void:
	var i := 0
	for p: Array in [["Mia", "awake", 0.4], ["Leo", "run", 0.8], ["Sam", "smug", 0.0], ["Mia", "sleepwalk", 0.7], ["Leo", "asleep", 0.0], ["Sam", "hug", 0.6], ["Mia", "awake", -2.6], ["Leo", "awake", -2.4]]:
		var k := Kid.new().setup(p[0])
		add_child(k)
		k.position = Vector3(i % 4 * 2.0, 1.9 - i / 4 * 1.9, 0)
		k.lie = "sit"
		k.set_mood(p[1])
		k._t = 0.4
		k.step(1.0)
		k.get_child(0).rotation.y = p[2]
		i += 1
	_frame(6.0, 3.2, 4.0)

func _pets() -> void:
	var i := 0
	for p: Array in [["cat", 0.0], ["cat", 0.9], ["puppy", 0.5], ["reindeer", 0.9], ["snowman", 0.3], ["penguin", 0.3], ["vacuum", 0.6], ["glove", 0.9]]:
		var m := Mats.model(p[0])
		add_child(m)
		var top := 0.0
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (mi.transform * mi.get_aabb()).end.y)
		m.scale = Vector3.ONE * 1.6 / maxf(0.6, top)
		m.position = Vector3(i % 4 * 2.3, 2.1 - i / 4 * 2.1, 0)
		m.rotation.y = p[1]
		i += 1
	_frame(6.9, 3.8, 4.4)
