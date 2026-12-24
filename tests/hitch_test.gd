extends "res://tests/input_test.gd"
## Finds stutters: the longest frame the first time each thing appears. Run it on its own.
var _worst := 0.0
var _last := 0
func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	_worst = maxf(_worst, (now - _last) / 1000.0)
	_last = now

func _mark(what: String, time: float) -> void:
	await _wait(time)
	print("HITCH %-26s longest frame %4.0f ms  (%s)" % [what, _worst, _lv().state if _lv() else "fireside"])
	_worst = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.path = "user://test_settings.cfg"
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _mark("fireside opens", 1.5)
	_main.home._choose(1)
	await _mark("options", 0.6)
	_main.home._shut()
	await _mark("options close", 0.5)
	_main.change("play")
	await _until(func(): return _lv() != null and not _main._busy)
	await _mark("level loads (black screen)", 0.0)
	await _mark("street fades in", 1.0)
	var lv := _lv()
	_key(KEY_D, true)
	await _mark("running", 0.7)
	_key(KEY_D, false)
	lv.hands.aim = Vector3(9, 2, 2)
	lv.hands.throw()
	await _mark("first snowball", 0.8)
	lv.santa.place(Vector2(9.2, 0.0))
	await _mark("the thief", 1.6)
	lv.fx.word("BONK!", Vector3(9, 3, 2))
	lv.hud.headline("Now, the chimney")
	await _mark("first word", 0.5)
	lv.thief.tame()
	lv.santa.hat(true)  # he will not go to work without it
	lv.santa.place(Vector2(Level.CHIMNEY, lv.house.chimney_top() + 0.05))
	await _until(func(): return not lv.ask.is_empty())
	await _mark("chimney and the plan", 0.3)
	for i in 4:
		await _tap(KEY_SPACE)
	await _until(func(): return not lv.ask.is_empty() and lv.ask.text == "Ho")
	await _mark("the house opens", 0.1)
	for i in 3:
		await _tap(KEY_SPACE)
	await _until(func(): return lv.state == "deliver")
	await _mark("the spell", 0.3)
	await _tap(KEY_Q)
	await _mark("first present", 0.4)
	lv.gift_in(lv._spots[0], lv._spots[0].want)
	await _mark("first delivery", 0.7)
	for tr in lv.traps_in:
		if tr.kind in ["glove", "toaster", "vacuum"]:
			lv.santa.safe = 0.0
			lv.santa.mode = "play"
			lv._glass_n = 0 if tr.kind == "glove" else 9
			lv.cookies = 4
			lv.hurt(tr, Vector2(4, 8), "bonk")
			await _mark("hit by the " + tr.kind, 1.6)
	lv.santa.mode = "play"
	lv._start_escape(lv._spots[1])
	await _mark("the escape and candle", 1.0)
	lv._go("caught")
	await _mark("caught, with snapshot", 3.4)
	get_tree().quit()
