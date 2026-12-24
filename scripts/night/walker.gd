class_name Walker
extends Kid
## A kid asleep on their feet, on the way to one of their own traps. Awake, the same kid is after Santa.

const R := 0.3
const REARM := 2.4
const CUDDLE := 12.0

var night: Night
var seat := Vector3.ZERO  # where they fell asleep
var floor_at := Vector2.ZERO  # and where their feet land when they get up
var p := Vector2.ZERO
var way := Vector2.DOWN  # which way they are facing on the floor
var doing := "sit"  # sit, rise, walk, stand, turn, rearm, munch, cuddle, bonked, wake, chase, tangled, cling
var goal: Snare
var last: Snare
var first := ""  # where they always go to begin with
var path := PackedVector2Array()
var left := 0.0  # metres to go
var clock := 0.0
var pace := 0.9
var high := 0.0
var _for := 1.4
var _hush := 0.0  # just bumped, so not again yet
var _fed := 0.0
var _side := 1.0
var _was := ""
var _teddy: Node3D
var _fly := Vector2.ZERO
var _vy := 0.0
var _think := 0.0
var _ride: Snare

func sit_at(at: Vector3, feet: Vector2, facing_: Vector2) -> void:
	seat = at
	floor_at = feet
	p = Vector2(at.x, at.z)
	high = at.y
	way = facing_
	rotation.y = atan2(way.x, way.y)
	to("sit")
	_place()

func to(s: String) -> void:
	doing = s
	clock = 0.0

func dozing() -> bool:
	return not doing in ["wake", "chase", "tangled", "cling", "bonked"]

## Out and about, so a trap could get them.
func about() -> bool:
	return doing in ["walk", "stand", "turn", "munch", "chase"]

## How close they are to getting hurt, 0 to 1.
func danger() -> float:
	if goal == null or goal.off or not doing in ["walk", "stand"]:
		return 0.0
	return 1.0 if doing == "stand" else clampf(1.0 - (left - 0.3) / 2.3, 0.0, 1.0)

# ---------------------------------------------------------------- asleep
func choose() -> void:
	if first != "":
		var want := first
		first = ""
		head_for(night.snares.filter(func(s): return s.kind == want)[0])
		return
	var all := night.snares.filter(func(s): return s != last)
	var best: Array = all.filter(func(s): return not night.kids.any(func(k): return k != self and k.goal == s and k.doing in ["walk", "stand", "rearm"]) and s.bait(p).distance_to(p) > 2.6)
	if not best.is_empty():
		all = best
	head_for(all.pick_random())

func head_for(s: Snare) -> void:
	goal = s
	last = s
	path = night.room.route(p, s.bait(p))
	_measure()
	to("walk")

func _measure() -> void:
	left = 0.0
	var a := p
	for q in path:
		left += a.distance_to(q)
		a = q

## Bounces off something soft and red, and wanders off the way it sent them.
func nudge(d: Vector2, long := 1.5) -> void:
	way = d.normalized() if d.length() > 0.01 else -way
	_for = long * randf_range(0.85, 1.2)
	_hush = 0.55
	path.clear()
	goal = null
	to("turn")

func can_bump() -> bool:
	return _hush <= 0.0 and doing in ["walk", "stand", "turn", "munch", "rearm"]

func feed() -> bool:
	if _fed > 0.0 or not doing in ["walk", "stand", "turn"]:
		return false
	_fed = 9.0
	_was = doing
	to("munch")
	return true

func cuddle() -> void:
	path.clear()
	goal = null
	_teddy = Mats.model("teddy")
	_teddy.position = Vector3(0, 0.12, 0.3)
	_teddy.scale = Vector3.ONE * 0.75
	(_parts.Body as Node3D).add_child(_teddy)
	to("cuddle")

