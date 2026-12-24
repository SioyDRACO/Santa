extends Node
## Drives the real game with key, mouse and wheel events, the way a player would.
## Parts, which can run side by side: menu, street, house, endings.

var _fails := 0
var _main: Node
var _part := ""

func _check(what: String, ok: bool) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok:
		_fails += 1

func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

## Waits this long, and never less than two frames.
func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
	await get_tree().process_frame
	await get_tree().process_frame

func _tap(k: Key, s := 0.07) -> void:
	_key(k, true)
	await _wait(s)
	_key(k, false)
	await _wait(0.05)

## Positions are on the game's own 1600 by 900 page.
func _scale() -> Vector2:
	return Vector2(get_window().size) / get_viewport().get_visible_rect().size

func _move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at * _scale()
	e.global_position = e.position
	Input.parse_input_event(e)

func _button(at: Vector2, down: bool, which := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.position = at * _scale()
	e.global_position = e.position
	e.pressed = down
	Input.parse_input_event(e)

func _click(at: Vector2) -> void:
	_move(at)
	await _wait(0.06)
	_button(at, true)
	await _wait(0.06)
	_button(at, false)
	await _wait(0.06)

func _lv() -> Level:
	return _main.level

func _until(ok: Callable, limit := 15.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < limit * 1000.0:
		if ok.call():
			return true
		await get_tree().process_frame
	return false

func _playing() -> bool:
	return _lv() != null and not _main._busy and _main._fade.dark < 0.3

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.path = "user://test_settings.cfg"
	_part = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "menu"
	get_tree().create_timer(50.0, true, false, true).timeout.connect(func():
		print("INPUT TEST ", _part, " timed out in state ", _lv().state if _lv() else "home")
		get_tree().quit(1))
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(0.05 if _part == "keen" else 0.5)
	await call("_" + _part)
	print("INPUT TEST ", _part, " failures: ", _fails)
	get_tree().paused = false
	get_tree().quit(1 if _fails else 0)

func _menu() -> void:
	var home: Fireside = _main.home
	_check("starts by the fire", home != null and _lv() == null)
	await _wait(0.6)
	_move((home._socks[1].rect as Rect2).get_center())
	await _wait(0.2)
	_check("the mouse picks a stocking", home.at == 1)
	await _click((home._socks[1].rect as Rect2).get_center())
	_check("clicking it opens options", home._menu != null)
	await _wait(0.5)
	var m := home._menu
	await _click(m.spot(0) + Vector2(250.0 + 60.0, 0))
	_check("the music slider follows the mouse", absf(Sfx.music_volume - 0.3) < 0.03)
	await _tap(KEY_D)
	_check("a key nudges it", absf(Sfx.music_volume - 0.4) < 0.03)
	for i in 3:
		await _tap(KEY_S)
	await _tap(KEY_ENTER)
	_check("camera shake switches off", not Settings.shake)
	await _tap(KEY_ESCAPE)
	await _wait(0.5)
	_check("escape closes options", home._menu == null and not is_instance_valid(m))
	Sfx.music_volume = 0.7
	Settings.shake = true
	Settings.load_all()
	_check("choices are kept", absf(Sfx.music_volume - 0.4) < 0.03 and not Settings.shake)
	Settings.shake = true
	await _tap(KEY_LEFT)
	_check("arrow keys pick too", home.at == 0)
	await _tap(KEY_ENTER)
	_check("play leaves the fire", home.busy)
	_check("the street arrives", await _until(func(): return _playing() and _lv().state == "street"))
	_check("the evening starts at the sleigh", _lv().santa.at.x < 4.0 and _main.home == null)

func _street() -> void:
	_main.change("play")
	await _until(_playing)
	var lv := _lv()
	var x := lv.santa.at.x
	_key(KEY_D, true)
	_check("D runs right", await _until(func(): return lv.santa.at.x > x + 1.0, 2.0))
	_key(KEY_D, false)
	await _wait(0.25)
	x = lv.santa.at.x
	_key(KEY_LEFT, true)
	_check("left arrow runs left", await _until(func(): return lv.santa.at.x < x - 0.4, 2.0))
	_key(KEY_LEFT, false)
	await _wait(0.2)
	_key(KEY_SPACE, true)
	_check("space jumps", await _until(func(): return lv.santa.at.y > 0.7, 1.0))
	_key(KEY_SPACE, false)
	await _wait(0.7)
	# A snowball at the mouse.
	var at := lv._cam.unproject_position(lv.santa.position + Vector3(4.0, 2.0, 0.4))
	_move(at)
	await _wait(0.05)
	_button(at, true)
	await _wait(0.25)
	_check("holding the button aims at the mouse", lv.hands.aiming and absf(lv.hands.aim.x - lv.santa.at.x - 4.0) < 0.6)
	_button(at, false)
	await _wait(0.1)
	_check("letting go throws", lv.hands.thrown == 1 and lv.hands.shots.size() == 1)
	# The thief, hat and all.
	lv.santa.place(Vector2(9.2, 0.0))
	_check("the snowman takes the hat", await _until(func(): return not lv.santa.hat_on, 4.0))
	await _wait(0.5)
	var got := false
	for i in 14:
		var h := lv.thief.hat_at()
		_move(lv._cam.unproject_position(Vector3(h.x, h.y + 1.7, Street.LANE)))
		await _wait(0.05)
		got = got or lv.lock
		_button(at, true)
		await _wait(0.1)
		h = lv.thief.hat_at()
		_button(lv._cam.unproject_position(Vector3(h.x, h.y + 1.7, Street.LANE)), false)
		await _wait(0.42)
		if lv.thief.state == "lost":
			break
		lv.santa.place(Vector2(clampf(lv.thief.hat_at().x - 3.0, 4.0, 15.0), 0.0))
	_check("the aim finds the thief", got)
	_check("two snowballs knock the hat off him", lv.thief.state == "lost")
	await _wait(0.5)
	var go := KEY_D if lv.thief.hat_at().x > lv.santa.at.x else KEY_A
	_key(go, true)
	_check("walking over it puts it back on", await _until(func(): return lv.santa.hat_on, 4.0))
	_key(go, false)
	# Pausing.
	await _tap(KEY_ESCAPE)
	await _wait(0.4)
	_check("escape pauses", get_tree().paused and lv.hud.menu != null)
	await _tap(KEY_S)
	await _tap(KEY_ENTER)
	await _wait(0.2)
	_check("options open from pause", lv.hud.menu.heading == "Options")
	await _tap(KEY_ESCAPE)
	await _wait(0.1)
	_check("escape goes back one page", lv.hud.menu.heading == "Paused" and get_tree().paused)
	var n := lv.hands.thrown
	await _click(lv.hud.menu.spot(0))
	await _wait(0.4)
	_check("carry on resumes", not get_tree().paused and lv.hud.menu == null)
	_check("that click does not throw anything", lv.hands.thrown == n and not lv.hands.aiming)

func _house() -> void:
	_main.change("quick")
	await _until(_playing)
	var lv := _lv()
	_check("a retry starts by the penguin", lv.santa.at.x > 15.0 and lv.santa.hat_on)
	lv.santa.place(Vector2(Level.CHIMNEY, lv.house.chimney_top() + 0.05))
	_check("he gets stuck in the chimney", await _until(func(): return not lv.ask.is_empty() and lv.ask.text == "Wriggle"))
	for i in 2:
		await _tap(KEY_SPACE)
	_check("space wriggles him free", await _until(func(): return lv.ask.is_empty(), 1.0))
	_check("the spell waits for him", await _until(func(): return not lv.ask.is_empty() and lv.ask.text == "Ho"))
	for i in 3:
		await _tap(KEY_SPACE)
	_check("three presses cast it", await _until(func(): return lv.state == "deliver"))
	await _tap(KEY_Q)
	_check("Q takes out a present", lv.hands.held == "guitar")
	_button(Vector2(800, 450), true, MOUSE_BUTTON_WHEEL_DOWN)
	await _wait(0.1)
	_check("the wheel swaps it", lv.hands.held == "dino")
	_button(Vector2(800, 450), true, MOUSE_BUTTON_WHEEL_UP)
	await _wait(0.1)
	_check("and swaps it back", lv.hands.held == "guitar")
	var s: Dictionary = lv._spots[0]
	lv.santa.place(s.at + Vector2(0.3, 0.0))
	while lv.hands.held != s.want:
		await _tap(KEY_Q)
	await _wait(0.15)
	_check("the prompt offers to put it down", not lv.hands.offer.is_empty() and lv.hands.offer.text.begins_with("Put down"))
	await _tap(KEY_E)
	await _wait(0.2)
	_check("E puts the right present down", s.done and lv.delivered == 1)
	# Holding E on a trap: the string by the kitchen door.
	var tr: Trap = lv.traps_in.filter(func(t): return t.kind == "bucket")[0]
	lv.santa.safe = 9.0
	lv.santa.place(Vector2(tr.fix().at.x - 0.5, 0.0))
	await _wait(0.1)
	_key(KEY_E, true)
	await _wait(0.2)
	_check("holding E starts the work", lv.hands.using > 0.05)
	_key(KEY_E, false)
	await _wait(0.6)
	_check("letting go stops it", lv.hands.using < 0.05 and not tr.off)
	_key(KEY_E, true)
	_check("holding on switches the trap off", await _until(func(): return tr.off, 3.0))
	_key(KEY_E, false)

## Somebody who hammers Enter before the menu has even appeared.
func _keen() -> void:
	for i in 10:
		await _tap(KEY_ENTER, 0.03)
	_check("a very early press still starts the evening", await _until(func(): return _playing() and _lv().state == "street"))

func _endings() -> void:
	_main.change("quick")
	await _until(_playing)
	var lv := _lv()
	lv.inside = true
	lv.house.set_open(1.0)
	lv._finish(true)
	await _wait(1.3)
	_check("winning shows the front page", lv.hud.menu != null and lv.hud.menu.heading == "Delivered")
	_check("there are no stars", not lv.hud.menu.lines.any(func(q): return "star" in str(q[0]).to_lower()))
	await _tap(KEY_ENTER)
	_check("play again starts a new evening", await _until(func(): return _playing() and _lv() != lv and _lv().santa.at.x < 4.0))
	lv = _lv()
	lv.cookies = 0
	lv.cause = "train"
	lv._go("caught")
	_check("losing shows the snapshot", await _until(func(): return lv.hud.menu != null and lv.hud.menu.heading == "Caught"))
	await _wait(0.7)
	await _click(lv.hud.menu.spot(0))
	_check("clicking Try again restarts by the penguin", await _until(func(): return _playing() and _lv() != lv and _lv().santa.at.x > 15.0))
	_check("with one more cookie", _lv().cookies == Level.COOKIES + 1)
	await _tap(KEY_ESCAPE)
	await _wait(0.4)
	await _click(_lv().hud.menu.spot(3))
	_check("back to the fireside", await _until(func(): return _main.home != null and _main._fade.dark < 0.3))
	_check("and nothing stays paused", not get_tree().paused and _lv() == null)
