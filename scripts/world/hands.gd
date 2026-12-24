class_name Hands
extends Node3D
## Everything Santa does with his hands: carry, put down, throw, pick up, and switch traps off.
## Runs without rendering, like the rest of the level, so tests can use it too.

const POCKET := 5
const G := 22.0
const GIFTS := ["guitar", "dino", "bike"]
const NAMES := {"guitar": "guitar", "dino": "dinosaur", "bike": "bicycle", "yarn": "yarn", "teddy": "teddy"}
const MODELS := {"guitar": "wrap_guitar", "dino": "wrap_dino", "bike": "wrap_bike", "yarn": "yarnball", "teddy": "teddy"}
## How each thing sits in his arms: place on his body, turn in degrees, size.
const CARRY := {
	"guitar": [Vector3(0.42, 0.3, 0.6), Vector3(-6, 8, 62), 0.95], "dino": [Vector3(0, 0.0, 0.72), Vector3(-6, 24, 6), 0.92], "bike": [Vector3(0, 0.02, 0.68), Vector3(-10, 6, 9), 0.9],
	"yarn": [Vector3(0, 0.24, 0.6), Vector3.ZERO, 1.5], "teddy": [Vector3(0, 0.12, 0.62), Vector3(-4, 0, 0), 0.95],
}
var lv: Level
var sack: Array[String] = []
var held := ""  # a present, "yarn", "teddy", or nothing
var snow := 0
var loose: Array[Dictionary] = []  # things lying or tumbling about
var shots: Array[Dictionary] = []  # snowballs in the air
var offer := {}  # what the use key would do right now
var using := 0.0  # how far through holding it he is
var aim := Vector3.ZERO
var aiming := false
var dry := 0.0  # just tried to throw with empty pockets
var thrown := 0
var last_throw := -9.0
var tossed := 0  # presents delivered through the air
var swaps := 0
var wrong := 0
var _doing = null
var _wait_up := false
var _cool := 0.0
static var _ball: Mesh

func fill_sack() -> void:
	sack.assign(GIFTS)

func is_gift(kind: String) -> bool:
	return kind in GIFTS

## Presents not yet delivered, in a fixed order, so swapping always goes round the same way.
func gifts_left() -> Array:
	return GIFTS.filter(func(g): return g in sack or g == held)

## One step of play. Returns the controls Santa should follow, which stop his feet while he works.
func step(dt: float, ctl: Dictionary) -> Dictionary:
	var s := lv.santa
	_cool = maxf(0.0, _cool - dt)
	dry = maxf(0.0, dry - dt * 2.5)
	if not lv.inside and s.grounded and s.ground.get("kind", "") == "snow":
		snow = POCKET  # the whole street is made of ammunition
	if ctl.get("swap", 0) != 0 and lv.inside:
		swap(ctl.swap)
	aim = ctl.get("aim", Vector3.ZERO)
	var free := s.mode == "play" and s.bucket_left == 0
	if ctl.get("firing", false) and free and _cool <= 0.0:
		aiming = true
		if absf(s.vel.x) < 1.0:
			s.facing = 1 if aim.x > s.at.x else -1
	elif aiming:
		aiming = false
		if free:
			throw()
	offer = _best() if s.mode == "play" and not aiming and s.bucket_left == 0 else {}
	var out := ctl
	if not ctl.get("using", false):
		_wait_up = false
	if offer.is_empty() or _wait_up or not ctl.get("using", false) or (offer.time > 0.0 and not s.grounded):
		using = maxf(0.0, using - dt * 3.0)
	elif offer.time == 0.0:
		_wait_up = true
		offer.act.call()
		offer = {}
	else:
		if _doing != offer.id:
			_doing = offer.id
			using = 0.0
		using += dt / offer.time
		out = {x = 0.0, jump = false, hold = false, down = false}
		s.work = 0.15
		if using >= 1.0:
			using = 0.0
			_wait_up = true
			offer.act.call()
			offer = {}
	_tumble(dt)
	_fly(dt)
	return out

