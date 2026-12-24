extends Node
## Pictures of the sleepwalker test. Pass names after -- to take only those; size=1920x1080 and tag=x also work.

const ALL := ["land", "start", "walk", "carry", "danger", "dive", "glove", "train", "marbles", "toast", "holding", "scream", "burst", "teddy", "snow", "fix", "rearm", "chase", "cling", "caught", "clean", "teeter", "climb", "gone", "toss", "back"]
var n: Night
var _tag := ""

func _ready() -> void:
	var want := Array(OS.get_cmdline_user_args())
	for a: String in want.duplicate():
		if a.begins_with("tag="):
			_tag = "_" + a.trim_prefix("tag=")
			want.erase(a)
		elif a.begins_with("size="):
			var q := a.trim_prefix("size=").split("x")
			get_window().size = Vector2i(int(q[0]), int(q[1]))
			want.erase(a)
	n = load("res://scenes/sleepwalkers.tscn").instantiate()
	n.auto = func(_n): return _none()
	add_child(n)
	n.set_process(false)
	for s: String in (ALL if want.is_empty() else want):
		seed(7)
		Night.seen.clear()
		if n.hud.menu:
			n.hud.menu.queue_free()
			n.hud.menu = null
		if n.hud._card:
			n.hud._card.queue_free()
			n.hud._card = null
		n.hud._dark.color.a = 0.0
		n.begin(1)
		n._t = 0.0
		await call("_" + s)
		await _snap(s)
	get_tree().quit()

func _none() -> Dictionary:
	return {move = Vector2.ZERO, dive = false, use = false, tap = false, fire = false, aim = {}}

func _run(seconds: float, c := {}) -> void:
	for i in maxi(1, int(seconds * 60.0)):
		var d := _none()
		d.merge(c, true)
		if i > 0:
			d.dive = false
			d.tap = false
			d.fire = false
		n.ctl = d
		n.step(1.0 / 60.0)
		n.looks(1.0 / 60.0)
		if i % 5 == 0:
			await get_tree().process_frame

func _until(ok: Callable, c := {}, limit := 20.0) -> void:
	for i in int(limit / 0.05):
		if ok.call():
			return
		await _run(0.05, c)
	print("never happened")

func _work() -> void:
	await _until(func(): return n.state == "work")

func _snare(kind: String) -> Snare:
	return n.snares.filter(func(s): return s.kind == kind)[0]

## A kid on their feet, this far from a trap.
func _send(i: int, kind: String, at: Vector2) -> Walker:
	var k := n.kids[i]
	k.seat = Vector3.ZERO
	k.high = 0.0
	k.p = at
	k.head_for(_snare(kind))
	n._rise[i] = -1.0
	await _run(0.1)
	return k

func _snap(name_: String) -> void:
	for i in 3:
		n.looks(0.004)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/night_%s%s.png" % [name_, _tag])

func _land() -> void:
	await _run(1.15)
func _start() -> void:
	await _work()
	await _run(0.5, {move = Vector2(0.5, 0.4)})
func _walk() -> void:
	await _work()
	await _run(0.1, {move = Vector2(1, 0)})
	n._take_one()
	n.santa.put(Vector2(9.4, 1.3))
	await _until(func(): return n.kids[0].doing == "walk")
	await _run(1.9)
	n.head_t = 99.0
	await _run(0.3, {move = Vector2(-0.2, 0.3)})
func _carry() -> void:
	await _work()
	n._take_one()
	n.santa.put(n.spots[0].at + Vector2(-1.4, 0.2))
	await _run(0.18, {move = Vector2(1, 0)})
func _danger() -> void:
	await _work()
	n.santa.put(Vector2(8.0, 2.4))
	await _send(0, "train", Vector2(7.4, 1.8))
	await _until(func(): return n.kids[0].danger() > 0.85)
func _dive() -> void:
	await _work()
	await _send(0, "glove", Vector2(8.6, 3.2))
	n.santa.put(Vector2(6.9, 2.0 + 1.7))
	await _until(func(): return _snare("glove").heat > 0.6)
	n.head_t = 99.0
	await _run(0.02, {dive = true, move = Vector2(1, 0)})
	await _run(0.14, {move = Vector2(1, 0)})
func _glove() -> void:
	await _work()
	await _send(0, "glove", Vector2(8.8, 3.6))
	n.santa.put(Vector2(8.7, 2.95))
	await _until(func(): return n.santa.doing == "fly")
	await _run(0.1)
func _train() -> void:
	await _work()
	n.santa.put(Vector2(8.6, 0.95))
	await _until(func(): return n.santa.doing == "ride", {move = Vector2(0.02, -0.06)})
	await _run(0.5)
