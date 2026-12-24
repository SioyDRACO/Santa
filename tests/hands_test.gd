extends Node
## Checks every way Santa can touch the house, one at a time, without drawing anything.

var lv: Level
var _fails := 0
var _n := 0

func _check(what: String, ok: bool, more = "") -> void:
	_n += 1
	print("  ok   " if ok else "  FAIL ", what, "" if ok else "   <- " + str(more))
	if not ok:
		_fails += 1

func _idle() -> Dictionary:
	return {x = 0.0, jump = false, hold = false, down = false, aim = Vector3.ZERO, firing = false, using = false, swap = 0}

func _run(seconds: float, c := {}, until := Callable()) -> bool:
	for i in int(seconds * 60.0):
		var d := _idle()
		d.merge(c, true)
		if i > 0:
			d.swap = 0
			d.jump = false
		lv.ctl = d
		lv.step(1.0 / 60.0)
		if until.is_valid() and until.call():
			return true
	return not until.is_valid()

## A fresh level, already indoors and working.
func _house() -> void:
	if lv:
		lv.free()
	Level.packed = Level.COOKIES
	lv = Level.new()
	add_child(lv)
	lv.set_process(false)
	lv.build(true)
	lv.inside = true
	lv.santa.space = lv.space_in
	lv.house.set_open(1.0)
	for k in lv.house.kids:
		k.set_mood("asleep")
	lv._go("deliver")
	lv.santa.lane = 0.0
	_put(13.7, 0.0)

func _put(x: float, y: float) -> void:
	lv.santa.place(Vector2(Level.HOUSE_X + x, y))
	lv.santa.mode = "play"
	lv.santa.safe = 0.0
	lv._flight = "high" if y > 3.0 else "low"
	_run(0.1)

func _trap(kind: String) -> Trap:
	return lv.traps_in.filter(func(t): return t.kind == kind)[0]

func _throw_at(p: Vector3) -> void:
	_run(0.05, {aim = p, firing = true})
	_run(0.02, {aim = p})

## Throws at the first thing this offers, leading it if it moves, until something changes.
func _hit(t: Trap, changed: Callable, tries := 4) -> bool:
	for i in tries:
		var a := t.aims()
		if a.is_empty():
			return changed.call()
		_run(0.05, {aim = lv._lead(a[0]), firing = true})
		a = t.aims()
		_run(0.02, {aim = lv._lead(a[0]) if not a.is_empty() else Vector3.ZERO})
		if _run(0.8, {}, changed):
			return true
	return changed.call()

func _use(seconds := 2.0, until := Callable()) -> bool:
	_run(0.05)
	return _run(seconds, {using = true}, until)

func _spot(who: String) -> Dictionary:
	return lv._spots.filter(func(s): return s.who == who)[0]

func _hold(what: String) -> void:
	for i in 5:
		if lv.hands.held == what:
			return
		_run(0.04, {swap = 1})

func _ready() -> void:
	seed(3)
	var parts := Array(OS.get_cmdline_user_args())
	for a in (["presents", "traps", "upstairs", "kids", "street", "scenes"] if parts.is_empty() else parts):
		call("_" + a)
	print("HANDS TEST checks=%d failures=%d" % [_n, _fails])
	get_tree().quit()