# ---------------------------------------------------------------- what he could do here
func _near(x: float, y: float, reach: float, tall := 1.2) -> float:
	var s := lv.santa
	return absf(s.at.x - x) if absf(s.at.x - x) < reach and absf(s.at.y - y) < tall else INF

func _best() -> Dictionary:
	var best := {}
	var low := INF
	for o: Dictionary in _offers():
		var score: float = o.rank + o.d
		if score < low:
			low = score
			best = o
	return best

func _offers() -> Array:
	var out := []
	var s := lv.santa
	for e in loose:
		var d := _near(e.at.x, e.at.y, 1.15)
		if d < INF and e.t > 0.45 and e.wait <= 0.0 and e.mad <= 0.0:
			out.append({id = e, at = Vector3(e.at.x, e.at.y + 1.25, 0.5), text = "Pick up the " + NAMES[e.kind], time = 0.0, act = _pick.bind(e), d = d, rank = -0.2 if is_gift(e.kind) else (0.0 if not is_gift(held) else 1.5)})
	if not lv.inside:
		return out
	for sp: Dictionary in lv._spots:
		var d := _near(sp.at.x, sp.at.y, 1.3)
		if sp.done or d == INF or sp.busy:
			continue
		var up := Vector3(sp.at.x, sp.at.y + 2.75, 0.5)
		if is_gift(held):
			out.append({id = sp, at = up, text = "Put down the " + NAMES[held], time = 0.0, act = _place.bind(sp), d = d, rank = -1.0})
		elif not sack.is_empty():
			out.append({id = sp, at = up, text = "Open the sack", time = 0.0, act = swap.bind(1), d = d, rank = 0.5})
	if held == "teddy":
		for k: Kid in lv._hugs:
			if k.mood in ["sleepwalk", "munch"]:
				var d := _near(k.global_position.x, k.position.y, 1.5)
				if d < INF:
					out.append({id = k, at = k.global_position + Vector3(0, 1.9, 0.4), text = "Give %s the teddy" % k.who, time = 0.0, act = _cuddle.bind(k), d = d, rank = -2.0})
	for tr in lv.traps_in:
		var f := tr.fix()
		if f.is_empty() or tr.off:
			continue
		var d := _near(f.at.x, tr.at.y, f.reach, f.get("tall", 1.2))
		if d < INF:
			out.append({id = tr, at = f.at, text = f.text, time = f.time, act = _fix.bind(tr), d = d, rank = 0.0, risky = true})
	for q: Vector2 in lv.drifts:
		var d := _near(q.x, q.y, 1.1)
		if d < INF and snow < POCKET:
			out.append({id = q, at = Vector3(q.x, q.y + 1.8, 0.4), text = "Make snowballs", time = 0.3, act = _scoop, d = d, rank = 0.0 if snow < 3 else 0.6})
	if lv._snack.visible and lv.cookies < lv._full:
		var d := _near(Level.HOUSE_X + lv.house.def.cookies[0], Houses.FLOOR, 1.0)
		if d < INF:
			out.append({id = "snack", at = lv._snack.global_position + Vector3(0, 0.95, 0.5), text = "Eat the cookie", time = 0.4, act = lv.eat_snack, d = d, rank = 0.0})
	if lv._pet_wait <= 0.0 and held == "":
		var d := _near(lv.house.puppy.global_position.x, 0.0, 1.0)
		if d < INF:
			out.append({id = "puppy", at = lv.house.puppy.global_position + Vector3(0, 1.35, 1.0), text = "Pet the puppy", time = 0.6, act = lv.pet_puppy, d = d, rank = 0.4})
	return out

func _fix(tr: Trap) -> void:
	tr.off = true
	tr.warn = 0.0
	tr.fixed()
	lv.fixed_n += 1
	lv.quip(Houses.SMUG.get(tr.kind, "all done."), 0.3)
	lv.fx.puff(tr.at_3d(0.9, 0.5), Color("ffe3a8"), 14, 2.4, 0.22, 0.7, 0.0)