func _marbles() -> void:
	await _work()
	n.santa.put(Vector2(3.4, 4.2))
	await _until(func(): return n.santa.doing == "skid", {move = Vector2(1, 0)})
	await _run(0.25)
func _toast() -> void:
	await _work()
	n.santa.put(Vector2(3.6, -0.6))
	await _until(func(): return n.santa.doing == "fly", {move = Vector2(0.0, 0.0)})
	await _run(0.12)
func _holding() -> void:
	await _work()
	n.santa.put(Vector2(6.6, 0.4))
	n.santa.brewing = true
	n.santa.brew = 0.6
	await _run(0.5, {move = Vector2(-1, -0.4)})
func _scream() -> void:
	await _work()
	n.santa.put(Parlour.WINDOW + Vector2(0.3, 0.5))
	n.santa.brewing = true
	n.santa.brew = 0.7
	await _until(func(): return n.state == "scream")
	await _run({"_a": 0.45, "_b": 1.0}.get(_tag, 1.95))
func _burst() -> void:
	await _work()
	n.santa.put(Vector2(7.9, 2.2))
	n.santa.brewing = true
	n.santa.brew = 0.995
	await _until(func(): return n.state == "burst")
	await _run(0.62)
func _teddy() -> void:
	await _work()
	await _send(0, "train", Vector2(6.6, 1.5))
	n.santa.put(Vector2(8.1, 1.5))
	n._grab("teddy")
	await _until(func(): return n.kids[0].doing == "cuddle", {move = Vector2(-1, 0)})
	await _run(0.8)
func _snow() -> void:
	await _work()
	await _send(1, "marbles", Vector2(3.4, 3.4))
	n.santa.put(Vector2(8.6, 2.0))
	await _run(0.2)
	await _run(0.2, {fire = true, aim = n.mark_kid(n.kids[1])})
func _fix() -> void:
	await _work()
	n.santa.put(Vector2(10.3, 2.95))
	await _run(0.2)
	await _run(0.4, {use = true})
func _rearm() -> void:
	await _work()
	_snare("toast").shut()
	await _send(1, "toast", Vector2(3.3, 0.0 - 0.5))
	await _until(func(): return n.kids[1].doing == "rearm")
	await _run(0.9)
func _chase() -> void:
	await _work()
	n.santa.put(Vector2(9.0, 3.0))
	n._rise = [0.0, 0.0]
	await _run(1.6)
	n.note.why = "burst"
	n.wake()
	await _run(1.0, {move = Vector2(0.2, -0.3)})
func _cling() -> void:
	await _chase()
	await _until(func(): return n.kids.any(func(k): return k.doing == "cling"))
	await _run(0.5, {move = Vector2(-1, 0)})
func _caught() -> void:
	await _chase()
	await _until(func(): return n.state == "over")
	await get_tree().create_timer(1.3).timeout
func _clean() -> void:
	await _work()
	await _send(0, "glove", Vector2(8.8, 3.6))
	n.santa.put(Vector2(8.7, 2.95))
	await _until(func(): return n.santa.doing == "fly")
	await _run(0.5)
	n.santa.brewing = false
	for q in n.spots:
		n._settle(q, "box")
	n.santa.put(Parlour.HEARTH)
	n.leave()
	await _until(func(): return n.state == "over")
	await get_tree().create_timer(1.4).timeout
func _teeter() -> void:
	await _work()
	await _send(1, "marbles", Vector2(3.6, 3.6))
	n.santa.put(Vector2(2.2, 2.9))
	await _until(func(): return _snare("marbles").heat > 0.6)
func _climb() -> void:
	await _work()
	n.kids[0].seat = Vector3.ZERO
	n.kids[0].p = Vector2(9.0, 3.9)
	n.note.why = "burst"
	n.wake()
	n.santa.put(Parlour.HEARTH + Vector2(0.2, 0.3))
	await _until(func(): return n.climb > 0.6)
func _gone() -> void:
	await _work()
	n.santa.put(Parlour.HEARTH)
	n.leave()
	await _run(0.67)
func _toss() -> void:
	await _work()
	n._take_one()
	n.santa.put(Vector2(7.0, 1.7))
	n.ctl.aim = n.aim_at(n._cam.unproject_position(Vector3(n.spots[0].at.x, 0, n.spots[0].at.y)))
	await _run(0.3, {aim = n.ctl.aim})
	await _run(0.2, {aim = n.ctl.aim, fire = true})
func _back() -> void:
	await _scream()
	await _until(func(): return n.state == "work")
	await _run(0.05)
