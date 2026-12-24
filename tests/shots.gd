extends Node
## Takes pictures of the important moments. Pass names after -- to take only those; size=1920x1080 and tag=x also work.

const ALL := ["start", "theft", "chase_hat", "roof", "wriggle", "ho", "spell", "living", "letter", "offer", "aim", "wrong", "kitchen", "stairs", "bedroom", "cat", "glove", "fix", "escape", "bauble", "hug", "pop", "won", "caught", "glass", "pause", "options"]
var lv: Level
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
	for s: String in (ALL if want.is_empty() else want):
		seed(4)
		if lv:
			lv.queue_free()
			await get_tree().process_frame
		lv = Level.new()
		add_child(lv)
		lv.set_process(false)
		lv.build(false)
		await call("_" + s)
		await _snap(s)
	get_tree().quit()

func _run(seconds: float, c := {}) -> void:
	for i in int(seconds * 60.0):
		var d := {x = 0.0, jump = false, hold = false, down = false, aim = Vector3.ZERO, firing = false, using = false, swap = 0}
		d.merge(c, true)
		if i > 0:
			d.jump = false
			d.swap = 0
		lv.ctl = d
		lv.step(1.0 / 60.0)
		lv.looks(1.0 / 60.0)
		if i % 6 == 0:
			await get_tree().process_frame

func _until(ok: Callable, c := {}, limit := 12.0) -> void:
	for i in int(limit / 0.05):
		if ok.call():
			return
		await _run(0.05, c)

func _put(x: float, y: float) -> void:
	lv.santa.place(Vector2(Level.HOUSE_X + x, y))
	lv.santa.mode = "play"
	lv._flight = "high" if y > 3.0 else "low"

## Straight indoors, with everybody asleep.
func _enter() -> void:
	lv.thief.tame()
	lv.santa.lane = 0.0
	_put(1.6, lv.house.chimney_top() + 0.05)
	await _until(func(): return lv.state == "down")
	lv.clock = 3.6
	lv.house.set_open(1.0)
	lv.inside = true
	lv._indoor = 1.0
	lv.santa.space = lv.space_in
	for k in lv.house.kids:
		k.set_mood("asleep")
	lv.santa.pose = ""
	lv.santa.mode = "play"
	lv.santa.place(Vector2(Level.HOUSE_X + 2.2, 0))
	Sfx.music("house")
	lv._go("deliver")
	await _run(0.4)

func _snap(n: String) -> void:
	for i in 3:
		lv.looks(0.004)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s%s.png" % [n, _tag])

func _trap(kind: String) -> Trap:
	return lv.traps_in.filter(func(t): return t.kind == kind)[0]
func _spot(who: String) -> Dictionary:
	return lv._spots.filter(func(s): return s.who == who)[0]
func _hold(what: String) -> void:
	for i in 5:
		if lv.hands.held != what:
			await _run(0.04, {swap = 1})

func _start() -> void:
	await _run(1.4)
	await _run(0.3, {x = 1.0})
func _theft() -> void:
	await _until(func(): return not lv.santa.hat_on, {x = 1.0})
	await _run(0.3)
func _chase_hat() -> void:
	await _until(func(): return not lv.santa.hat_on, {x = 1.0})
	await _until(func(): return lv.thief.state == "taunt")
	await _run(0.3, {aim = Vector3(lv.thief.at.x, 1.3, Street.LANE), firing = true})
func _roof() -> void:
	lv.thief.tame()
	_put(-0.4, 8.0)
	await _run(1.2)
	await _run(0.12, {x = 1.0})
func _wriggle() -> void:
	lv.thief.tame()
	_put(1.6, lv.house.chimney_top() + 0.05)
	await _run(2.3)
func _ho() -> void:
	await _wriggle()
	for i in 4:
		await _run(0.15, {jump = true})
	await _until(func(): return not lv.ask.is_empty() and lv.ask.text == "Ho")
	await _run(0.2, {jump = true})
	await _run(0.1, {jump = true})
func _spell() -> void:
	await _ho()
	await _run(0.2, {jump = true})
	await _until(func(): return lv.clock > 4.1)
