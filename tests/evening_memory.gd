extends Node
## How much of the graphics card's memory the real game takes, and for what.
func _mb(what: RenderingServer.RenderingInfo) -> int:
	return RenderingServer.get_rendering_info(what) / 1048576

func _say(what: String) -> void:
	print("memory %-24s all %4d MB, textures %4d MB, meshes %4d MB" % [what, _mb(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), _mb(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), _mb(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)])

func _ready() -> void:
	Settings.path = "user://test_settings.cfg"
	Evening.puppet = true
	await get_tree().create_timer(0.3).timeout
	_say("empty window")
	var g := Evening.new()
	add_child(g)
	await get_tree().create_timer(1.5).timeout
	_say("title")
	for n: int in [0, 4]:
		g.jump(n)
		await get_tree().create_timer(2.0).timeout
		_say("house %d" % (n + 1))
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X
	await get_tree().create_timer(0.6).timeout
	_say("msaa 2x")
	vp.msaa_3d = Viewport.MSAA_DISABLED
	await get_tree().create_timer(0.6).timeout
	_say("no msaa")
	var seen := {}
	var rows := []
	for f in DirAccess.get_files_at("res://assets/toys"):
		if f.ends_with(".import"):
			continue
		var r := load("res://assets/toys/" + f)
		if r is Texture2D and not seen.has(f):
			seen[f] = true
			var im: Image = r.get_image()
			rows.append([im.get_data_size() / 1048576.0, f, im.get_width(), im.get_height(), im.get_format()])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for q: Array in rows.slice(0, 16):
		print("memory   %6.1f MB  %s %dx%d format %d" % [q[0], q[1], q[2], q[3], q[4]])
	get_tree().quit()