## A thrown toy found somebody who wants it.
func use_up(kind: String, near: Vector2) -> void:
	for e in loose:
		if e.kind == kind and near.distance_to(e.at) < 3.0:
			loose.erase(e)
			(e.node as Node3D).queue_free()
			return

func _scoop() -> void:
	snow = POCKET
	Sfx.play("scoop", 0)
	lv.fx.puff(lv.santa.position + Vector3(0, 0.4, 0.4), Color.WHITE, 12, 2.0, 0.3, 0.5, 2.0)

func _cuddle(k: Kid) -> void:
	_let_go()
	lv.tuck_in(k)

# ---------------------------------------------------------------- holding
func _take(kind: String) -> void:
	held = kind
	sack.erase(kind)
	lv.santa.carry(MODELS[kind], CARRY[kind])
	lv.santa.squash(0.14)

func _let_go() -> void:
	held = ""
	lv.santa.empty_hands()

## Takes out the next present, or puts them all away after the last one.
func swap(dir := 1) -> void:
	if lv.santa.mode != "play":
		return
	if held != "" and not is_gift(held):
		_drop(Vector2(lv.santa.facing * 1.5, 3.0))
	var all := gifts_left()
	if all.is_empty():
		return
	var i := all.find(held)
	var n := posmod(i + 1 + dir, all.size() + 1) - 1
	if held != "":
		sack.append(held)
		_let_go()
	swaps += 1
	if n >= 0:
		_take(all[n])
		Sfx.play("paper", -8, 0.1)
	else:
		Sfx.play("squelch", -14)

func _pick(e: Dictionary) -> void:
	loose.erase(e)
	(e.node as Node3D).queue_free()
	if is_gift(held):
		sack.append(held)
		_let_go()
	elif held != "":
		_drop(Vector2(-lv.santa.facing * 2.0, 3.0))
	_take(e.kind)
	Sfx.play("paper" if is_gift(e.kind) else "pop", -6, 0.1)

func _drop(v: Vector2) -> void:
	var kind := held
	_let_go()
	add_loose(kind, lv.santa.at + Vector2(lv.santa.facing * 0.4, 0.8), v)

## Something hit him, so whatever he was carrying goes flying.
func fumble() -> void:
	aiming = false
	using = 0.0
	if held != "":
		_drop(Vector2(randf_range(-3.0, 3.0), 8.5))

func add_loose(kind: String, at: Vector2, v := Vector2.ZERO) -> Dictionary:
	var n := Mats.model(MODELS[kind])
	n.scale = Vector3.ONE * (1.35 if kind == "yarn" else 1.0)
	n.top_level = true
	add_child(n)
	var e := {kind = kind, node = n, at = at, v = v, z = 0.0, rest = false, t = 0.0, mad = 0.0, wait = 0.0, spot = {}, roll = 0.0, turn = randf_range(-0.5, 0.5), was = null, no = {}}
	loose.append(e)
	return e

func _place(sp: Dictionary) -> void:
	var kind := held
	_let_go()
	lv.santa.squash(-0.22)
	lv.santa.work = 0.3
	if sp.want == kind:
		lv.gift_in(sp, kind)
		return
	sp.busy = true
	Sfx.play("put", 0)
	var e := add_loose(kind, sp.at)
	e.rest = true
	e.wait = 0.55
	e.spot = sp

# ---------------------------------------------------------------- throwing
func hand() -> Vector3:
	var s := lv.santa
	return Vector3(s.at.x + 0.3 * s.facing, s.at.y + 1.3, s.lane + 0.4)

## The push that lands something on a point, up to the strength of his arm.
func launch(from: Vector3, to: Vector3, heavy: bool) -> Vector3:
	var d := to - from
	var far := Vector2(d.x, d.y).length()
	var fly := clampf(far / (10.0 if heavy else 17.0), 0.3 if heavy else 0.14, 0.75)
	var v := Vector3(d.x / fly, d.y / fly + 0.5 * G * fly, d.z / fly)
	var most := 15.0 if heavy else 22.0
	var n := Vector2(v.x, v.y).length()
	return v * minf(1.0, most / maxf(0.01, n))