func _presents() -> void:
	print("Presents")
	_house()
	var h := lv.hands
	var wants := lv._spots.map(func(s): return s.want)
	wants.sort()
	_check("each kid wants something different", wants == ["bike", "dino", "guitar"], wants)
	_check("starts empty-handed with three in the sack", h.held == "" and h.sack.size() == 3)
	_run(0.05, {swap = 1})
	_check("Q takes one out", h.held == "guitar" and h.sack.size() == 2, h.held)
	var seen := []
	for i in 3:
		_run(0.05, {swap = 1})
		seen.append(h.held)
	_check("Q goes round all three and then away", seen == ["dino", "bike", ""] and h.sack.size() == 3, seen)
	var s := _spot("Mia")
	_put(s.at.x - Level.HOUSE_X + 0.5, 0.0)
	_run(0.05)
	_check("offers the sack at a circle", h.offer.get("text", "") == "Open the sack", h.offer)
	var wrong: String = Hands.GIFTS.filter(func(g): return g != s.want)[0]
	_hold(wrong)
	_run(0.05)
	_check("offers to put it down", h.offer.get("text", "").begins_with("Put down the"), h.offer)
	var had := lv.cookies
	_use(0.1)
	_check("wrong present is put down first", s.busy and h.held == "")
	_run(1.4)
	_check("then thrown back at him once, for free", h.wrong == 1 and not s.done and not s.busy and lv.cookies == had, [h.wrong, s.done, s.busy, lv.cookies])
	_check("and it is still somewhere he can get it", h.loose.any(func(e): return e.kind == wrong))
	_run(2.5)
	var e: Dictionary = h.loose.filter(func(q): return q.kind == wrong)[0]
	_check("it comes to rest on a floor", e.rest and absf(e.at.y) < 0.1, e.at)
	_put(e.at.x - Level.HOUSE_X + 0.3, 0.0)
	_run(0.6)
	_use(0.1)
	_check("E picks it up again", h.held == wrong, [h.held, h.offer])
	_put(s.at.x - Level.HOUSE_X + 0.4, 0.0)
	_hold(s.want)
	_use(0.1)
	_check("the right present is delivered", s.done and lv.delivered == 1 and h.held == "" and not s.want in h.sack, [s.done, lv.delivered, h.held, h.sack])
	# Thrown in from a distance.
	var l := _spot("Leo")
	_put(l.at.x - Level.HOUSE_X + 3.4, 0.0)
	_hold(l.want)
	lv.santa.facing = -1
	_throw_at(Vector3(l.at.x, 0.2, 0.0))
	_run(2.0, {}, func(): return l.done)
	_check("a throw onto the circle counts", l.done and h.tossed == 1, h.loose.map(func(q): return [q.kind, q.at - l.at]))
	# Losing one, then the escape after the last.
	var q := _spot("Sam")
	_put(12.0, 4.6)
	_hold(q.want)
	h.fumble()
	_check("a knock makes him drop it", h.held == "" and h.loose.any(func(o): return o.kind == q.want))
	h.loose.filter(func(o): return o.kind == q.want)[0].at.y = -5.0
	_run(0.05)
	_check("a present that falls out of the world is back in the sack", q.want in h.sack)
	_put(3.0, 4.6)
	_hold(q.want)
	_use(0.1)
	_check("the last one starts the escape", lv.state == "escape" and lv.delivered == 3, lv.state)
	_check("with time to get out from upstairs", lv.escape_left > 20.0 and lv.escape_left < 27.0, lv.escape_left)

func _snow(x: float, y: float) -> void:
	_house()
	_put(x, y)
	lv.hands.snow = 5

