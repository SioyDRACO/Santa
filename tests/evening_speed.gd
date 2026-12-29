extends Node
## Measures how fast the real game runs in full HD, house by house, quiet and in the middle of a chase.
var g: Evening

func _measure(what: String, secs: float) -> void:
	var times: Array[float] = []
	var gpu := 0.0
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await get_tree().process_frame
	var stop := Time.get_ticks_usec() + int(secs * 1e6)
	var last := Time.get_ticks_usec()
	while Time.get_ticks_usec() < stop:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var sum := 0.0
	for t in times:
		sum += t
	times.sort()
	print("speed %-26s %4d fps, slowest 1%% %5.1f ms, worst %5.1f ms, graphics card %4.1f ms, %d draws, %.2f M triangles" % [what, roundi(1000.0 * times.size() / sum), times[int(times.size() * 0.99)], times[-1], gpu / times.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Settings.path = "user://test_settings.cfg"
	Evening.puppet = true
	var words := OS.get_cmdline_user_args()
	if "first" in words:
		_first()
		return
	if "why" in words:
		Evening.first = 4
		if "msaa2" in words: get_viewport().msaa_3d = Viewport.MSAA_2X
		if "msaa0" in words: get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		if "smaa" in words: get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
		if "fxaa" in words: get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	g = Evening.new()
	add_child(g)
	if "why" in words:
		g.jump(4)
	await get_tree().create_timer(2.5).timeout
	if "why" in OS.get_cmdline_user_args():
		await _why()
		get_tree().quit()
		return
	if "full" in words:
		await _full()
		get_tree().quit()
		return
	print("speed window ", get_window().size, " on ", RenderingServer.get_video_adapter_name())
	await _measure("title", 2.5)
	for n: int in [0, 1, 2, 3, 4]:
		g.jump(n)
		await get_tree().create_timer(2.4).timeout
		await _measure("house %d" % (n + 1), 2.2)
		if n == 4:
			g.wake_all(null)
			await _measure("house %d, a chase" % (n + 1), 2.5)
	g.nick.ache()
	g.nick.go("free")
	g.shots.play("scream")
	await get_tree().create_timer(0.5).timeout
	await _measure("the scream", 3.0)
	get_tree().quit()

## One setting per run, given as words after "why": a fresh start each time, because swapping
## buffers while the game runs makes everything after it slow. Saves a picture too.
func _why() -> void:
	var set_ := OS.get_cmdline_user_args().slice(1)
	var env := g.shots.env
	var vp := get_viewport()
	var h := g.house
	if "ssil" in set_: env.ssil_enabled = false
	if "ssao" in set_: RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 50, 300)
	if "lod" in set_: vp.mesh_lod_threshold = 2.5
	if "one" in set_: h._sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	if "hard" in set_:
		for l: OmniLight3D in h.find_children("*", "OmniLight3D", true, false):
			l.light_size = 0.0
			l.shadow_blur = 1.6
	if "atlas" in set_: vp.positional_shadow_atlas_size = 2048
	await get_tree().create_timer(0.6).timeout
	await _measure(" ".join(set_), 1.4)
	vp.get_texture().get_image().save_png("res://shots/q_%s.png" % "_".join(set_))

## Does it stay fast when somebody switches to full screen and back?
func _full() -> void:
	g.jump(4)
	await get_tree().create_timer(2.4).timeout
	for on: bool in [false, true, false, true]:
		Settings.set_fullscreen(on)
		await get_tree().create_timer(1.6).timeout
		await _measure("%s %s" % ["full screen" if on else "window", get_window().size], 1.6)

## The very first start on somebody's computer, exactly as they would see it: no settings yet.
func _first() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	Evening.puppet = false
	Evening.minds_focus = false
	Evening.diary = "user://test_diary.txt"
	Settings.path = "user://no_settings_yet.cfg"
	g = Evening.new()
	add_child(g)
	await get_tree().create_timer(2.0).timeout
	print("speed first start: window mode %d (3 is full screen), size %s, picture at %.2f" % [DisplayServer.window_get_mode(), get_window().size, get_viewport().scaling_3d_scale])
	await _measure("title", 1.5)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_SPACE
	e.pressed = true
	Input.parse_input_event(e)
	while g.mode != "play":
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	await _measure("the first house", 3.0)
	print("speed sharpness %.2f" % g._sharp)
	DirAccess.remove_absolute("user://test_diary.txt")
	get_tree().quit()
