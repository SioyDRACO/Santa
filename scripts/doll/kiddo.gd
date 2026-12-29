class_name Kiddo
extends Doll
## A child who meant to stay awake. Sleepwalks towards the smell of cookies; wakes up much too well.

const RUN := 3.55
const AWAKE := 10.0
var who := "mia"
var elder := false
var pace := 0.9
var goal: Snag
var path := PackedVector2Array()
var drift_for := 5.0
var push := Vector2.ZERO
var nest := Vector2.ZERO
var wait := 0.0
var spins := 0
var vy := 0.0
var spin := Vector3.ZERO
var wears: Array[String] = []  # things of Santa's
var _worn: Array[Node3D] = []
var alarm := 0.0  # how long it stays awake
var rest_ := 0.0  # between two lunges
var on_train: Snag
var close := 0.0  # how near the cookie is, 0 to 1
var was_awake := false
var teddy: Node3D
var _yaw := 0.0
var _see := 0.0
var _way := PackedVector2Array()
var _wander := Vector2.ZERO
var _murmur := 3.0
var _step := 0.0
var _ring := 0.0

func setup(g: Evening, id: String, home_: Vector2, first: float) -> void:
	game = g
	house = g.house
	who = id
	elder = id == "grandma"
	r = 0.42 if elder else 0.3
	pace = g.home.pace * (0.8 if elder else (1.0 if id != "leo" else 1.06))
	drift_for = g.home.drift
	nest = home_
	at = home_
	wait = first
	face = randf_range(-0.5, 0.5)
	dress(id)
	eyes("shut")
	go("doze")

func asleep() -> bool:
	return not state in ["wake", "chase", "lunge", "missed", "cling", "drowsy", "cheer"]

func eyes(how: String) -> void:
	(p.Shut as Node3D).visible = how == "shut"
	(p.Open as Node3D).visible = how != "shut"
	(p.Oh as Node3D).visible = how != "awake"
	(p.Grin as Node3D).visible = how == "awake"

# ---------------------------------------------------------------- asleep
## Picks a cookie and works out how to get to it.
func set_off() -> void:
	eyes("shut")
	alarm = 0.0
	if elder:
		_wander = game.somewhere(at)
		path = house.route(at, _wander)
		go("walk")
		return
	goal = game.cookie_for(self)
	if goal == null:
		_wander = game.somewhere(at)
		path = house.route(at, _wander)
	else:
		path = house.route(at, goal.at)
	go("walk")

func step(dt: float) -> void:
	t += dt
	close = 0.0
	rest_ -= dt
	match state:
		"doze", "bed", "nap", "cuddle":
			vel = Vector2.ZERO
			wait -= dt
			if wait <= 0.0:
				if state == "bed":
					at = house.open_near(at)
				if teddy:
					game.put_down_teddy(at + ahead() * 0.4)
					teddy = null
				set_off()
		"walk":
			_sleepwalk(dt)
		"spun":
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-dt * 4.0))
			_move(dt)
			if t > 0.62:
				if spins >= 4:
					spins = 0
					wait = 3.5
					go("nap")
				else:
					go("drift")
		"drift":
			vel = vel.lerp(push * pace * 1.15, 1.0 - exp(-dt * 6.0))
			_move(dt)
			look_along(push, 1.0 - exp(-dt * 9.0))
			if house.bump != Vector2.ZERO:
				push = push.bounce(house.bump).normalized()
				thump(0.15)
			_to_bed()
			if t > drift_for and state == "drift":
				spins = maxi(0, spins - 2)
				set_off()
		"rearm":  # sets the trap again without waking up, which is worse
			vel = Vector2.ZERO
			look_along(goal.at - at, 1.0 - exp(-dt * 9.0))
			if goal.armed:
				_leave_trap()
			elif t > 1.7:
				goal.arm()
				_leave_trap()
		"munch":
			vel = Vector2.ZERO
			close = 1.0
			if not goal.armed:
				go("walk")
		"air":
			vy -= 17.0 * dt
			up += vy * dt
			tilt += spin * dt
			at = house.push(at + vel * dt, r, up > 0.7)
			if house.bump != Vector2.ZERO:
				vel = vel.bounce(house.bump) * 0.5
			if up <= 0.0:
				up = 0.0
				vel = Vector2.ZERO
				tilt = Vector3.ZERO
				thump(0.5)
				go("sat")
		"ride":
			at = on_train.seat()
			face = on_train.heading()
			up = 0.62
			if t > 1.6 and house.clear_at(at + on_train.outward() * 1.0, r):
				var o := on_train.outward()
				on_train = null
				fling(o * 3.0, 4.4, Vector3(0, 8, 0))
		"sat":
			if t > 0.35:
				if was_awake:  # caught in its own trap, and out like a light
					eyes("shut")
					wait = 5.0
					go("nap")
				else:
					game.wake_all(self)
					if elder:  # slept through it
						eyes("shut")
						wait = 3.0
						go("nap")
		_:
			_awake(dt)