func _traps() -> void:
	print("Traps downstairs")
	_snow(21.9, 0.0)
	lv.hands.snow = 0
	_run(0.05)
	_check("offers snow under the open window", lv.hands.offer.get("text", "") == "Make snowballs", lv.hands.offer)
	_use(0.6)
	_check("five snowballs", lv.hands.snow == 5, lv.hands.snow)
	# Train
	_snow(13.4, 0.0)
	var had := 0
	var t := _trap("train")
	_check("snow stops the train", _hit(t, func(): return t.stun > 0.0))
	_run(0.5)
	had = lv.cookies
	_put(t.at.x - Level.HOUSE_X + 2.0, 0.0)
	_run(1.2, {x = -1.0})
	_check("a stopped train is something to climb over", lv.cookies == had and lv.santa.at.x < t.at.x + 0.5, [lv.cookies, lv.santa.at.x - t.at.x, lv.santa.at.y])
	t.stun = 9.0
	_put(t.at.x - Level.HOUSE_X + 1.5, 0.0)
	_run(0.05)
	_check("offers the key", lv.hands.offer.get("text", "") == "Pull out the key", lv.hands.offer)
	_use(1.4)
	_check("no more train", t.off)
	var x0 := t.at.x
	_run(6.0)
	_check("it stays where it stopped", absf(t.at.x - x0) < 0.01 and lv.cookies == had)
	_snow(4.0, 0.0)
	t = _trap("train")
	_put(t.at.x - Level.HOUSE_X, Trap.Train.ROOF + 0.1)
	_run(0.3, {}, func(): return lv.santa.grounded)
	_check("he can ride the train", (t as Trap.Train)._riding(), lv.santa.ground)
	_use(1.6, func(): return t.off)
	_check("and pull its key while riding", t.off, lv.hands.offer)
	# Bucket
	_snow(18.4, 0.0)
	t = _trap("bucket")
	had = lv.cookies
	_check("snow brings the bucket down on nobody", _hit(t, func(): return t.off) and lv.cookies == had, [t.state, t.off, lv.cookies])
	_snow(19.6, 0.0)
	t = _trap("bucket")
	_run(0.05)
	_check("offers to untie the string", lv.hands.offer.get("text", "") == "Untie the string", lv.hands.offer)
	_use(1.2)
	_put(18.6, 0.0)
	had = lv.cookies
	_run(0.7, {x = 1.0})
	_check("then he can walk straight through", t.off and lv.cookies == had and lv.santa.at.x > t.at.x, lv.santa.at.x - t.at.x)
	# Toaster
	_snow(21.8, 0.0)
	t = _trap("toaster")
	_check("snow puts the toaster out", _hit(t, func(): return t.stun > 0.0))
	var toasts: int = (t as Trap.Toaster)._shots
	_run(3.0)
	_check("a cold toaster throws nothing", (t as Trap.Toaster)._shots == toasts)
	_put(25.0, 0.0)
	_run(0.05)
	_check("offers the plug", lv.hands.offer.get("text", "") == "Unplug the toaster", lv.hands.offer)
	_use(1.5)
	_run(4.0)
	_check("unplugged for good", t.off and (t as Trap.Toaster)._shots == toasts)
	# Syrup
	_snow(20.9, 0.0)
	t = _trap("syrup")
	_check("snow freezes the syrup", _hit(t, func(): return t.off))
	_run(0.6, {x = 1.0})
	_check("and he does not stick", not lv.santa.syrup and lv.santa.sticky <= 0.0)
	_snow(22.3, 0.0)
	t = _trap("syrup")
	_run(0.05)
	_check("offers to lick it up", lv.hands.offer.get("text", "") == "Lick it up", lv.hands.offer)
	_use(2.2)
	_check("clean floor", t.off)
	# Present
	_snow(13.3, 0.0)
	t = _trap("present")
	had = lv.cookies
	_check("snow sets the present off", _hit(t, func(): return t.state == "punch"), t.state)
	_run(1.8)
	_put(16.2 - 1.3, 0.0)
	_run(0.05)
	_check("offers to tie it shut", lv.hands.offer.get("text", "") == "Tie it shut", lv.hands.offer)
	_use(1.4)
	_put(16.2, 0.0)
	_run(2.5)
	_check("tied up, it is only a present", t.off and lv.cookies == had, lv.cookies)