func think(dt: float) -> void:
	clock += dt
	_hush = maxf(0.0, _hush - dt)
	_fed = maxf(0.0, _fed - dt)
	match doing:
		"rise":  # hops down, still asleep
			if high > 0.0 or p.distance_to(floor_at) > 0.02 and seat != Vector3.ZERO:
				var k := clampf((clock - 0.35) / 0.45, 0.0, 1.0)
				p = Vector2(seat.x, seat.z).lerp(floor_at, k)
				high = seat.y * (1.0 - k * k) + 0.3 * sin(k * PI)
				if k >= 1.0:
					high = 0.0
					seat = Vector3.ZERO
					Sfx.play("patter", -14)
			if clock > 1.1:
				choose()
		"walk":
			_follow(dt, pace)
			if path.is_empty():
				to("rearm" if goal.off else "stand")
		"stand":  # dreaming on the spot, until the trap gets them
			way = way.lerp(goal.toward(p), minf(1.0, dt * 3.0))
			if goal.off:
				to("rearm")
			elif clock > goal.patience:
				choose()
		"turn":
			_wander(dt)
			if clock > _for:
				choose()
		"munch":
			if clock > 2.1:
				if _was == "walk" and goal:
					head_for(goal)
				else:
					choose()
		"rearm":  # even asleep, they know how it works
			way = way.lerp(goal.toward(p), minf(1.0, dt * 6.0))
			if not goal.off:
				choose()
			elif clock > REARM:
				goal.arm()
				night.rearmed(self, goal)
				choose()
		"cuddle":
			if clock > CUDDLE:
				_teddy.queue_free()
				night.drop_teddy(p + Vector2(0.5, 0.2))
				seat = Vector3.ZERO
				to("rise")
		"bonked", "wake":
			if seat != Vector3.ZERO:  # off the sofa in one go
				var k := minf(1.0, clock / 0.5)
				p = Vector2(seat.x, seat.z).lerp(floor_at, k)
				high = seat.y * (1.0 - k) + 0.4 * sin(k * PI)
			elif doing == "bonked":
				_tumble(dt)
			if clock > (1.15 if doing == "bonked" else 0.6) and (high <= 0.0 or seat != Vector3.ZERO):
				seat = Vector3.ZERO
				high = 0.0
				to("chase")
				night.shout(self)
		"chase":
			_chase(dt)
		"tangled":
			_tangle(dt)
		"cling":
			p = night.santa.p - night.santa.ahead() * 0.42 + Vector2(night.santa.ahead().y, -night.santa.ahead().x) * 0.22 * _side
			way = night.santa.ahead()
			if clock > 2.6:
				night.caught()
	_place()

func _place() -> void:
	position = Vector3(p.x, high, p.y)
	if way.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.y), 0.16)

func _follow(dt: float, speed: float) -> void:
	var go := speed * dt
	while go > 0.0 and not path.is_empty():
		var d := path[0] - p
		var far := d.length()
		if far > 0.02:
			way = way.lerp(d / far, minf(1.0, dt * 7.0)).normalized()
		if far <= go:
			p = path[0]
			path.remove_at(0)
			go -= far
		else:
			p += d / far * go
			go = 0.0
	_measure()

func _wander(dt: float) -> void:
	p = night.room.push(p + way * pace * 1.25 * dt, R)
	if night.room.bump != Vector2.ZERO:  # bonk, gently, and along the wall
		way = way.bounce(night.room.bump).normalized()

# ---------------------------------------------------------------- awake
func _chase(dt: float) -> void:
	var s := night.santa
	_think -= dt
	if _think <= 0.0:
		_think = 0.3
		var to_ := s.p + s.v * 0.25
		if _side < 0.0 and s.p.distance_to(p) > 2.6:  # one of them has worked out where he is going
			to_ = Parlour.HEARTH + (s.p - Parlour.HEARTH).limit_length(1.5)
		path = night.room.route(p, to_)
	_follow(dt, night.chase_pace)
	if s.p.distance_to(p) < R + Saver.R + 0.08 and s.able():
		night.grabbed(self)