func throw() -> void:
	var s := lv.santa
	var from := hand()
	if held != "":
		var kind := held
		var v := launch(from, aim, true)
		_let_go()
		var e := add_loose(kind, Vector2(from.x, from.y - 0.4), Vector2(v.x, v.y))
		e.roll = -signf(v.x) * 7.0
		Sfx.play("throw", -2)
	elif snow > 0:
		snow -= 1
		thrown += 1
		var n := snowball(1.0)
		n.position = from
		add_child(n)
		shots.append({node = n, p = from, v = launch(from, aim, false), t = 0.0})
		last_throw = lv._t
		Sfx.play("throw", -4, 0.1)
	else:
		dry = 1.0
		Sfx.play("click", -8)
		return
	_cool = 0.22
	s.toss()

static func snowball(size: float) -> MeshInstance3D:
	if _ball == null:
		var m := SphereMesh.new()
		m.radius = 0.15
		m.height = 0.3
		m.radial_segments = 20
		m.rings = 12
		m.material = Mats.textured("snow", Color.WHITE, 0.9)
		_ball = m
	var n := MeshInstance3D.new()
	n.mesh = _ball
	n.scale = Vector3.ONE * size
	return n

func _fly(dt: float) -> void:
	for e in shots.duplicate():
		e.t += dt
		e.v.y -= G * dt
		e.p += e.v * dt
		(e.node as Node3D).position = e.p
		(e.node as Node3D).rotation += Vector3(3, 0, 9) * dt
		var hit := _strikes(e.p, 0.12)
		if not hit.is_empty():
			hit.hit.call("snow")
		if not hit.is_empty() or _solid(e.p) or e.t > 3.0:
			lv.fx.puff(e.p + Vector3(0, 0, 0.2), Color.WHITE, 16, 3.2, 0.42, 0.55, 3.0)
			Sfx.play("snowhit", -3 if not hit.is_empty() else -9, 0.12)
			(e.node as Node3D).queue_free()
			shots.erase(e)

func _strikes(p: Vector3, r: float) -> Dictionary:
	for q: Dictionary in lv.targets():
		if Vector2(q.at.x - p.x, q.at.y - p.y).length() < q.r + r and absf(q.at.z - p.z) < 1.5:
			return q
	return {}

func _solid(p: Vector3) -> bool:
	var sp := lv.santa.space
	if p.y < 0.04 or (lv.inside and p.z < -2.9):
		return true
	for w in sp.walls:
		if w.has_point(Vector2(p.x, p.y)):
			return true
	if not lv.inside:
		for f in sp.floors:
			if f.kind == "roof" and p.x > f.a.x and p.x < f.b.x and p.z < 1.6 and p.y < Space2.height(f, p.x) and p.y > Space2.height(f, p.x) - 0.8:
				return true
	return false

