extends Node
## Runs the real game to a chosen moment and lays frames out on one sheet.
## -- "<picture> <house 1-6> <moment> <columns> <rows> <seconds between frames> [seconds before the first]" and as many more of those as you like
## moments: title, enter, play, walk, scream0-4, late, morning, caught, end, facade, pause, hit_mousetrap, hit_glove, hit_marbles, hit_train, kid_mousetrap..., hug, chase, save, dance, carry, lost1, lost2
var game: Evening
var a: PackedStringArray
var sheet: Image
var n := 0
var cols := 4
var rows := 3
var gap := 0.25
var small := Vector2i(640, 360)
var bot: RefCounted

func _ready() -> void:
	var jobs := OS.get_cmdline_user_args()
	Settings.path = "user://film.cfg"
	Settings.shake = true
	Evening.first = int(jobs[0].split(" ")[1]) - 1
	Evening.puppet = true
	game = Evening.new()
	add_child(game)
	await get_tree().process_frame
	for job in jobs:
		a = job.split(" ")
		await _film()
	get_tree().quit()

func _film() -> void:
	cols = int(a[3])
	rows = int(a[4])
	gap = float(a[5])
	small = Vector2i(1600, 900) if cols * rows == 1 else (Vector2i(960, 540) if cols * rows <= 4 else Vector2i(640, 360))
	sheet = Image.create(small.x * cols, small.y * rows, false, Image.FORMAT_RGB8)
	game.number = int(a[1]) - 1
	game.ctl.move = Vector2.ZERO
	remove_meta("left")
	await _to(a[2])
	if a.size() > 6:
		await _wait(float(a[6]))
	for i in cols * rows:
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(small.x, small.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, small), Vector2i((i % cols) * small.x, (i / cols) * small.y))
		if i < cols * rows - 1:
			await _wait(gap)
	sheet.save_png("res://shots/%s.png" % a[0])
	print("filmed ", a[0], " mode=", game.mode, " nick=", game.nick.state, " kids=", game.kids.map(func(k): return k.state))
	if game.board.open_:
		game.board.toggle()

func _wait(t: float) -> void:
	var left := t
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()

func _until(ok: Callable, most := 12.0) -> void:
	while most > 0.0 and not ok.call():
		await get_tree().process_frame
		most -= get_process_delta_time()

func _playing() -> void:
	game.jump(game.number)
	await _until(func(): return game.mode == "play")

func _give(times: int) -> void:
	for i in times:
		var g := game.gifts[i]
		g.where = "tree"
		g.at = game.house.spots[i]
		g.ghost.hide()
	game.house.empty_sack(game.left())

