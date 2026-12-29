extends Node
## Plays the real game from the title to the third house with real key, mouse and gamepad events.
var g: Evening
var fails := 0

func _check(what: String, ok: bool) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok:
		fails += 1
		print("       mode %s scene '%s' board %s santa %s %s held %d hint '%s' kids %s" % [g.mode, g.shots.scene, g.board.open_, g.nick.state, g.nick.at.snappedf(0.1), g.held, g.hints.word, g.kids.map(func(k): return k.state)])

func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
	await get_tree().process_frame
	await get_tree().process_frame

func _tap(k: Key, s := 0.06) -> void:
	_key(k, true)
	await _wait(s)
	_key(k, false)
	await _wait(0.04)

func _mouse(at: Vector2, button: MouseButton, hold := 0.05) -> void:
	var big := Vector2(get_window().size) / get_viewport().get_visible_rect().size
	var m := InputEventMouseMotion.new()
	m.position = at * big
	m.global_position = m.position
	Input.parse_input_event(m)
	get_viewport().warp_mouse(at)
	await _wait(0.06)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.position = m.position
		e.global_position = m.position
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(hold)

func _until(ok: Callable, limit := 12.0) -> float:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < limit * 1000.0:
		if ok.call():
			return (Time.get_ticks_msec() - t) / 1000.0
		await get_tree().process_frame
	return -1.0

func _put(at: Vector2) -> void:
	g.nick.at = at
	g.nick.vel = Vector2.ZERO
	g.nick.go("free")
	await _wait(0.06)

func _quiet() -> void:
	for k in g.kids:
		k.at = k.nest
		k.go("doze")
		k.wait = 999.0