func _leave_trap() -> void:
	var o := (at - goal.at).normalized()
	push = o.rotated(randf_range(-0.7, 0.7))
	go("drift")
	t = drift_for * 0.35

func _sleepwalk(dt: float) -> void:
	if path.is_empty():
		if elder or goal == null:
			set_off()
			return
		vel = Vector2.ZERO
		if not goal.armed:
			go("rearm")
		elif goal.kind == "train":
			go("munch")
		return
	var d := path[0] - at
	var end := goal.reach if goal and path.size() == 1 else 0.14
	if goal and not goal.armed and path.size() == 1:
		end = 0.75
	if goal and goal.kind == "train" and goal.armed:
		end = 0.12
	if d.length() < end:
		path.remove_at(0)
		return
	var left := d.length()
	for i in range(1, path.size()):
		left += path[i - 1].distance_to(path[i])
	if goal and goal.armed:
		close = clampf(1.0 - (left - goal.reach) / 2.2, 0.0, 1.0)
	var k := pace * game.lull * (1.0 + 0.25 * sin(t * 3.4))
	vel = vel.lerp(d.normalized() * k, 1.0 - exp(-dt * 6.0))
	var was := at
	_move(dt)
	look_along(d, 1.0 - exp(-dt * 7.0))
	_ring = _ring + dt if at.distance_to(was) < k * dt * 0.3 else 0.0
	if _ring > 0.7:  # stuck on something
		_ring = 0.0
		set_off()

func _to_bed() -> void:
	if elder or t < 0.4:
		return
	for b in house.beds:
		if at.distance_to(b) < 1.32:
			at = b
			wait = 20.0
			go("bed")
			game.tucked_in(self)
			return

## Santa has walked into it. It spins, and goes the way it was pushed.
func bumped(d: Vector2, hard := false) -> void:
	push = d.normalized()
	spins += 1
	vel = push * (5.0 if hard else 2.4)
	_yaw = TAU * (2.0 if hard else 1.0) * (1.0 if randf() < 0.5 else -1.0)
	thump(0.3)
	path = PackedVector2Array()
	close = 0.0
	go("spun")

func fling(v: Vector2, high: float, turn: Vector3) -> void:
	if state != "ride":
		was_awake = not asleep()
	go("air")
	path = PackedVector2Array()
	vel = v
	vy = high
	spin = turn
	up = 0.05
	eyes("open")

func _move(dt: float) -> void:
	at = house.push(at + vel * dt, r)
	if house.kick(at, r, vel * 1.4):
		game.hear("clunk", -14, 0.2)

# ---------------------------------------------------------------- awake
func wake(first: bool) -> void:
	if not asleep() and state != "drowsy":
		return
	if elder:
		return
	alarm = AWAKE
	path = PackedVector2Array()
	eyes("open")
	if teddy:
		game.put_down_teddy(at + ahead() * 0.4)
		teddy = null
	up = 0.0
	tilt = Vector3.ZERO
	vel = Vector2.ZERO
	at = house.push(at, r)
	if state == "bed":
		at = house.open_near(at)
	go("wake")
	wait = 0.55 if first else randf_range(0.7, 1.0)
	thump(-0.4)