func cling_on() -> void:
	path.clear()
	to("cling")

func shaken(d: Vector2) -> void:
	_fly = d * 4.0
	_vy = 3.4
	_ride = null
	to("tangled")

## Their own trap gets them too.
func tangle(s: Snare, d: Vector2) -> void:
	path.clear()
	_ride = s if s.kind == "train" else null
	_fly = d * {"glove": 7.5, "marbles": 5.5, "toast": 0.0, "train": 0.0}[s.kind]
	_vy = {"glove": 4.4, "marbles": 0.0, "toast": 2.6, "train": 0.0}[s.kind]
	to("tangled")

func _tangle(dt: float) -> void:
	_tumble(dt)
	if clock > 1.7 and high <= 0.0 and _ride == null:
		p = night.room.push(p, R)
		to("chase")

func _tumble(dt: float) -> void:
	if _ride:
		p = (_ride as Snare.Rails).front()
		high = 0.35
		way = (_ride as Snare.Rails).heading()
		if clock > (0.9 if doing == "bonked" else 2.0):
			_ride = null
			_fly = (p - Parlour.TREE).normalized() * 3.4
			_vy = 3.0
			clock = 0.0
		return
	_vy -= 15.0 * dt
	high = maxf(0.0, high + _vy * dt)
	if high <= 0.0:
		_vy = 0.0
		_fly = _fly.move_toward(Vector2.ZERO, 7.0 * dt)
	p = night.room.push(p + _fly * dt, R, high > 0.0)
	if night.room.bump != Vector2.ZERO:
		_fly = _fly.bounce(night.room.bump) * 0.4

# ---------------------------------------------------------------- looks
func looks(dt: float) -> void:
	face = 0.0
	match doing:
		"sit":
			lie = "sit"
			set_mood("asleep")
		"cuddle":
			lie = "sit"
			set_mood("asleep")
		"rise", "walk", "turn", "stand", "rearm":
			set_mood("sleepwalk")
		"munch":
			set_mood("munch")
		"bonked", "tangled":
			lie = "back"
			set_mood("dazed")
		"wake":
			set_mood("awake")
		"chase":
			set_mood("run")
		"cling":
			set_mood("hug")
	step(dt)
	var m := get_child(0) as Node3D
	match doing:
		"sit":  # head back, mouth open, dead to the world
			var breath := sin(_t * 2.0)
			(_parts.Head as Node3D).rotation = Vector3(-0.5 + breath * 0.05, 0, 0.16)
			(_parts.Mouth as Node3D).scale = Vector3(1.25, 1.35 + breath * 0.45, 1.0)
			_puppet.pull()
		"rise":
			m.position.y = -0.17 * (1.0 - smoothstep(0.0, 0.6, clock))
		"stand":  # walking on the spot, or one foot in the air over the marbles
			if goal and goal.kind == "marbles":
				var w := sin(clock * 9.0) * (0.12 + 0.2 * goal.heat)
				m.rotation.z = w
				m.rotation.x = 0.1 + 0.14 * goal.heat
				_arms(-1.5 + sin(clock * 23.0) * 0.7, 0.9)
				_legs(-1.0 - 0.3 * sin(clock * 7.0), 0.0)
				_puppet.pull()
			else:
				m.rotation.z *= 1.6
		"rearm":
			m.rotation.x = 0.5
			_arms(-1.2 + sin(clock * 19.0) * 0.35, 0.0)
			_puppet.pull()
		"bonked", "tangled":
			var spin := clock * (13.0 if high > 0.0 else 5.0)
			m.rotation.y = spin
			m.rotation.x = -0.35
			m.position.y = 0.05
			_arms(-2.3 + sin(clock * 25.0) * 0.4, 0.5)
			_legs(-0.9 + sin(clock * 22.0) * 0.4, -0.9 - sin(clock * 22.0) * 0.4)
			_puppet.pull()