func _ready() -> void:
	if get_tree().current_scene == self:  # step outside, so that the real scene can take its place
		get_tree().root.add_child.call_deferred(get_script().new())
		return
	Settings.path = "user://test_settings.cfg"
	Evening.diary = "user://test_diary.txt"
	Evening.minds_focus = false
	get_tree().create_timer(80.0, true, false, true).timeout.connect(func():
		print("TIMED OUT in mode ", g.mode if g else "?", " scene ", g.shots.scene if g else "?")
		get_tree().quit(1))
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/sleepwalkers.tscn")
	await _wait(0.1)
	g = get_tree().current_scene as Evening
	_check("the title comes up and says what to press", await _until(func(): return g.shots.scene == "title" and g.hints.word == "Go in") >= 0.0)
	await _tap(KEY_SPACE)
	var t := await _until(func(): return g.mode == "play")
	_check("a key takes him down the chimney (%.1f s)" % t, t > 0.0)
	_quiet()
	await _wait(0.9)
	_check("the walking keys are shown at first", g.hints.legs > 0.5)
	for q: Array in [[KEY_D, Vector2.RIGHT], [KEY_A, Vector2.LEFT], [KEY_S, Vector2.DOWN], [KEY_W, Vector2.UP], [KEY_RIGHT, Vector2.RIGHT], [KEY_LEFT, Vector2.LEFT], [KEY_DOWN, Vector2.DOWN], [KEY_UP, Vector2.UP]]:
		await _put(Vector2(8.6, 3.2))
		await _tap(q[0], 0.28)
		_check("%s walks" % OS.get_keycode_string(q[0]), (g.nick.at - Vector2(8.6, 3.2)).dot(q[1]) > 0.7)
	await _wait(0.3)
	_check("and then the walking keys go away", g.hints.legs < 0.1)
	await _put(g.house.sack_at + Vector2(0.5, 0.95))
	await _wait(0.1)
	_check("the sack says what the key does", g.hints.word == "Take a present")
	await _tap(KEY_E)
	_check("E takes a present", g.held == 0)
	await _put(g.house.spots[0] + Vector2(-0.4, 0.4))
	await _tap(KEY_E)
	_check("E puts it down in its place", g.held == -1 and g.gifts[0].where == "tree")
	await _put(g.house.sack_at + Vector2(0.5, 0.95))
	await _mouse(Vector2(800, 700), MOUSE_BUTTON_LEFT)
	_check("the left mouse button does the same as E", g.held == 1)
	await _put(Vector2(8.6, 3.2))
	await _mouse(g.cam.unproject_position(Vector3(4.6, 0, 3.4)), MOUSE_BUTTON_RIGHT, 0.45)
	_check("holding the right button walks to the pointer", g.nick.at.x < 7.6)
	await _put(Vector2(8.6, 3.2))
	_key(KEY_A, true)
	await _wait(0.08)
	_key(KEY_SPACE, true)
	await _wait(0.12)
	_check("Space dives", g.nick.state == "dive")
	_key(KEY_SPACE, false)
	_key(KEY_A, false)
	_check("he gets up again quickly (%.1f s)" % await _until(func(): return g.nick.state == "free", 2.0), g.nick.state == "free")
	# the pause sign
	await _tap(KEY_ESCAPE)
	await _wait(0.7)
	var was := g.played
	await _wait(0.3)
	_check("Esc lets the sign down and everything waits", g.board.open_ and g.played == was)
	_check("the mouse arrow is there", Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	var loud := Sfx.music_volume
	await _tap(KEY_LEFT)
	_check("left turns the music down", Sfx.music_volume < loud)
	await _tap(KEY_RIGHT)
	await _mouse(g.cam.unproject_position((g.board.rows[4].label as Node3D).global_position) - Vector2(60, 0), MOUSE_BUTTON_LEFT)
	_check("clicking works on the sign", g.board.pick == 4 and Sfx.effects_volume < 1.0)
	await _mouse(g.cam.unproject_position((g.board.rows[4].label as Node3D).global_position) + Vector2(60, 0), MOUSE_BUTTON_LEFT)
	await _mouse(g.cam.unproject_position((g.board.rows[0].label as Node3D).global_position), MOUSE_BUTTON_LEFT)
	await _wait(0.7)
	_check("Keep going keeps going", not g.board.open_ and g.played > was)
	Evening.minds_focus = true
	g._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check("switching to another window pauses", g.board.open_)
	Evening.minds_focus = false
	await _wait(0.5)
	await _tap(KEY_ESCAPE)
	await _wait(0.6)
	_check("Esc closes it again", not g.board.open_)
	# somebody hugs him
	await _put(Vector2(8.6, 3.2))
	g.kids[0].at = Vector2(8.2, 3.3)
	g.wake_all(null)
	g.kids[0].go("chase")
	g._hug(g.kids[0])
	await _wait(0.3)
	_check("a hug says what to press", g.nick.state == "hug" and g.hints.word == "Shake!")
	for i in 5:
		await _tap(KEY_SPACE, 0.05)
	_check("pressing it shakes the child off", g.nick.state != "hug")
	_check("which costs him his hat", not g.nick.hat_on and g.kids[0].wears == ["hat"])
	_quiet()
	await _wait(0.2)
	g.kids[0].at = Vector2(9.4, 3.2)
	g.kids[0].go("drift")
	g.kids[0].push = Vector2.LEFT
	await _put(Vector2(8.6, 3.2))
	await _tap(KEY_D, 0.35)
	_check("bumping into the sleeping child gets it back", g.nick.hat_on)
	_quiet()
	# something hurts
	await _put(Vector2(7.6, 0.6) if g.house.window_at.distance_to(Vector2(7.6, 0.6)) > 1.0 else Vector2(8, 1))
	g.nick.ache()
	await _wait(0.2)
	_check("the arrow points at the window", g.goal.why == "window")
	await _put(g.house.window_at + Vector2(0, 1.5))
	await _tap(KEY_W, 0.25)
	_check("walking to the window lets it all out", g.shots.scene == "scream")
	t = await _until(func(): return g.mode == "play", 8.0)
	_check("and he is back afterwards (%.1f s)" % t, t > 0.0 and not g.nick.aching)
	# finishing
	_quiet()
	for i in g.gifts.size():
		if g.gifts[i].where != "tree":
			g.held = i
			g.gifts[i].where = "held"
			g.nick.carry(g.gifts[i].node, g.gifts[i].id)
			await _put(g.house.spots[i] + Vector2(-0.4, 0.4))
			await _tap(KEY_E)
	_check("everything is under the tree", g.done())
	await _put(g.house.hearth + Vector2(0, 0.3))
	await _wait(0.1)
	_check("the chimney says what the key does", g.hints.word == "Up the chimney")
	await _tap(KEY_E)
	_check("E leaves", g.shots.scene == "leave")
	t = await _until(func(): return g.number == 1 and g.mode == "play", 22.0)
	_check("the next house comes by itself (%.1f s)" % t, t > 0.0)
	_check("the play-test note was written", FileAccess.file_exists("user://test_diary.txt"))
	print("       ", FileAccess.get_file_as_string("user://test_diary.txt").strip_edges().split("\n")[-1])
	await _tap(KEY_ESCAPE)
	await _wait(0.5)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_RIGHT)
	await _tap(KEY_ESCAPE)
	t = await _until(func(): return g.number == 2 and g.mode == "play", 6.0)
	_check("the sign can jump to another house (%.1f s)" % t, t >= 0.0)
	_quiet()
	await _put(g.house.sack_at + Vector2(0.5, 1.0))
	var j := InputEventJoypadButton.new()
	j.button_index = JOY_BUTTON_A
	j.pressed = true
	Input.parse_input_event(j)
	await _wait(0.15)
	_check("a gamepad works too", g.held >= 0 and Kit.pad)
	DirAccess.remove_absolute("user://test_diary.txt")
	print("KEYS: ", "all fine" if fails == 0 else "%d WRONG" % fails)
	get_tree().quit(fails)