func _upstairs() -> void:
	print("Traps upstairs")
	var had := 0
	var t: Trap
	# Glove
	_snow(19.8, 4.6)
	t = _trap("glove")
	_check("snow makes the glove sulk", _hit(t, func(): return t.stun > 0.0))
	had = lv.cookies
	_put(23.4, 4.6)
	_run(2.0)
	_check("a sulking glove does not punch", lv.cookies == had)
	t.stun = 9.0
	_run(0.05)
	_check("offers to shut the box", lv.hands.offer.get("text", "") == "Shut the box", lv.hands.offer)
	_use(1.5)
	_check("the box stays shut", t.off and lv.fixed_n == 1)
	_run(6.0)
	_check("for good", t.off and lv.cookies == had)
	# Marbles
	_snow(17.6, 4.6)
	t = _trap("marbles")
	_check("snow scatters the marbles", _hit(t, func(): return t.off))
	_snow(19.9, 4.6)
	t = _trap("marbles")
	_run(0.05)
	_check("offers to pick them up", lv.hands.offer.get("text", "") == "Pick them up", lv.hands.offer)
	_use(1.6)
	_check("no more marbles", t.off)
	# Cushion
	_snow(25.6, 4.6)
	t = _trap("cushion")
	_check("snow makes the cushion toot", _hit(t, func(): return t.state == "squish"))
	# Vacuum and cat
	_snow(20.6, 4.6)
	t = _trap("vacuum")
	_check("snow spins the vacuum", _hit(t, func(): return t.stun > 0.0, 8))
	t.stun = 9.0
	_put(t.at.x - Level.HOUSE_X + 1.3, 4.6)
	_run(0.05)
	_check("offers the switch", lv.hands.offer.get("text", "") == "Switch it off", lv.hands.offer)
	_use(1.2)
	_check("parked", t.off)
	_house()
	t = _trap("vacuum")
	lv.santa.wear("boxers")
	(t as Trap.Vacuum).fed = true
	_put(18.7, 4.6)
	_use(0.1)
	_check("picks up the yarn", lv.hands.held == "yarn", lv.hands.offer)
	for i in 6:
		if t.off:
			break
		if lv.hands.held != "yarn":
			for e in lv.hands.loose:
				if e.kind == "yarn":
					_put(e.at.x - Level.HOUSE_X, 4.6)
					_run(0.6)
					_use(0.1)
		_put(t.at.x - Level.HOUSE_X + 3.2, 4.6)
		_run(0.05, {aim = lv._lead(t.aims()[0]), firing = true})
		_run(0.02, {aim = lv._lead(t.aims()[0])})
		_run(1.0, {}, func(): return t.off)
	_check("yarn sends the cat away", t.off and not (t as Trap.Vacuum)._toy.is_empty())
	_check("and he gets his trousers back", not "boxers" in lv.santa.worn(), lv.santa.worn())
	_check("nobody bounces on an empty vacuum", (t as Trap.Vacuum)._top.off)
	# Bauble
	_house()
	t = _trap("bauble")
	_put(24.0, 4.6)
	for s in lv._spots:
		s.done = true
	lv.delivered = 3
	lv._start_escape(_spot("Sam"))
	lv.santa.safe = 99.0
	_run(3.0, {}, func(): return t.state == "roll" and (t as Trap.Bauble).p.x > Level.HOUSE_X + 16.0)
	lv.hands.snow = 5
	_check("snow slows the bauble", _hit(t, func(): return (t as Trap.Bauble)._slow > 0.0), t.state)

func _kids() -> void:
	print("Kids")
	_house()
	_put(3.55, 0.0)
	_run(0.05)
	_check("offers to pet the puppy", lv.hands.offer.get("text", "") == "Pet the puppy", lv.hands.offer)
	_use(1.2)
	_check("the puppy was petted", lv._pet_wait > 0.0)
	lv.cookies = 2
	_put(lv.house.def.cookies[0] + 0.3, 4.6)
	_use(1.0)
	_check("eats the cookie", lv.cookies == 3 and not lv._snack.visible, [lv.cookies, lv.hands.offer])
	_house()
	for s in lv._spots:
		s.done = true
	lv.delivered = 3
	lv._start_escape(_spot("Sam"))
	_put(22.0, 0.0)
	lv.santa.safe = 0.0
	_run(4.5)
	var k: Kid = lv._hugs.keys()[0]
	_check("kids sleepwalk in the escape", k.mood == "sleepwalk", k.mood)
	lv.hands.snow = 5
	_put(k.global_position.x - Level.HOUSE_X + 3.0, 0.0)
	lv._kid_hit("snow", k)
	_check("snow is a snack", k.mood == "munch" and lv._hugs[k].wait > 2.0)
	_run(3.6)
	_check("then he walks on", k.mood in ["sleepwalk", "hug"], k.mood)
	k.set_mood("sleepwalk")
	lv.hands._take("teddy")
	_put(k.global_position.x - Level.HOUSE_X + 1.1, 0.0)
	lv.santa.safe = 3.0
	_run(0.05)
	_check("offers the teddy", lv.hands.offer.get("text", "").begins_with("Give"), lv.hands.offer)
	_use(0.1)
	_check("tucked in and out of the way", k.mood == "asleep" and not lv._hugs.has(k))

