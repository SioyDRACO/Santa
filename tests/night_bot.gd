extends Node
## Pretend players for the sleepwalker test. After --: a player, how many nights, and which night. "night_bot.tscn -- careful 12 1"

const KINDS := {  # reaction in seconds, how early they step in, how badly they steer, throws snow, walks round traps
	"careful": [0.25, 1.3, 0.0, true, true],
	"middling": [0.5, 0.7, 0.35, false, true],
	"clumsy": [0.85, 0.1, 0.6, false, false],
	"rusher": [0.4, -9.0, 0.2, false, true],  # only cares about presents
	"sniper": [0.35, 1.3, 0.0, true, true],  # stands still and throws while anybody is walking
	"idle": [9.0, -9.0, 0.0, false, false],
}
var n: Night
var who := "middling"
var _k: Array
var _next := 0.0
var _plan := {}
var _wob := 0.0
var _stuck := [0.0, 0.0]
var _last := [Vector2.ZERO, Vector2.ZERO]
var _where := Vector2.ZERO
var _still := 0.0
var _press := 0.0
var _busy := 0.0
var odd := {}

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	who = a[0] if a.size() > 0 else "middling"
	var many := int(a[1]) if a.size() > 1 else 10
	var level := int(a[2]) if a.size() > 2 else 1
	_k = KINDS[who]
	n = load("res://scenes/sleepwalkers.tscn").instantiate()
	n.auto = func(_n): return {move = Vector2.ZERO, dive = false, use = false, tap = false, fire = false, aim = {}}
	add_child(n)
	n.set_process(false)
	var sum := {clean = 0, fled = 0, part = 0, caught = 0, time = 0.0, hits = 0, saved = 0, screams = 0, bumps = 0, snow = 0, long = 0}
	var why := {}
	var began := Time.get_ticks_msec()
	for i in many:
		seed(100 + i * 7 + level * 1000)
		n.begin(level)
		_plan = {}
		_next = 0.0
		var t := 0.0
		while n.state != "over" and t < 240.0:
			t += 1.0 / 60.0
			n.ctl = _think(1.0 / 60.0)
			n.step(1.0 / 60.0)
			_check()
		if n.state != "over":
			sum.long += 1
			print("  night %d never ended: %s placed %d held %s santa %s %s at %s kids %s" % [i, n.state, n.placed, n.held, n.santa.doing, n.santa.brewing, n.santa.p, n.kids.map(func(k): return [k.doing, k.p.snappedf(0.1), k.goal.kind if k.goal else ""])])
			continue
		var r := n.result
		var key: String = r.kind if r.kind != "fled" or r.placed == r.total else "part"
		sum[key] += 1
		for q in ["time", "hits", "saved", "screams", "bumps", "snow"]:
			sum[q] += r[q]
		if r.why != "":
			why[r.why] = why.get(r.why, 0) + 1
	var m := float(maxi(1, many - sum.long))
	print("%-9s night %d x%d: silent %d, got away with all %d, got away with some %d, caught %d, endless %d | %.0f s, hits %.1f, saves %.1f, screams %.1f, bumps %.1f, snow %.1f | woken by %s | odd %s | %.0f s real" % [who, level, many, sum.clean, sum.fled, sum.part, sum.caught, sum.long, sum.time / m, sum.hits / m, sum.saved / m, sum.screams / m, sum.bumps / m, sum.snow / m, why, odd, (Time.get_ticks_msec() - began) / 1000.0])
	get_tree().quit()

func _note(what: String) -> void:
	odd[what] = odd.get(what, 0) + 1

## Things that should never happen.
func _check() -> void:
	if not n.state in ["work", "chase"]:
		return
	for i in 2:
		var k := n.kids[i]
		if k.doing in ["walk", "turn", "chase"] and k.p.distance_to(_last[i]) < 0.02:
			_stuck[i] += 1.0 / 60.0
			if _stuck[i] > 2.5:
				_note("stuck %s %s" % [k.doing, k.p.snappedf(0.5)])
				_stuck[i] = -999.0
		else:
			_stuck[i] = 0.0
			_last[i] = k.p
		if not Rect2(0, -3, 12, 8).has_point(k.p) or is_nan(k.p.x):
			_note("kid outside")
	if not Rect2(0, -3, 12, 8).has_point(n.santa.p) or is_nan(n.santa.p.x):
		_note("santa outside")
	if n.santa.doing == "walk" and n.state in ["work", "chase"] and n.santa.p.distance_to(_where) < 0.02 and (n.ctl.move as Vector2).length() > 0.3:
		_still += 1.0 / 60.0
		if _still > 2.0:
			_note("santa stuck %s" % n.santa.p.snappedf(0.5))
			_still = -999.0
	else:
		_still = 0.0
		_where = n.santa.p

