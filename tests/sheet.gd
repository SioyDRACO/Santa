extends Node3D
## Renders every model in a grid, to check them by eye. Pass names after -- to see only those.

func _ready() -> void:
	var names: Array = Array(OS.get_cmdline_user_args())
	var out := "sheet"
	for a: String in names.duplicate():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
			names.erase(a)
	if names.is_empty():
		for f in DirAccess.get_files_at("res://assets/models"):
			if f.ends_with(".glb"):
				names.append(f.get_basename())
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("41597c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9bfe6")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_color = Color("ffe3bd")
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)
	var cols := ceili(sqrt(names.size() * 1.6))
	var rows := ceili(float(names.size()) / cols)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows * 1.12
	cam.position = Vector3((cols - 1) * 0.5 * 1.1, -(rows - 1) * 0.5 * 1.12, 20)
	add_child(cam)
	for i in names.size():
		var m := Mats.model(names[i])
		var box := AABB()
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = mi.transform * mi.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		var holder := Node3D.new()
		holder.position = Vector3(i % cols * 1.1, -(i / cols) * 1.12, 0)
		holder.rotation_degrees = Vector3(14, -28, 0)
		holder.scale = Vector3.ONE * 0.86 / box.size[box.get_longest_axis_index()]
		m.position = -box.get_center()
		holder.add_child(m)
		add_child(holder)
		var l := Label3D.new()
		l.text = names[i]
		l.pixel_size = 0.0022
		l.position = Vector3(i % cols * 1.1, -(i / cols) * 1.12 - 0.52, 3)
		add_child(l)
	for k in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % out)
	get_tree().quit()