func _to(what: String) -> void:
	await get_tree().process_frame
	match what:
		"title":
			game.build(game.number)
			game.shots.play("title")
			return
		"enter":
			game.build(game.number)
			game.shots.play("title")
			await _wait(1.4)
			game.shots.pressed()
			return
		"facade":
			game.build(game.number)
			game.shots.play("facade")
			return
	await _playing()
	var nick := game.nick
	var sn: Snag = game.snags[0]
	for s in game.snags:
		if what.ends_with(s.kind):
			sn = s
	if what.begins_with("scream"):
		game.screams = int(what.right(1))
		nick.at = game.house.window_at + Vector2(0.4, 1.4)
		nick.ache()
		nick.full = 0.75
		game.shots.play("scream")
	elif what == "late":
		nick.at = Vector2(6, 1.5)
		nick.ache()
		nick.full = 0.90
	elif what == "ache":
		nick.at = Vector2(6, 1.5)
		nick.ache()
		nick.full = 0.6
	elif what == "morning":
		_give(int(game.home.gifts))
		game.house.lit = 1.0
		game.shots.play("morning")
	elif what == "leave":
		_give(int(game.home.gifts))
		game.shots.play("leave")
	elif what == "caught":
		nick.strip()
		nick.strip()
		nick.at = Vector2(6, 1.2)
		for k in game.kids:
			k.at = Vector2(6.8, 1.6)
			k.wake(false)
		game.shots.play("caught")
	elif what == "end":
		_give(int(game.home.gifts))
		game.shots.play("close")
	elif what == "pause":
		await _wait(1.0)
		game.board.toggle()
	elif what.begins_with("hit_"):
		nick.at = sn.at - Vector2(1.1, -0.3) if sn.kind != "glove" else sn.at + Vector2(0, -1.0)
		var to := sn.at
		if sn.kind == "train":
			nick.at = sn.at
			sn.way = _before(sn, 1.6)
			return
		nick.vel = (to - nick.at).normalized() * 4.0
		nick.look_along(to - nick.at)
		_steer(to, 0.6)
	elif what.begins_with("kid_"):
		var k := game.kids[0]
		k.set_off()
		k.goal = sn
		k.at = sn.at + (Vector2(6, 1) - sn.at).normalized() * 1.2
		k.path = game.house.route(k.at, sn.at)
		k.go("walk")
		nick.at = game.house.open_near(Vector2(6, 3.6) if sn.at.distance_to(Vector2(6, 3.6)) > 2.0 else Vector2(3.4, 2.6))
	elif what == "save":
		var k := game.kids[0]
		k.set_off()
		k.goal = sn
		k.at = sn.at + Vector2(-0.95, 0.3)
		k.path = game.house.route(k.at, sn.at)
		k.go("walk")
		nick.at = k.at + Vector2(-2.3, 0.6)
		nick.look_along(k.at - nick.at)
		await _wait(0.1)
		game.ctl.dive = true
	elif what == "bump":
		var k := game.kids[0]
		k.at = Vector2(6, 1.4)
		k.set_off()
		nick.at = k.at + Vector2(-0.5, 2.1)
		_steer(k.at, 0.5)
	elif what == "chase":
		nick.at = Vector2(6, 3.2)
		for i in game.kids.size():
			game.kids[i].at = Vector2(3.0 + i * 0.8, 2.6)
			game.kids[i].go("walk")
		game.wake_all(game.kids[0])
	elif what == "hug":
		nick.at = Vector2(5.8, 3.0)
		game.grace = 0.0
		for i in game.kids.size():
			var k := game.kids[i]
			k.at = Vector2(4.4 + i * 2.6, 3.6)
			k.go("walk")
			k.wake(true)
			k.eyes("awake")
			k.go("chase")
	elif what == "carry":
		game.gifts[0].where = "sack"
		nick.at = game.house.sack_at + Vector2(0.7, 0.7)
		await _wait(0.1)
		game.ctl.use = true
		_steer(game.house.spots[0], 3.0)
	elif what.begins_with("lost"):
		for i in int(what.right(1)):
			var w := nick.strip()
			game.kids[mini(i, game.kids.size() - 1)].wear(w)
		nick.at = Vector2(6, 1.6)
		game.kids[0].at = Vector2(7.3, 1.9)
	elif what == "dance":
		nick.at = Vector2(9.0, 1.6)
		game.kids[0].at = Vector2(9.8, 1.7)
		game.kids[0].set_off()
	elif what == "power":
		pass
	elif what == "done":
		_give(int(game.home.gifts))
		nick.at = Vector2(7, 1.4)

func _before(sn: Snag, t: float) -> float:
	for i in 200:
		var w := i / 200.0 * Snag.length()
		var l := Snag.lap(w)
		if (sn.base + Vector2(l.x, l.y)).distance_to(sn.at) < 0.06:
			return w - t * Snag.SPEED
	return 0.0

func _steer(to: Vector2, t: float) -> void:
	set_meta("to", to)
	set_meta("left", t)

func _process(dt: float) -> void:
	if has_meta("left") and float(get_meta("left")) > 0.0:
		set_meta("left", float(get_meta("left")) - dt)
		var d: Vector2 = (get_meta("to") as Vector2) - game.nick.at
		game.ctl.move = d.normalized() if d.length() > 0.1 and float(get_meta("left")) > 0.0 else Vector2.ZERO
