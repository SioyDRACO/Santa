extends Node
## Plays whole deliveries headless. skill 1 dodges everything it can; lower skills miss chances like a new player.
## Args: skill=0.6 runs=10 seed=1 again throws=0

var _skill := 1.0
var _sees := {}
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _hold := 0
var _press := 0.0  # until the next thing it does with its hands
var _pull := 0.0  # how long the throw button has been down
var _at := {}  # what it is throwing at
var _throws := true
var _guess := {}  # presents it has already tried on each kid

func _ready() -> void:
	var o := {"skill": "1", "runs": "6", "seed": "1"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_skill = float(o.skill)
	_throws = o.get("throws", "1") == "1"
	var extra := {"wrong": 0, "thrown": 0, "fixed": 0, "candy": 0, "hat": 0.0}
	var wins := 0
	var causes := {}
	var all_hits := {}
	var stuck := 0
	var jumps := 0
	var spare: Array = []
	var times: Array = []
	for i in int(o.runs):
		seed(int(o.seed) * 100 + i)
		_rng.seed = int(o.seed) * 100 + i
		var lv := Level.new()
		add_child(lv)
		lv.set_process(false)
		lv.build(o.has("again"))
		var guard := 0
		var hat := 0.0
		_guess.clear()
		_pull = 0.0
		var trail: Array = []
		while lv.state != "over" and guard < 60 * 180:
			guard += 1
			lv.ctl = _think(lv)
			var was := lv.santa.at
			var mode_was := lv.santa.mode
			var had := lv.cookies
			var vel_was := lv.santa.vel
			lv.step(1.0 / 60.0)
			if not lv.santa.hat_on:
				hat += 1.0 / 60.0
			if o.has("why") and lv.cookies < had:
				var by: Trap = lv.traps_in.filter(func(t): return t.kind == lv.cause)[0]
				print("HIT %s %s x %.1f y %.1f v %.1f,%.1f trap %.1f %s dir %s want %.0f sees %s" % [lv.cause, lv.state, was.x - Level.HOUSE_X, was.y, vel_was.x, vel_was.y, by.at.x - Level.HOUSE_X, by.state, by.get("dir"), lv.ctl.x, _sees.keys().slice(-3).map(func(k): return k + ("+" if _sees[k] else "-"))])
			if mode_was != "scene" and lv.santa.mode != "scene" and absf(lv.santa.at.x - was.x) > 0.6:
				jumps += 1
				print("TELEPORT from %s to %s mode %s" % [was, lv.santa.at, lv.santa.mode])
			if o.has("trace") and guard > int(o.trace) and guard < int(o.trace) + 330 and guard % 5 == 0:
				print("T %.1f,%.1f v %.1f,%.1f %s %s in %.0f j%s g%s" % [lv.santa.at.x - Level.HOUSE_X, lv.santa.at.y, lv.santa.vel.x, lv.santa.vel.y, lv.santa.mode, "gnd" if lv.santa.grounded else "air", lv.ctl.x, int(lv.ctl.jump), lv.traps_in.filter(func(t): return t.kind == "glove")[0].state])
			if guard % 60 == 0:
				trail.append("%s %.1f,%.1f" % [lv.state, lv.santa.at.x - Level.HOUSE_X, lv.santa.at.y])
		if lv.state != "over":
			stuck += 1
			print("STUCK ", trail.slice(-12))
		elif lv.escape_left > 0.0 and lv.cookies > 0:
			wins += 1
			spare.append(roundi(lv.escape_left))
		else:
			causes[lv.cause] = causes.get(lv.cause, 0) + 1
		times.append(roundi(lv.run_time))
		extra.wrong += lv.hands.wrong
		extra.thrown += lv.hands.thrown
		extra.fixed += lv.fixed_n
		extra.candy += lv.candy
		extra.hat += hat / int(o.runs)
		for k in lv.hits:
			all_hits[k] = all_hits.get(k, 0) + lv.hits[k]
		lv.free()
	print("BOT skill=%s wins=%d/%s stuck=%d teleports=%d lost_to=%s hits=%s time=%s spare=%s %s" % [o.skill, wins, o.runs, stuck, jumps, causes, all_hits, times, spare, extra])
	get_tree().quit()

## Decides once per danger whether the player notices it.
func _notices(key: String) -> bool:
	if not _sees.has(key):
		_sees[key] = _rng.randf() < _skill
	return _sees[key]

func _forget(key: String) -> void:
	_sees.erase(key)

func _think(lv: Level) -> Dictionary:
	var s := lv.santa
	var x := s.at.x
	var c := {x = 0.0, jump = false, hold = false, down = false}
	_hold = maxi(0, _hold - 1)
	var jump := false
	_press -= 1.0 / 60.0
	if not lv.ask.is_empty():  # a scene is waiting for the button
		if _press <= 0.0:
			_press = _rng.randf_range(0.15, 0.3) + (1.0 - _skill) * 0.5
			c.jump = true
		return c
	if lv.state == "street":
		if not s.hat_on:
			var th := lv.thief
			var gap := th.hat_at().x - x
			if th.state == "lost":
				c.x = clampf(gap * 2.0, -1.0, 1.0)
			elif th.state != "snatch":
				c.x = signf(gap) if absf(gap) > 4.5 else 0.0
				_aim(lv, c, th.aims()[0])
			return c
		if s.at.y > 6.0 or (not s.grounded and absf(x - Level.PENGUIN) < 3.5 and s.at.y > 2.6):
			c.x = clampf((Level.CHIMNEY - x) * 1.5, -1.0, 1.0)
			if s.grounded and absf(Level.CHIMNEY - x) < 1.6:
				jump = true
		else:
			c.x = signf(Level.PENGUIN - x) if absf(Level.PENGUIN - x) > 0.15 else 0.0
			if s.grounded and absf(Level.PENGUIN - x) < 1.6:
				jump = true
	elif lv.state in ["deliver", "escape"]:
		var g := Vector2(Level.CHIMNEY, 0)
		var busy := false  # standing still to do something
		if lv.state == "deliver":
			var h := lv.hands
			var sp := {}
			for q in lv._spots:
				if not q.done and not q.busy:
					sp = q
					break
			if not sp.is_empty():
				var want: String = sp.want
				if not _notices("letter" + sp.who):  # did not read the letter, so it guesses
					var tried: Array = _guess.get(sp.who, [])
					var left := Hands.GIFTS.filter(func(k): return not k in tried and k in h.gifts_left() + h.loose.map(func(e): return e.kind))
					if left.is_empty():
						_guess.erase(sp.who)
					else:
						want = left[0]
				g = sp.at
				var lost := h.loose.filter(func(e): return e.kind == want)
				if not want in h.gifts_left() and not lost.is_empty():
					g = lost[0].at
					if absf(g.x - x) < 0.9 and absf(g.y - s.at.y) < 1.0:
						c.using = lost[0].rest and _tap()
						busy = true
				elif absf(g.x - x) < 1.0 and absf(g.y - s.at.y) < 0.5:
					busy = true
					if _press <= 0.0:
						_press = 0.12 + 0.3 * (1.0 - _skill)
						if h.held != want:
							c.swap = 1
						else:
							c.using = true
							_guess[sp.who] = _guess.get(sp.who, []) + [want]
		if s.bucket_left > 0 and s.grounded:
			jump = true
		var to := signf(g.x - x) if absf(g.x - x) > 0.2 else 0.0
		if absf(g.y - s.at.y) < 0.7 and g.y > 0.3 and g.y < 4.4:
			c.x = to
		elif g.y > 2.0:
			c.x = {low = 1.0, land_up = -1.0, land_down = -1.0, high = to}[lv._flight]
		else:
			c.x = {low = to, land_up = -1.0, land_down = -1.0, high = 1.0}[lv._flight]
		if busy and absf(g.x - x) < 0.7:
			c.x = 0.0
		if _throws and not busy and lv.hands.snow > 0 and lv.hands.held == "" and s.grounded:
			for t in lv.traps_in:
				var d := (t.at.x - x) * signf(c.x)
				if t.kind in ["glove", "vacuum", "toaster", "marbles", "present", "train"] and t.stun <= 0.0 and not t.off and d > 2.5 and d < 6.5 and absf(t.at.y - s.at.y) < 1.0 and not t.aims().is_empty() and _notices("snow%s%d" % [t.kind, int(lv.clock / 6.0)]):
					_aim(lv, c, t.aims()[0])
					break
		for t in lv.traps_in:
			c = _dodge(lv, t, c)
		if c.jump:
			jump = true
	# Weaker players dither and jump for no reason.
	_wait -= 1.0 / 60.0
	if _wait < -1.5 and _rng.randf() > _skill:
		_wait = _rng.randf_range(0.1, 0.7)
	elif _wait < -1.5:
		_wait = -0.5
	if _wait > 0.0:
		c.x = 0.0
		if _rng.randf() < 0.01:
			jump = true
	if jump and s.grounded and s.mode != "scene":
		_hold = 24
		c.jump = true
	if s.mode == "held":
		c.jump = _rng.randf() < 0.2
	c.hold = _hold > 0
	return c

## Taps the use key: down one frame, up the next few.
func _tap() -> bool:
	if _press > 0.0:
		return false
	_press = 0.2
	return true

## Pulls back, then lets go, missing by more the clumsier it is.
func _aim(lv: Level, c: Dictionary, q: Dictionary) -> void:
	_pull += 1.0 / 60.0
	var off := (1.0 - _skill) * 0.9
	c.aim = lv._lead(q) + Vector3(sin(lv._t * 7.0) * off, cos(lv._t * 9.0) * off * 0.6, 0)
	c.firing = _pull < 0.3 + 0.35 * (1.0 - _skill)
	if _pull > 0.55 + 0.5 * (1.0 - _skill):
		_pull = 0.0

func _dodge(_lv: Level, t: Trap, c: Dictionary) -> Dictionary:
	var s := _lv.santa
	var d := t.at.x - s.at.x
	if absf(s.at.y - t.at.y) > 2.4:
		return c
	match t.kind:
		"train":
			var tr := t as Trap.Train
			var closing: float = s.vel.x - tr.dir * 2.9
			if signf(d) == signf(closing) and absf(d) < 1.75 + absf(closing) * 0.1 and s.grounded and s.at.y < 0.5:
				if _notices("train%d" % int(t.t * 0.0 + tr.x * 0.0 + _lv.clock)):
					c.jump = true
		"bucket":
			if t.state == "idle" and signf(d) == signf(c.x) and absf(d) < 1.15 and s.grounded and _notices("bucket%s" % _lv.state):
				c.jump = true
		"glove":
			var gl := t as Trap.Glove
			if signf(d) != signf(c.x) or absf(d) > 5.4 or not s.grounded:
				return c
			var k := "glove%d%s" % [int(_lv.clock / 4.0), _lv.state]
			if not _notices(k):
				if absf(d) < 1.5 and s.grounded:
					c.jump = true
				return c
			if t.state in ["wind", "punch"] and absf(d) < 1.8:
				c.jump = true  # close enough to go over the top
			elif t.state == "wind" and t.t < 0.2:
				pass
			elif t.state == "wind" and (gl.dir == -signf(d) or _lv.angry):
				c.x = -signf(d) if absf(d) < 4.3 else 0.0
			elif t.state == "punch":
				c.x = 0.0 if absf(d) > 4.3 else -signf(d)
			elif absf(d) < 1.7 and s.grounded:
				c.jump = true
		"marbles":
			if signf(d) == signf(c.x) and absf(d) < 1.75 and s.grounded and _notices("marbles%d%s" % [int(_lv.clock / 5.0), _lv.state]):
				c.jump = true
		"vacuum":
			var va := t as Trap.Vacuum
			if signf(d) == signf(c.x) and absf(d) < 2.0 + (0.4 if va.dir == -signf(d) else -0.2) and s.grounded and _notices("vac%d%s" % [int(_lv.clock / 3.0), _lv.state]):
				c.jump = true
		"present":
			var pr := t as Trap.Surprise
			if (pr.state == "punch" or (pr.state == "wind" and absf(d) > 1.0)) and signf(d) == signf(c.x) and absf(d) < 1.6 and _notices("pres%d%s" % [int(_lv.clock / 3.0), _lv.state]):
				c.x = 0.0 if absf(d) > 0.9 else -signf(d)
		"bauble":
			var ba := t as Trap.Bauble
			if ba.state == "roll" and ba.dir == -signf(d) and absf(d) < 2.3 and absf(ba.p.y - s.at.y) < 1.4 and s.grounded and _notices("ball%d" % int(_lv.clock)):
				c.jump = true
		"toaster":
			# Take the first direction that is clear of every landing toast.
			for go in [c.x, signf(c.x), 0.0, -1.0, 1.0]:
				var clear := true
				for e in (t as Trap.Toaster)._fly:
					if e.age < 1.05 and _notices("toast%d" % e.node.get_instance_id()):
						var then: float = s.at.x + go * (2.4 if s.syrup else 6.0) * (1.05 - e.age)
						if absf((e.ring as Node3D).position.x - then) < 0.8:
							clear = false
				if clear:
					c.x = go
					break
	return c