func _living() -> void:
	await _enter()
	_put(3.0, 0)
	await _run(1.6)
func _letter() -> void:
	await _enter()
	_put(13.6, 0)
	await _run(1.2)
func _offer() -> void:
	await _enter()
	_put(13.6, 0)
	await _hold(_spot("Mia").want)
	await _run(1.2)
func _aim() -> void:
	await _enter()
	_put(20.0, 4.6)
	lv.hands.snow = 4
	lv.santa.facing = 1
	await _run(0.6)
	await _run(0.5, {aim = _trap("glove").aims()[0].at, firing = true})
func _wrong() -> void:
	await _enter()
	_put(29.4, 0)
	await _hold("dino" if _spot("Leo").want != "dino" else "bike")
	await _run(0.3)
	await _run(0.05, {using = true})
	await _run(0.78)
func _kitchen() -> void:
	await _enter()
	_put(21.8, 0)
	await _run(1.9)
	await _run(0.35, {x = 1.0})
func _stairs() -> void:
	await _enter()
	_put(31.0, 0)
	await _run(0.45, {x = 1.0})
func _bedroom() -> void:
	await _enter()
	_put(4.4, 4.6)
	await _run(1.4)
func _cat() -> void:
	await _enter()
	_put(18.6, 4.6)
	await _run(1.0)
	await _run(0.05, {using = true})
	await _run(0.5)
func _glove() -> void:
	await _enter()
	lv._glass_n = 5
	seed(8)
	_put(27.0, 4.6)
	await _until(func(): return _trap("glove").state == "punch")
	await _run(0.2)
func _fix() -> void:
	await _enter()
	_put(17.6, 0)
	await _run(0.8, {x = 0.0})
	_put(15.0, 0)
	await _run(0.2)
	await _run(0.42, {using = true})
func _escape() -> void:
	await _enter()
	lv.delivered = 2
	for s in lv._spots:
		if s.who != "Sam":
			lv.gift_in(s, s.want)
			lv.delivered = 2
	_put(3.0, 4.6)
	await _hold(_spot("Sam").want)
	await _run(0.2)
	lv.delivered = 2
	await _run(0.05, {using = true})
	await _run(2.2)
	await _run(0.4, {x = 1.0})
func _bauble() -> void:
	await _escape()
	_put(14.0, 4.6)
	await _until(func(): return (_trap("bauble") as Trap.Bauble).p.x > Level.HOUSE_X + 10.4)
	await _run(0.1, {x = 1.0})
func _hug() -> void:
	await _escape()
	for x: float in [20.0, 12.0, 27.0]:  # the kids go where they please
		_put(x, 0.0)
		lv.santa.safe = 0.0
		await _until(func(): return lv.santa.mode == "held", {}, 6.0)
		if lv.santa.mode == "held":
			break
	await _run(0.4)
func _pop() -> void:
	await _enter()
	lv.angry = true
	lv._go("up")
	await _run(2.75)
func _won() -> void:
	await _glove()
	await _run(1.2)
	lv.delivered = 3
	lv.cookies = 3
	lv.fixed_n = 2
	lv.escape_left = 6.0
	lv._go("up")
	await _run(4.6)
	await get_tree().create_timer(2.0).timeout
func _caught() -> void:
	await _enter()
	lv.cookies = 0
	lv.cause = "toaster"
	lv.hits = {toaster = 2, train = 1}
	for w in ["toast", "toast2", "plaster"]:
		lv.santa.wear(w)
	await _run(3.2)
	await get_tree().create_timer(2.0).timeout
func _glass() -> void:
	await _enter()
	_put(26.6, 4.6)
	await _until(func(): return lv.santa.mode == "glass")
	await _run(0.5)
func _pause() -> void:
	await _living()
	lv.hud.pause()
	get_tree().paused = false
	await get_tree().create_timer(1.0).timeout
func _options() -> void:
	await _living()
	lv.hud.pause("options")
	get_tree().paused = false
	await get_tree().create_timer(1.0).timeout