func _street() -> void:
	print("Snowman")
	if lv:
		lv.free()
	lv = Level.new()
	add_child(lv)
	lv.set_process(false)
	lv.build(false)
	var had := lv.cookies
	_run(4.0, {x = 1.0}, func(): return not lv.santa.hat_on)
	_check("he takes the hat", not lv.santa.hat_on and lv.thief.state == "snatch", lv.thief.state)
	_run(6.0, {x = 1.0})
	_check("Santa will not leave without it", lv.santa.at.x <= Trap.Thief.GATE + 0.01 and not lv.santa.hat_on, lv.santa.at.x)
	_check("pockets fill with snow outside", lv.hands.snow == 5)
	var tries := 0
	while lv.thief.state != "lost" and tries < 25:
		tries += 1
		_hit(lv.thief, func(): return lv.thief.state in ["ouch", "lost"], 1)
	_check("snowballs get it off him (%d throws)" % tries, lv.thief.state == "lost" and tries <= 12, [tries, lv.thief.knocks])
	_run(8.0, {}, func():
		lv.ctl.x = 0.0
		return true)
	for i in 400:
		var c := _idle()
		c.x = clampf((lv.thief.hat_at().x - lv.santa.at.x) * 2.0, -1.0, 1.0)
		lv.ctl = c
		lv.step(1.0 / 60.0)
		if lv.santa.hat_on:
			break
	_check("touching it puts it back on", lv.santa.hat_on and lv.thief._hat == null)
	_run(6.0, {x = 1.0})
	_check("and then the way is clear", lv.santa.at.x > Trap.Thief.GATE + 1.0, lv.santa.at.x)
	_check("none of it cost a cookie", lv.cookies == had)
	lv.free()
	lv = Level.new()
	add_child(lv)
	lv.set_process(false)
	lv.build(false)
	_run(4.0, {x = 1.0}, func(): return not lv.santa.hat_on)
	var hops := 0
	for i in 60 * 40:  # chase him and jump when he is nearly in reach
		var c := _idle()
		var gap: float = lv.thief.at.x - lv.santa.at.x
		c.x = signf(gap)
		c.jump = lv.santa.grounded and absf(gap) < 2.4 and lv.thief.state in ["land", "taunt", "hop"]
		c.hold = not lv.santa.grounded and lv.santa.vel.y > 0.0
		hops += int(c.jump)
		lv.ctl = c
		lv.step(1.0 / 60.0)
		if lv.thief.state == "lost":
			break
	_check("landing on him works too (%d jumps, %.0f s)" % [hops, lv.run_time], lv.thief.state == "lost" and hops < 14, lv.thief.state)

func _scenes() -> void:
	print("Scenes")
	if lv:
		lv.free()
	lv = Level.new()
	add_child(lv)
	lv.set_process(false)
	lv.build(true)
	lv.santa.place(Vector2(Level.CHIMNEY, lv.house.chimney_top() + 0.1))
	lv.santa.lane = 0.0
	_run(1.0, {}, func(): return lv.state == "down")
	_check("lands in the chimney", lv.state == "down", lv.state)
	_run(2.0)
	_check("stuck until he wriggles", lv.clock < 1.35 and not lv.ask.is_empty(), [lv.clock, lv.ask])
	for i in 2:
		_run(0.1, {jump = true})
	_check("wriggling frees him", lv.ask.is_empty() or lv.ask.text != "Wriggle")
	_run(6.0, {}, func(): return not lv.ask.is_empty())
	_check("the spell waits for his ho ho ho", lv.ask.get("text", "") == "Ho", lv.ask)
	for i in 3:
		_run(0.1, {jump = true})
	_run(4.0, {}, func(): return lv.state == "deliver")
	_check("then everyone sleeps", lv.state == "deliver" and lv.house.kids.all(func(k): return k.mood == "asleep"))
	lv.free()
	lv = Level.new()
	add_child(lv)
	lv.set_process(false)
	lv.build(true)
	lv.santa.place(Vector2(Level.CHIMNEY, lv.house.chimney_top() + 0.1))
	_run(22.0, {}, func(): return lv.state == "deliver")
	_check("both scenes finish on their own", lv.state == "deliver", [lv.state, lv.clock])
	lv.free()
