extends "res://tests/shots.gd"
## Measures speed in the heaviest views with vsync off. Run it on its own. size=1920x1080 changes the window.
func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("size="):
			var q := a.trim_prefix("size=").split("x")
			get_window().size = Vector2i(int(q[0]), int(q[1]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var home := Fireside.new()
	add_child(home)
	await _time("fireside")
	home.queue_free()
	lv = Level.new()
	add_child(lv)
	lv.build(false)
	lv.auto = func(_l): return {x = 0.0, jump = false, hold = false, down = false}
	lv.thief.tame()
	lv.santa.place(Vector2(13, 0))
	await _time("street")
	lv.set_process(false)
	await _enter()
	lv.set_process(true)
	for q: Array in [["living room", 9.0, 0.0], ["kitchen", 26.5, 0.0], ["upstairs", 18.0, 4.6]]:
		_put(q[1], q[2])
		lv.santa.safe = 99.0
		await _time(q[0])
	get_tree().quit()

func _time(what: String) -> void:
	await get_tree().create_timer(1.2).timeout
	var all: Array[float] = []
	var t0 := Time.get_ticks_usec()
	var last := t0
	while Time.get_ticks_usec() - t0 < 3000000:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		all.append((now - last) / 1000.0)
		last = now
	all.sort()
	print("PERF %-12s %4.0f fps, slowest 1%% %.1f ms, worst %.1f ms, %d draw calls, %d thousand triangles" % [what, all.size() / 3.0, all[int(all.size() * 0.99)], all[-1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