## Presents and toys bounce about on the same floors Santa runs on.
func _tumble(dt: float) -> void:
	var s := lv.santa
	for e in loose.duplicate():
		e.t += dt
		if is_gift(e.kind) and (e.at.y < -1.0 or e.at.x < Level.HOUSE_X - 0.5 or e.at.x > Level.HOUSE_X + lv.house.width + 0.5 or (e.t > 25.0 and e.rest and e.wait <= 0.0)):
			loose.erase(e)  # lost or forgotten, so it finds its own way back to the sack
			lv.fx.puff(Vector3(e.at.x, e.at.y + 0.5, 0.4), Color("ffe08a"), 12, 2.0, 0.3, 0.6)
			(e.node as Node3D).queue_free()
			sack.append(e.kind)
			continue
		if e.wait > 0.0:
			e.wait -= dt
			if e.wait <= 0.0:
				_reject(e)
		elif not e.rest:
			e.v.y = maxf(e.v.y - 26.0 * dt, -24.0)
			var r := s.space.move(e.at, e.v * dt, 0.25, 0.4, false, false)
			e.at = r.p
			if r.side != 0:
				e.v.x *= -0.4
			if r.head:
				e.v.y = 0.0
			var f: Dictionary = r.floor
			if not f.is_empty() and e.v.y <= 0.0:
				if f.kind in ["train", "cat"]:
					e.v = Vector2(3.0 if e.at.x > (f.a.x + f.b.x) * 0.5 else -3.0, 7.0)
				elif f.bounce > 0.0:
					e.v.y = f.bounce * 0.7
				elif e.v.y < -4.0:
					e.v = Vector2(e.v.x * 0.6, e.v.y * -0.32)
					Sfx.play("put", -4, 0.1)
				elif e.kind == "yarn" and absf(e.v.x) > 0.6:
					e.v = Vector2(e.v.x * (1.0 - 1.1 * dt), 0.0)
				else:
					e.v = Vector2.ZERO
					e.rest = true
			e.z = move_toward(e.z, Level.FAR if f.get("kind", "") == "stairs_far" else 0.0, dt * 6.0)
			if e.mad > 0.0:
				e.mad -= dt
				if s.hittable() and Rect2(e.at - Vector2(0.3, 0.0), Vector2(0.6, 0.7)).intersects(s.rect()):
					e.mad = 0.0
					lv.bump(Vector2(signf(e.v.x) * 6.0, 6.5), "NOPE!", "bonk")
					e.v = Vector2(e.v.x * -0.3, 4.0)
			elif e.v.length() > 3.0:
				var hit := _strikes(Vector3(e.at.x, e.at.y + 0.3, e.z), 0.3)
				if not hit.is_empty() and not is_same(hit.id, e.was):
					e.was = hit.id
					hit.hit.call(e.kind)
			if e.mad <= 0.0 and is_gift(e.kind) and e.v.y <= 0.0:
				for sp: Dictionary in lv._spots:
					if not sp.done and not sp.busy and not is_same(sp, e.no) and absf(e.at.x - sp.at.x) < 0.8 and absf(e.at.y - sp.at.y) < 0.35:
						if sp.want == e.kind:
							loose.erase(e)
							(e.node as Node3D).queue_free()
							lv.gift_in(sp, e.kind, true)
						else:
							sp.busy = true
							e.rest = true
							e.wait = 0.45
							e.spot = sp
						break

## The kid wanted something else, and says so with their whole arm.
func _reject(e: Dictionary) -> void:
	var s := lv.santa
	var sp: Dictionary = e.spot
	sp.busy = false
	wrong += 1
	var d := s.at + Vector2(0, 0.7) - (e.at as Vector2)
	var fly := clampf(absf(d.x) / 9.0, 0.32, 0.6)
	e.v = Vector2(d.x / fly, d.y / fly + 13.0 * fly)
	e.at += Vector2(0, 0.1)
	e.rest = false
	e.mad = 1.2
	e.spot = {}
	e.no = sp  # once is enough
	Sfx.play("boing", -2)
	Sfx.play("sulk", -4)
	lv.fx.say((Houses.WRONG.pick_random() as String).replace("%s", NAMES[sp.want]), Vector3(sp.at.x, sp.at.y + 1.0, 0.4), "dream", 2.4)

# ---------------------------------------------------------------- looks
func looks(dt: float) -> void:
	for e in loose:
		var n: Node3D = e.node
		n.position = Vector3(e.at.x, e.at.y, e.z)
		if e.wait > 0.0:  # shivers before it comes back
			n.rotation = Vector3(0, e.turn, sin(e.t * 50.0) * 0.1)
		elif not e.rest:
			n.rotation.z += (e.roll if e.roll != 0.0 else -e.v.x * 1.6) * dt
		else:
			n.rotation = Vector3(0, lerp_angle(n.rotation.y, e.turn, dt * 9.0), lerp_angle(n.rotation.z, 0.0, dt * 12.0))
