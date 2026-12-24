extends "res://tests/night_bot.gd"
## Speed of the sleepwalker test with vsync off, while a pretend player plays. Run it on its own. size=1920x1080 changes the window.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("size="):
			var q := a.trim_prefix("size=").split("x")
			get_window().size = Vector2i(int(q[0]), int(q[1]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_k = KINDS.middling
	n = load("res://scenes/sleepwalkers.tscn").instantiate()
	n.auto = func(_n): return _think(get_process_delta_time())
	add_child(n)
	seed(5)
	n.begin(2)
	await get_tree().create_timer(1.5).timeout
	await _time("playing")
	n.santa.brewing = true
	n.santa.brew = 0.5
	n.santa.to("walk")
	n.state = "work"
	n.santa.put(Parlour.WINDOW)
	while n.state != "scream":
		await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	await _time("screaming", 1.6)
	get_tree().quit()

func _time(what: String, long := 9.0) -> void:
	var all: Array[float] = []
	var t0 := Time.get_ticks_usec()
	var last := t0
	while Time.get_ticks_usec() - t0 < long * 1000000:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		all.append((now - last) / 1000.0)
		last = now
	all.sort()
	print("PERF %-10s %4.0f fps, slowest 1%% %.1f ms, worst %.1f ms, %d draw calls, %d thousand triangles" % [what, all.size() / long, all[int(all.size() * 0.99)], all[-1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