func _none() -> Dictionary:
	return {move = Vector2.ZERO, dive = false, use = false, tap = false, fire = false, aim = {}}

func _think(dt: float) -> Dictionary:
	var c := _none()
	if who == "idle" or not n.state in ["work", "chase"]:
		return c
	_press = maxf(0.0, _press - dt)
	_next -= dt
	if _next <= 0.0:
		_next = _k[0] * randf_range(0.7, 1.3)
		_plan = _decide()
		_wob = randf_range(-1.0, 1.0) * float(_k[2])
	var s := n.santa
	if n.state == "chase" and n.kids.any(func(k): return k.doing == "cling" and k.clock > _k[0]):
		c.dive = _press <= 0.0
		_press = 0.3
		return c
	_busy = maxf(0.0, _busy - dt)
	if _plan.is_empty() or _busy > 0.0:
		return c
	var to_: Vector2 = _plan.at.call()
	if _plan.has("dive") and _press <= 0.0 and to_.distance_to(s.p) < 2.6 and to_.distance_to(s.p) > 0.7:
		c.move = (to_ - s.p).normalized()
		c.dive = true
		_press = 1.0
		return c
	if _plan.has("fire"):
		c.fire = true
		c.aim = n.mark_snare(_plan.fire) if _plan.fire is Snare else n.mark_kid(_plan.fire)
		_plan.erase("fire")
		return c
	if _plan.get("stay", false):
		return c
	var way := to_ - s.p
	if way.length() > 0.7 and _k[4]:
		var path := n.room.route(s.p, to_)
		for q in path:
			if q.distance_to(s.p) > 0.3:
				way = q - s.p
				break
	if _plan.has("use") and s.p.distance_to(to_) < _plan.near and not n.offer.is_empty() and _press <= 0.0:
		c.tap = true
		c.use = true
		_press = 0.25
		_busy = float(_k[0]) * randf_range(0.8, 1.6)  # looks round for the next thing
	if s.p.distance_to(to_) > 0.12:
		c.move = way.normalized().rotated(_wob)
	return c

func _decide() -> Dictionary:
	var s := n.santa
	if n.state == "chase":
		return {at = func(): return Parlour.HEARTH + Vector2(0, -0.2)}
	if s.brewing:
		return {at = func(): return Parlour.WINDOW}
	# Who needs him?
	var worst: Walker = null
	var least := INF
	for k in n.kids:
		if k.goal == null or k.goal.off or not k.doing in ["walk", "stand"]:
			continue
		var time := k.left / k.pace + (0.7 if k.doing == "walk" else 0.7 - k.clock)
		if k.doing == "walk" and k.clock < float(_k[0]) * 2.0:
			continue  # has not noticed yet
		var spare := time - k.p.distance_to(s.p) / 4.6 - float(_k[1])
		if spare < least:
			least = spare
			worst = k
	if worst and least < 0.4:
		var g := worst.goal
		if _k[3] and n.held == "" and g.ready_() and not g.inside(worst.p) and worst.left / worst.pace < 1.9 and n._cool <= 0.0:
			return {at = func(): return worst.p, fire = g, stay = true}
		if who == "sniper":
			return {at = func(): return worst.p, stay = true}
		var plan := {at = func(): return worst.p + worst.way * 0.25}
		if g.heat > 0.35 or (worst.doing == "stand" and worst.p.distance_to(s.p) > 1.6):
			plan.dive = true
		return plan
	if n.held == "teddy":
		return {at = func(): return s.p, use = true, near = 1.0}
	if n.held != "":
		var free := n.spots.filter(func(q): return not q.done)
		free.sort_custom(func(a, b): return a.at.distance_to(s.p) < b.at.distance_to(s.p))
		var q: Dictionary = free[0]
		return {at = func(): return q.at, use = true, near = 1.0}
	var lost := n.loose.filter(func(e): return e.what != "teddy")
	if not lost.is_empty():
		var e: Dictionary = lost[0]
		return {at = func(): return e.p, use = true, near = 0.9}
	if not n.heap.is_empty():
		return {at = func(): return Night.HEAP + Vector2(-0.2, 0.8), use = true, near = 0.9}
	return {at = func(): return Parlour.HEARTH, use = true, near = 0.8}