func _awake(dt: float) -> void:
	var santa := game.nick
	match state:
		"wake":
			look_along(santa.at - at, 1.0 - exp(-dt * 9.0))
			up = maxf(0.0, sin(clampf(t / 0.32, 0.0, 1.0) * PI)) * 0.45
			if t > wait:
				eyes("awake")
				go("chase")
		"chase":
			alarm -= dt
			_see -= dt
			var to := santa.at + santa.vel * 0.3 - at
			if _see <= 0.0:
				_see = 0.3
				_way = house.route(at, santa.at)
			while _way.size() > 1 and at.distance_to(_way[0]) < 0.35:
				_way.remove_at(0)
			var aim := to if _way.size() < 2 else _way[0] - at
			vel = vel.lerp(aim.normalized() * RUN * game.lively, 1.0 - exp(-dt * 7.0))
			_move(dt)
			look_along(vel, 1.0 - exp(-dt * 12.0))
			var d := at.distance_to(santa.at)
			if alarm <= 0.0:
				go("drowsy")
			elif d < 1.35 and rest_ <= 0.0 and santa.up < 0.4 and game.catchable():
				vel = (santa.at + santa.vel * 0.16 - at).normalized() * 6.2
				look_along(vel)
				go("lunge")
				game.hear("giggle", -6, 0.15)
		"lunge":
			alarm -= dt
			vel *= exp(-dt * 2.6)
			up = maxf(0.0, sin(clampf(t / 0.34, 0.0, 1.0) * PI)) * 0.3
			_move(dt)
			if t > 0.5:
				up = 0.0
				rest_ = 1.5
				go("missed")
		"missed":
			alarm -= dt
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-dt * 6.0))
			_move(dt)
			if t > 0.75:
				go("chase")
		"cling":
			at = santa.at + santa.ahead().rotated(PI * 0.9 * santa.clingers.find(self)) * 0.46
			up = 0.2 + 0.04 * sin(game.clock * 13.0)
			look_along(santa.at - at)
			vel = Vector2.ZERO
		"drowsy":
			vel = vel.lerp(ahead() * 0.8 * maxf(0.0, 1.0 - t * 0.6), 1.0 - exp(-dt * 3.0))
			_move(dt)
			if t > 1.5:
				eyes("shut")
				wait = randf_range(3.0, 5.0)
				go("nap")
				thump(0.4)
				game.hear("bonk", -10)
		"cheer":
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-dt * 4.5))
			_move(dt)
			look_along(santa.at - at, 1.0 - exp(-dt * 8.0))
			if t > 1.5 and game.mode == "play":
				alarm = minf(alarm, 4.0)
				go("chase")

## Something else to hold on to.
func give(n: Node3D) -> void:
	teddy = n
	path = PackedVector2Array()
	wait = 15.0
	thump(0.3)
	go("cuddle")

## Pyjamas that glow in the dark. They were a present, last year.
func shine() -> void:
	for m in Toy.own(p.Body):
		m.set_shader_parameter("glowing", 0.55)
	for q: String in ["ArmR", "ArmL"]:
		for m in Toy.own(p[q]):
			m.set_shader_parameter("glowing", 0.4)

func let_go(v: Vector2) -> void:
	up = 0.2
	vel = v
	rest_ = 2.2
	go("missed")
	t = -0.35

func wear(what: String) -> void:
	wears.append(what)
	if what == "hat":
		var hat := (game.nick.p.Hat as Node3D).duplicate() as Node3D
		(p.Head as Node3D).add_child(hat)
		hat.show()
		hat.position = Vector3(0, 0.40, 0.0)
		hat.scale = Vector3.ONE * 0.92
		_worn.append(hat)
		return
	var q := MeshInstance3D.new()
	var coat: Array = game.nick._coat.Body
	q.mesh = coat[0]
	for i in q.mesh.get_surface_count():
		q.set_surface_override_material(i, coat[i + 1])
	(p.Body as Node3D).add_child(q)
	q.position = Vector3(0, -0.02, 0)
	q.scale = Vector3(0.68, 0.62, 0.68)
	_worn.append(q)

## How high the top of the hair is, for putting presents on.
func crown() -> float:
	var h: MeshInstance3D = p.Head
	return h.position.y + (p.Body as Node3D).position.y + h.get_aabb().end.y if h.get_parent() == p.Body else h.position.y + h.get_aabb().end.y

func give_back() -> Array[String]:
	var w := wears.duplicate()
	wears.clear()
	for n in _worn:
		n.queue_free()
	_worn.clear()
	return w

