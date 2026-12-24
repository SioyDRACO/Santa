extends Node
## Plays the sleepwalker test with real key, mouse and menu events, in the real scene.
var _fails := 0
var n: Night

func _check(what: String, ok: bool) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok:
		_fails += 1
		print("       state %s paused %s santa %s %s held '%s' offer '%s' kids %s why '%s'" % [n.state, n.hud.paused, n.santa.doing, n.santa.p.snappedf(0.1), n.held, n.offer.get("text", ""), n.kids.map(func(k): return k.doing), n.note.why])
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
func _tap(k: Key, s := 0.07) -> void:
	_key(k, true)
	await _wait(s)
	_key(k, false)
	await _wait(0.05)
func _scale() -> Vector2:
	return Vector2(get_window().size) / get_viewport().get_visible_rect().size
func _click(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at * _scale()
	m.global_position = m.position
	Input.parse_input_event(m)
	await _wait(0.06)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = m.position
		e.global_position = m.position
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.05)
func _until(ok: Callable, limit := 12.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < limit * 1000.0:
		if ok.call():
			return true
		await get_tree().process_frame
	return false

func _quiet() -> void:  # keep the kids in their seats for a moment
	n._rise = [INF, INF]
	for i in 2:
		var q: Array = [[Vector3(5.15, 0.5, 2.62), Vector2(4.75, 1.72), Vector2.UP], [Vector3(2.53, 0.5, 1.63), Vector2(3.52, 1.88), Vector2(0.97, 0.24)]][i]
		n.kids[i].sit_at(q[0], q[1], q[2])

func _ready() -> void:
	if get_tree().current_scene == self:  # step outside the scene, so it can be swapped for the real one
		get_tree().root.add_child.call_deferred(get_script().new())
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.path = "user://test_settings.cfg"
	get_tree().create_timer(75.0, true, false, true).timeout.connect(func():
		print("NIGHT INPUT TEST timed out in state ", n.state if n else "none")
		get_tree().quit(1))
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/sleepwalkers.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	n = get_tree().current_scene as Night
	_check("the scene starts", n != null)
	n.hud.stay = true
	_check("he lands", await _until(func(): return n.state == "work"))
	_quiet()
	_check("the mouse arrow is hidden while playing", Input.mouse_mode == Input.MOUSE_MODE_HIDDEN)
	for q: Array in [[KEY_D, Vector2.RIGHT], [KEY_A, Vector2.LEFT], [KEY_S, Vector2.DOWN], [KEY_W, Vector2.UP], [KEY_RIGHT, Vector2.RIGHT], [KEY_LEFT, Vector2.LEFT], [KEY_DOWN, Vector2.DOWN], [KEY_UP, Vector2.UP]]:
		n.santa.put(Vector2(8.2, 2.6))
		await _tap(q[0], 0.3)
		_check("%s walks" % OS.get_keycode_string(q[0]), (n.santa.p - Vector2(8.2, 2.6)).dot(q[1]) > 0.6)
	n.santa.put(Night.HEAP + Vector2(-0.3, 0.8))
	await _wait(0.1)
	await _tap(KEY_E)
	_check("E takes a present", n.held != "")
	var q: Dictionary = n.spots[0]
	n.santa.put(q.at + Vector2(-0.6, 0.1))
	await _wait(0.1)
	await _tap(KEY_E)
	_check("E puts it down", n.held == "" and n.placed == 1 and q.done)
	n.santa.put(Night.HEAP + Vector2(-0.3, 0.8))
	await _wait(0.1)
	await _tap(KEY_E)
	n.santa.put(Vector2(8.4, 3.0))
	await _wait(0.05)
	await _click(n._cam.unproject_position(Vector3(6.9, 0, 2.2)))
	_check("clicking throws the present he holds", n.held == "" and n.loose.size() == 2)
	await _wait(0.8)
	var e: Dictionary = n.loose.filter(func(x): return x.what != "teddy")[0]
	n.santa.put(n.room.push(e.p + Vector2(0.5, 0.2), Saver.R))
	await _wait(0.1)
	await _tap(KEY_E)
	_check("E picks it up again", n.held != "" and n.loose.size() == 1)
	_key(KEY_A, true)
	await _wait(0.1)
	await _tap(KEY_SPACE, 0.03)
	_check("Space dives", n.santa.doing in ["dive", "belly"])
	_check("a dive lets go of the present", n.held == "")
	_key(KEY_A, false)
	await _until(func(): return n.santa.able())
	n.santa.put(Vector2(8.4, 2.4))
	var glove: Snare = n.snares.filter(func(s): return s.kind == "glove")[0]
	await _click(n._cam.unproject_position(glove.target()) + Vector2(14, -10))
	_check("clicking near a trap throws snow at it", n.note.snow == 1)
	_check("and sets it off", await _until(func(): return glove.rest > 0.0, 1.5))
	await _until(func(): return glove.ready_() and glove.state == "idle", 6.0)
	n.santa.brewing = false
	n.santa.brew = 0.0
	n.santa.put(Vector2(10.4, 3.05))
	await _wait(0.1)
	_key(KEY_E, true)
	await _wait(0.3)
	_check("holding E takes a moment", not glove.off and n.using > 0.2)
	await _wait(0.65)
	_key(KEY_E, false)
	_check("then the trap is off", glove.off)
	await _tap(KEY_ESCAPE)
	_check("Esc pauses", n.hud.paused and get_tree().paused)
	_check("the mouse arrow is back", Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
	await _wait(0.4)
	await _click(n.hud.menu.spot(0))
	_check("clicking Carry on carries on", not n.hud.paused and not get_tree().paused)
	await _wait(0.6)
	await _tap(KEY_ESCAPE)
	await _wait(0.5)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await _wait(0.5)
	_check("Options opens with the keyboard", n.hud.menu != null and n.hud.menu.heading == "Options")
	await _tap(KEY_ESCAPE)
	await _wait(0.4)
	if n.hud.paused:
		await _tap(KEY_ESCAPE)
		await _wait(0.3)
	_check("Esc comes all the way back", not n.hud.paused)
	await _wait(0.5)
	n.hud.stay = false
	n.hud._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check("switching to another window pauses", n.hud.paused)
	n.hud.stay = true
	n.hud.resume()
	await _wait(0.5)
	# hurt, and holding it in
	n.santa.put(Vector2(4.2, 0.2))
	n._hurt(n.snares.filter(func(s): return s.kind == "toast")[0], Vector2.RIGHT)
	_check("a hit makes him hold it in", n.santa.brewing)
	await _until(func(): return n.santa.able())
	n.santa.put(Parlour.WINDOW + Vector2(0.3, 1.3))
	_key(KEY_W, true)
	_check("walking to the window lets it out", await _until(func(): return n.state == "scream", 3.0))
	_key(KEY_W, false)
	_check("and then back to work", await _until(func(): return n.state == "work" and not n.santa.brewing, 5.0))
	# finish the night
	for s in n.spots:
		if not s.done:
			n._settle(s, "box")
	n.santa.put(Parlour.HEARTH + Vector2(0, 0.3))
	await _wait(0.1)
	await _tap(KEY_E)
	_check("E at the chimney leaves", n.state == "leave")
	_check("the night ends", await _until(func(): return n.state == "over" and n.hud.menu != null, 6.0))
	await _wait(1.2)
	_check("Enter goes on to night 2", n.result.kind == "clean")
	await _tap(KEY_ENTER)
	_check("night 2 starts", await _until(func(): return n.level == 2 and n.state == "work", 6.0))
	# awake
	n.santa.put(Vector2(9.0, 3.0))
	n._rise = [0.0, 0.0]
	await _wait(1.5)
	n.note.why = "burst"
	n.wake()
	_check("somebody grabs him", await _until(func(): return n.kids.any(func(k): return k.doing == "cling"), 6.0))
	await _tap(KEY_SPACE, 0.03)
	_check("Space shakes them off", not n.kids.any(func(k): return k.doing == "cling"))
	_check("standing still gets him caught", await _until(func(): return n.state == "over" and n.hud.menu != null, 10.0) and n.result.kind == "caught")
	await _wait(1.0)
	await _click(n.hud.menu.spot(0))
	_check("clicking Try again starts night 1", await _until(func(): return n.level == 1 and n.state == "work", 6.0))
	print("NIGHT INPUT TEST: %d failures" % _fails)
	get_tree().quit(_fails)