# ---------------------------------------------------------------- what it looks like
func looks(dt: float) -> void:
	var speed := vel.length()
	var running := state in ["chase"]
	var go_ := clampf(speed / (2.6 if running else 0.8), 0.0, 1.0)
	stride += speed * dt * (5.4 if running else 6.2)
	var s := sin(stride)
	var c := cos(stride)
	var arm_r := Vector3(-0.1, 0, 0.3)
	var arm_l := Vector3(-0.1, 0, -0.3)
	var body := Vector3(0, 0.12 * s * go_, 0.14 * c * go_)
	var head := Vector3(0, 0, 0)
	var leg := 0.7 * go_
	var lie := Vector3.ZERO
	var lift := 0.0
	match state:
		"doze", "bed", "cuddle":
			head = Vector3(0.32 + 0.05 * sin(game.clock * 1.6), 0, 0.22)
			body = Vector3(0.05 * sin(game.clock * 1.6), 0, 0)
			lift = -0.10
			arm_r = Vector3(-0.5, 0, 0.2)
			arm_l = Vector3(-0.5, 0, -0.2)
			if state == "cuddle":
				arm_r = Vector3(-1.35, 0, -0.45)
				arm_l = Vector3(-1.35, 0, 0.45)
			if state == "bed":
				lie = Vector3(-1.2, 0, 0)
				lift = 0.36
		"walk", "drift", "munch", "rearm":
			arm_r = Vector3(-1.45 + 0.10 * s, 0, 0.05)
			arm_l = Vector3(-1.40 - 0.10 * s, 0, -0.05)
			head = Vector3(-0.10, 0.1 * sin(game.clock * 1.1), 0.14 * sin(game.clock * 1.7))
			if state == "rearm":
				body = Vector3(0.75, 0, 0.05 * sin(t * 17.0))
				arm_r.x = -1.3 + 0.35 * sin(t * 17.0)
				arm_l.x = -1.3 - 0.35 * sin(t * 17.0)
			elif state == "munch":
				body = Vector3(0.5, 0, 0)
				head = Vector3(0.12 * sin(t * 16.0), 0, 0)
				arm_r = Vector3(-1.7, 0, -0.4)
				arm_l = Vector3(-1.7, 0, 0.4)
		"waltz":
			arm_r = Vector3(-1.5, 0, 0.25)
			arm_l = Vector3(-1.5, 0, -0.25)
			body = Vector3(0, 0, -sin(t * 6.5) * 0.12)
		"spun":
			var q := clampf(t / 0.6, 0.0, 1.0)
			face += _yaw * dt / 0.6 * (2.0 * (1.0 - q))
			arm_r = Vector3(0, 0, 1.5 * (1.0 - q) + 0.2)
			arm_l = Vector3(0, 0, -1.5 * (1.0 - q) - 0.2)
			head = Vector3(0, 0, 0.3 * sin(t * 18.0) * (1.0 - q))
			lift = 0.08 * sin(q * PI)
		"nap":
			lie = Vector3(1.42, 0, 0)
			lift = 0.24
			arm_r = Vector3(-2.6, 0, 0.7)
			arm_l = Vector3(-2.6, 0, -0.7)
			body = Vector3(0.05 * sin(game.clock * 1.5), 0, 0)
			head = Vector3(-0.35, 0.6, 0)
		"air", "ride":
			arm_r = Vector3(-0.3, 0, 2.3)
			arm_l = Vector3(-0.3, 0, -2.3)
		"sat":
			lift = -0.12
		"wake":
			arm_r = Vector3(0, 0, 2.4)
			arm_l = Vector3(0, 0, -2.4)
		"chase":
			arm_r = Vector3(-2.5 + 0.3 * s, 0, 0.5)
			arm_l = Vector3(-2.5 - 0.3 * s, 0, -0.5)
			body.x = 0.22
			leg = 1.0
		"lunge", "missed":
			lie = Vector3(1.25, 0, 0)
			lift = 0.2
			arm_r = Vector3(-2.8, 0, 0.2)
			arm_l = Vector3(-2.8, 0, -0.2)
			head = Vector3(-0.8, 0, 0)
		"cling":
			arm_r = Vector3(-1.5, 0, 0.75)
			arm_l = Vector3(-1.5, 0, -0.75)
			head = Vector3(-0.3, 0, 0.2)
			leg = 0.6
			s = sin(game.clock * 13.0)
		"drowsy":
			head = Vector3(-0.3 + 0.7 * t, 0, 0.3 * sin(t * 4.0))
			body = Vector3(0, 0, 0.16 * sin(t * 4.0))
			arm_r = Vector3(-2.4 + t, 0, 0.5)
		"cheer":
			var j := absf(sin(game.clock * 7.0 + stride))
			lift = j * 0.22
			arm_r = Vector3(0, 0, 2.6)
			arm_l = Vector3(0, 0, -2.6)
	pose("ArmR", arm_r)
	pose("ArmL", arm_l)
	pose("Body", body, Vector3(0, lift if lie == Vector3.ZERO else 0.0, 0))
	pose("Head", head)
	pose("LegR", Vector3(s * leg, 0, 0), Vector3(0, maxf(0.0, -c) * 0.05 * go_ + minf(0.0, lift), 0))
	pose("LegL", Vector3(-s * leg, 0, 0), Vector3(0, maxf(0.0, c) * 0.05 * go_ + minf(0.0, lift), 0))
	if state != "air":
		tilt = tilt.lerp(lie, 1.0 - exp(-dt * 12.0))
	settle(dt, 14.0)
	if lie != Vector3.ZERO:
		position.y += lift
	if teddy:
		teddy.global_transform = model.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.8), Vector3(0, 0.30, 0.30))
	_step += speed * dt
	if _step > 0.42:
		_step = 0.0
		if running:
			game.hear("step", -14, 0.2, 1.5)
	if asleep() and not state in ["air", "sat", "ride", "spun"]:
		_murmur -= dt
		if _murmur < 0.0:
			_murmur = randf_range(1.3, 2.2)
			game.words.zed(global_position + Vector3(0.25, 1.35 if lie == Vector3.ZERO else 0.7, 0.1))
