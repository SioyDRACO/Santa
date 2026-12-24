class_name Santa
extends Node3D
## Santa: movement on the Space2 world, plus all of his wobbling, flailing and wearing of toast.

signal landed(floor: Dictionary, speed: float)
signal jumped
signal bounced(floor: Dictionary)
signal stepped
signal head_bumped
signal popped

const HALF := 0.36
const TALL := 1.45
const HANG := 0.8
const RUN := 6.8
const ACCEL := 46.0
const AIR_ACCEL := 34.0
const FRICTION := 52.0
const GRAVITY := 33.0
const JUMP := 11.9
const COYOTE := 0.1
const BUFFER := 0.14

var at := Vector2.ZERO
var vel := Vector2.ZERO
var lane := 0.0
var space: Space2
var grounded := false
var ground := {}
var facing := 1
var mode := "play"  # play, hurt, held, slip, flat, glass, scene
var safe := 0.0  # seconds of not being hittable
var syrup := false
var sticky := 0.0
var bucket_left := 0
var _mode_t := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _drop := 0.0
var _hold := false
var _rising := false
var _parts := {}
var _puppet: Puppet
var _rest := {}
var _worn := {}
var _phase := 0.0
var _squash := 0.0
var _squash_v := 0.0
var _yaw := 0.6
var _spin := 0.0
var _spin_v := 0.0
var _hat_lag := 0.0
var _blink := 2.0
var _idle := 0.0
var _clock := 0.0
var _foot := 0
var pose := ""  # overrides: squeeze, cast, wave, tied, fall, ride, doze
var _stars: Node3D
var hat_on := true
var _dressed: Material  # his trousers, while the cat has them
var work := 0.0  # seconds left of busy hands
var _load: Node3D  # what he is carrying
var _toss := 0.0
var aim_up := 0.0  # above zero while he winds up a throw
var _press := Vector3.ONE  # whole-body squeeze for the flat and glass gags

func _ready() -> void:
	var m := Mats.model("santa")
	add_child(m)
	_parts = Mats.parts(m)
	_puppet = Puppet.new(m)
	_parts.merge(_puppet.bones)
	for id in ["Beard", "Tache", "Mouth", "EyeR", "EyeL", "BrowR", "BrowL", "Hat"]:
		(_parts[id] as Node3D).reparent(_parts.Head)
	for id in ["Head", "ArmR", "ArmL", "Sack"]:
		(_parts[id] as Node3D).reparent(_parts.Body)
	for s in ["R", "L"]:
		(_parts["Fore" + s] as Node3D).reparent(_parts["Arm" + s])
	for id in _parts:
		_rest[id] = (_parts[id] as Node3D).transform
	# The arms are modelled held out sideways; at rest they hang.
	_rest.ArmR.basis = Basis(Vector3.BACK, HANG)
	_rest.ArmL.basis = Basis(Vector3.BACK, -HANG)
	_stars = Node3D.new()
	_stars.position = Vector3(0, 0.85, 0)
	(_parts.Head as Node3D).add_child(_stars)
	for i in 4:
		var s := MeshInstance3D.new()
		s.mesh = Fx.star_mesh()
		s.scale = Vector3.ONE * 0.1
		s.position = Vector3(cos(i * TAU / 4) * 0.42, 0, sin(i * TAU / 4) * 0.42)
		_stars.add_child(s)
	_stars.hide()

func rect() -> Rect2:
	return Rect2(at.x - HALF, at.y, HALF * 2.0, TALL)

func place(p: Vector2) -> void:
	at = p
	vel = Vector2.ZERO
	grounded = false
	_spin = 0.0
	_spin_v = 0.0
	position = Vector3(at.x, at.y, lane)

func hittable() -> bool:
	return safe <= 0.0 and mode in ["play", "held", "slip"]

## Sends him flying.
func knock(v: Vector2) -> void:
	mode = "hurt"
	_mode_t = 0.0
	vel = v
	grounded = false
	safe = 2.8
	_spin_v = -signf(v.x) * randf_range(9.0, 13.0) if v.x != 0.0 else 8.0
	squash(-0.35)

## Marbles: feet go first, the rest follows.
func slip(dir: int) -> void:
	mode = "slip"
	_mode_t = 0.0
	facing = dir
	vel = Vector2(dir * 8.5, 3.4)
	grounded = false
	squash(0.2)

func flatten() -> void:
	mode = "flat"
	_mode_t = 0.0
	vel = Vector2.ZERO
	safe = 2.7

## Thrown at the camera. The level decides when he peels off.
func stick() -> void:
	mode = "glass"
	_mode_t = 0.0
	vel = Vector2.ZERO
	_spin = 0.0
	safe = 3.4

func unstick(y: float) -> void:
	mode = "play"
	at.y = y
	vel = Vector2.ZERO
	grounded = false
	safe = 1.7
	_press = Vector3.ONE
	scale = Vector3.ONE

func hold(seconds: float) -> void:
	if mode == "play":
		mode = "held"
		_mode_t = -seconds
		vel.x = 0.0

func squash(v: float) -> void:
	_squash = v

## Sticks something silly on him. Returns false if there is no room for another.
func wear(id: String) -> bool:
	if _worn.has(id):
		return false
	var spots := {
		"carrot": ["Head", Vector3(0, 0.155, 0.36), Vector3(0, 0, 0), 1.0],
		"bucket": ["Head", Vector3(0, 0.92, 0.0), Vector3(180, 25, 6), 1.75],
		"toast": ["Head", Vector3(0.2, 0.02, 0.27), Vector3(-6, 28, 14), 0.85],
		"toast2": ["Body", Vector3(-0.22, 0.34, 0.46), Vector3(4, -22, -18), 0.85],
		"toast3": ["Body", Vector3(0.28, 0.14, 0.44), Vector3(4, 34, 24), 0.85],
		"plaster": ["Head", Vector3(-0.2, 0.3, 0.2), Vector3(-18, -18, 0), 0.75],
		"snowcap": ["Hat", Vector3(0.0, 0.2, 0.02), Vector3(0, 0, -12), 1.5],
		"lights_wrap": ["", Vector3.ZERO, Vector3.ZERO, 1.08],
		"boxers": ["Body", Vector3(0, -0.3, 0), Vector3.ZERO, 1.0],
	}
	var s: Array = spots[id]
	var n := Mats.model(id.trim_suffix("2").trim_suffix("3"))
	n.position = s[1]
	n.rotation_degrees = s[2]
	n.scale = Vector3.ONE * float(s[3])
	(self if s[0] == "" else _parts[s[0]] as Node3D).add_child(n)
	_worn[id] = n
	if id == "bucket":
		bucket_left = 3
		(_parts.Hat as Node3D).hide()
	if id == "boxers":  # bare legs, and the fluffy cuffs pass for socks
		var mi: MeshInstance3D = _parts.Suit
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i).resource_name == "felt__trousers":
				_dressed = mi.get_surface_override_material(i)
				mi.set_surface_override_material(i, Mats.plain(Color("f2b797"), 0.55))
	return true

func take_off(id: String) -> void:
	if _worn.has(id):
		(_worn[id] as Node3D).queue_free()
		_worn.erase(id)
		if id == "boxers":  # got them back
			var mi: MeshInstance3D = _parts.Suit
			for i in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(i).resource_name == "felt__trousers":
					mi.set_surface_override_material(i, _dressed)
	if id == "bucket":
		bucket_left = 0
		(_parts.Hat as Node3D).visible = hat_on

## The snowman can take it. He is not himself without it.
func hat(on: bool) -> void:
	hat_on = on
	(_parts.Hat as Node3D).visible = on and bucket_left == 0

func hat_copy() -> Node3D:
	var n := (_parts.Hat as Node3D).duplicate() as Node3D
	n.transform = Transform3D.IDENTITY
	n.show()
	return n

func carry(id: String, how: Array) -> void:
	empty_hands()
	_load = Mats.model(id)
	_load.position = how[0]
	_load.rotation_degrees = how[1]
	_load.scale = Vector3.ONE * float(how[2])
	(_parts.Body as Node3D).add_child(_load)

func empty_hands() -> void:
	if _load:
		_load.queue_free()
		_load = null

func toss() -> void:
	_toss = 0.3

func worn() -> Array:
	return _worn.keys()

func undress() -> void:
	for id in _worn.keys():
		take_off(id)
	sticky = 0.0
	syrup = false

## Something to press jump against: counts down the bucket.
func _shake_bucket() -> void:
	if bucket_left > 0:
		bucket_left -= 1

func step(dt: float, ctl: Dictionary) -> void:
	_clock += dt
	safe = maxf(0.0, safe - dt)
	work = maxf(0.0, work - dt)
	sticky = maxf(0.0, sticky - dt)
	if mode != "scene":
		_move(dt, ctl)
	position = Vector3(at.x, at.y, lane)

func _move(dt: float, ctl: Dictionary) -> void:
	var want: float = clampf(ctl.get("x", 0.0), -1.0, 1.0)
	_mode_t += dt
	if mode == "glass":
		return
	if mode == "slip":
		want = 0.0
		if _mode_t > 0.8 or (_mode_t > 0.15 and absf(vel.x) < 2.0):
			mode = "play"
	elif mode == "flat":
		want = 0.0
		if _mode_t > 1.2:
			mode = "play"
			vel.y = 7.0
			grounded = false
			squash(0.42)
			popped.emit()
	if mode == "hurt":
		want = 0.0
		if (grounded and _mode_t > 0.85) or _mode_t > 2.2:
			mode = "play"
			_spin = 0.0
	elif mode == "held":
		want = 0.0
		if ctl.get("jump", false):
			_mode_t += 0.18
			squash(0.12)
		if _mode_t >= 0.0:
			mode = "play"
			safe = maxf(safe, 1.6)
	if mode == "play":
		if ctl.get("jump", false):
			_buffer = BUFFER
		if ctl.get("down", false) and grounded:
			_drop = 0.16
	_buffer -= dt
	_drop -= dt
	_coyote = COYOTE if grounded else _coyote - dt
	_hold = ctl.get("hold", false)
	var top := RUN * (0.45 if syrup else 1.0) * (0.9 if _load else 1.0) * (0.75 if aim_up > 0.0 else 1.0)
	var rate := ACCEL if grounded else AIR_ACCEL
	if want == 0.0:
		rate = (FRICTION if grounded else 14.0) if mode != "hurt" else (13.0 if grounded else 0.6)
		if mode == "slip":
			rate = 9.0
	elif signf(want) != signf(vel.x):
		rate *= 1.6
	vel.x = move_toward(vel.x, want * top, rate * dt)
	if want != 0.0:
		facing = 1 if want > 0.0 else -1
	if _buffer > 0.0 and _coyote > 0.0 and mode == "play":
		vel.y = JUMP * (0.72 if syrup else 1.0)
		_buffer = 0.0
		_coyote = 0.0
		grounded = false
		_rising = true
		squash(0.22)
		_shake_bucket()
		jumped.emit()
	# Short hops when the button is let go early.
	if _rising and vel.y > 0.0 and not _hold:
		vel.y -= GRAVITY * 1.1 * dt
	if vel.y <= 0.0:
		_rising = false
	vel.y = maxf(vel.y - GRAVITY * dt, -26.0)
	var carry: float = ground.get("vx", 0.0) if grounded else 0.0
	var fall := vel.y
	var r := space.move(at, Vector2((vel.x + carry) * dt, vel.y * dt), HALF, TALL, grounded and vel.y <= 0.0, _drop > 0.0)
	at = r.p
	if r.side != 0:
		if mode in ["hurt", "slip"] and absf(vel.x) > 3.0:
			if mode == "slip":
				_mode_t = 9.0
			vel.x *= -0.45
			squash(0.2)
			head_bumped.emit()
		else:
			vel.x = 0.0
			if _hop_up(r.side, want):
				return
	if r.head:
		vel.y = 0.0
		if fall > 4.0:
			squash(-0.3)
			head_bumped.emit()
	var f: Dictionary = r.floor
	if not f.is_empty():
		if not grounded and fall < -1.0:
			if f.bounce > 0.0 and mode != "held":
				vel.y = f.bounce
				ground = {}
				squash(0.34)
				_rising = false
				if mode == "hurt":
					_spin_v *= 0.6
				bounced.emit(f)
				return
			if mode == "hurt" and fall < -7.0:
				vel.y = -fall * 0.32
				squash(-0.25)
				landed.emit(f, -fall)
				return
			squash(-clampf(-fall * 0.022, 0.05, 0.38))
			landed.emit(f, -fall)
		grounded = true
		ground = f
		vel.y = 0.0
	else:
		grounded = false

## Pushing against a low step climbs it, so stairs never need a jump.
func _hop_up(side: int, want: float) -> bool:
	if not grounded or mode != "play" or want * side <= 0.0:
		return false
	for w in space.walls:
		var rise := w.end.y - at.y
		var edge := w.position.x if side > 0 else w.end.x
		if rise > 0.0 and rise < 1.02 and absf(edge - at.x) < HALF + 0.05:
			vel.y = sqrt(2.0 * GRAVITY * (rise + 0.12))
			_rising = false
			grounded = false
			squash(0.14)
			return true
	return false

# ---------------------------------------------------------------- looks
func animate(dt: float) -> void:
	# A spring gives the belly its wobble.
	_squash_v += (-_squash * 260.0 - _squash_v * 13.0) * dt
	_squash = clampf(_squash + _squash_v * dt, -0.45, 0.45)
	var speed := absf(vel.x) / RUN if mode in ["play", "held"] else 0.0
	_phase += dt * (5.0 + 11.0 * speed) * (1.0 if speed > 0.05 else 0.35)
	_idle = 0.0 if speed > 0.05 or not grounded or mode != "play" else _idle + dt
	var swing := sin(_phase)
	var body: Node3D = _parts.Body
	var head: Node3D = _parts.Head
	for id in ["Body", "Head", "ArmR", "ArmL", "ForeR", "ForeL", "LegR", "LegL", "Hat", "Beard", "Tache", "Sack", "Mouth", "BrowR", "BrowL", "EyeR", "EyeL"]:
		(_parts[id] as Node3D).transform = _rest[id]
	var goal := facing * (1.05 if speed > 0.1 or not grounded else 0.5)
	if _idle > 3.0 or mode == "hurt" or pose != "":
		goal = 0.0 if pose != "ride" else 1.1
	_yaw = lerp_angle(_yaw, goal, 1.0 - exp(-14.0 * dt))
	rotation = Vector3(0, _yaw, 0)
	var s := Vector3(1.0 - _squash * 0.75, 1.0 + _squash, 1.0 - _squash * 0.75)
	var lift := 0.0
	var arms := [0.0, 0.0]  # raise, around the shoulder
	var arm_out := 0.08
	var mouth := 0.55
	var eyes := 1.0
	if grounded and speed > 0.05:
		lift = absf(cos(_phase)) * 0.09 * speed
		body.rotation.z = swing * 0.09 * speed
		body.rotation.x = 0.13 * speed
		_leg("LegR", swing * 0.95 * speed)
		_leg("LegL", -swing * 0.95 * speed)
		arms = [-swing * 0.9 * speed, swing * 0.9 * speed]
		var foot := 1 if swing > 0.0 else 0
		if foot != _foot:
			_foot = foot
			stepped.emit()
	elif not grounded and mode == "play":
		_leg("LegR", 0.7)
		_leg("LegL", -0.5)
		arm_out = 1.5 + sin(_clock * 26.0) * (0.35 if vel.y < 0.0 else 0.1)
		mouth = 1.15
		eyes = 1.12
	else:
		body.rotation.z = sin(_clock * 1.6) * 0.02
		s.y *= 1.0 + sin(_clock * 2.4) * 0.012
	if mode == "hurt":
		if not grounded:
			_spin += _spin_v * dt
		else:
			_spin = lerp_angle(_spin, 0.0, 1.0 - exp(-12.0 * dt))
		arm_out = 1.9 + sin(_clock * 31.0) * 0.5
		_leg("LegR", sin(_clock * 28.0) * 0.8)
		_leg("LegL", -sin(_clock * 28.0) * 0.8)
		mouth = 1.7
		eyes = 1.45
	else:
		_spin = lerp_angle(_spin, 0.0, 1.0 - exp(-18.0 * dt))
	if mode == "slip":
		body.rotation.x = -0.75 + sin(_clock * 20.0) * 0.1
		_leg("LegR", 1.35 + sin(_clock * 34.0) * 0.55)
		_leg("LegL", 1.35 - sin(_clock * 34.0) * 0.55)
		lift = -0.1
		arm_out = 2.1 + sin(_clock * 27.0) * 0.5
		mouth = 1.6
		eyes = 1.4
	elif mode == "glass":
		arm_out = 1.75
		_leg("LegR", 0.0)
		_leg("LegL", 0.0)
		(_parts.LegR as Node3D).rotation.z = -0.5
		(_parts.LegL as Node3D).rotation.z = 0.5
		mouth = 1.5 + sin(_clock * 7.0) * 0.2
		eyes = 1.5
	elif mode == "flat":
		mouth = 1.5
		eyes = 1.5
		arm_out = 1.5
	if mode == "held":
		body.rotation.z = sin(_clock * 24.0) * 0.1
		arm_out = 1.2 + sin(_clock * 20.0) * 0.3
		mouth = 1.3
	if _idle > 3.0 and pose == "":  # wave at whoever is watching
		arms[0] = 0.0
		(_parts.ArmR as Node3D).rotation.z = -1.0 + sin(_clock * 9.0) * 0.3
	if _idle > 3.0 and (_load or work > 0.0):
		_idle = 0.0
	if _load and mode in ["play", "held"] and pose == "":  # arms round it
		arms = [-1.35, -1.35]
		arm_out = -0.3
		body.rotation.x -= 0.1
	if work > 0.0 and pose == "":  # bent over something fiddly
		body.rotation.x = 0.42
		head.rotation.x = 0.12
		arms = [-1.0 + sin(_clock * 23.0) * 0.35, -1.0 - sin(_clock * 23.0) * 0.35]
		arm_out = -0.25
		mouth = 0.4
	_toss = maxf(0.0, _toss - dt)
	if aim_up > 0.0 and pose == "" and mode == "play":
		arms[0] = -2.75 - aim_up * 0.3
		body.rotation.x -= 0.12
		eyes = 1.1
	elif _toss > 0.0 and pose == "":
		arms[0] = lerpf(-0.5, -2.6, clampf((_toss - 0.12) / 0.18, 0.0, 1.0))
		body.rotation.x = 0.25
	match pose:
		"squeeze":
			s = Vector3(0.62 + sin(_clock * 30.0) * 0.03, 1.4, 0.62)
			arm_out = 2.2
			mouth = 1.5
			eyes = 1.4
		"cast":
			arm_out = 1.75
			mouth = 1.4
			head.rotation.x = -0.18
		"tied":
			arm_out = -0.12
			mouth = 0.35
			head.rotation.z = 0.12
			head.rotation.x = 0.1
		"ride":
			_leg("LegR", 1.2)
			_leg("LegL", 1.2)
			arm_out = 0.4
		"doze":  # one long breath in, a rattle on the way out
			var b := sin(_clock * 1.2)
			_leg("LegR", 1.25)
			_leg("LegL", 1.1)
			for q in ["LegR", "LegL"]:
				(_parts[q] as Node3D).position += Vector3(0, 0.06, 0.3)
			arms = [-0.62, -0.55]
			arm_out = -0.2
			head.rotation = Vector3(0.24 + 0.05 * b, 0.1, 0.3)
			body.rotation = Vector3(-0.12, 0, 0.05)
			s = Vector3(1.0 + 0.025 * b, 1.0 + 0.012 * b, 1.0 + 0.045 * b)
			mouth = 0.6 + 0.55 * maxf(0.0, -b)
	if absf(arms[0]) > 0.95 or absf(arms[1]) > 0.95:  # reaching: swing the hanging arm forward from the shoulder
		(_parts.ArmR as Node3D).basis = Basis(Vector3.RIGHT, arms[0]) * (_parts.ArmR as Node3D).basis
		(_parts.ArmL as Node3D).basis = Basis(Vector3.RIGHT, arms[1]) * (_parts.ArmL as Node3D).basis
	else:
		(_parts.ArmR as Node3D).rotation.x += arms[0]
		(_parts.ArmL as Node3D).rotation.x += arms[1]
	if not (_idle > 3.0 and pose == ""):
		(_parts.ArmR as Node3D).rotation.z -= arm_out
	(_parts.ArmL as Node3D).rotation.z += arm_out
	body.scale = s
	body.position.y = _rest.Body.origin.y + lift + _squash * 0.1
	_hat_lag = lerpf(_hat_lag, clampf(-vel.y * 0.035, -0.6, 0.7) + sin(_phase) * 0.12 * speed, 1.0 - exp(-10.0 * dt))
	(_parts.Hat as Node3D).rotation.z = _hat_lag * 0.5
	(_parts.Hat as Node3D).scale.y = 1.0 + _hat_lag * 0.35
	(_parts.Beard as Node3D).rotation.x = -clampf(vel.y * 0.02, -0.3, 0.2) - speed * 0.06
	(_parts.Tache as Node3D).rotation.z = sin(_phase * 2.0) * 0.07 * speed
	var bend := 0.35 + 0.75 * speed if grounded else 0.25  # elbows
	if _load or work > 0.0:
		bend = 0.5
	if arm_out > 1.0:
		bend = 0.2 + 0.25 * sin(_clock * 17.0)
	(_parts.ForeR as Node3D).rotation.y += bend
	(_parts.ForeL as Node3D).rotation.y -= bend
	(_parts.Sack as Node3D).rotation.x = -_squash * 0.8 + sin(_phase * 2.0) * 0.06 * speed
	(_parts.Mouth as Node3D).scale = Vector3(1.0 + (mouth - 0.55) * 0.35, mouth, 1.0)
	_blink -= dt
	var lid := 0.08 if (_blink < 0.1 and mode != "hurt") or pose == "doze" else 1.0
	if _blink < 0.0:
		_blink = randf_range(1.6, 4.5)
	for id in ["EyeR", "EyeL"]:
		(_parts[id] as Node3D).scale = Vector3(eyes, eyes * lid, 1.0)
	for id in ["BrowR", "BrowL"]:
		(_parts[id] as Node3D).position.y += (eyes - 1.0) * 0.16
	_stars.visible = mode == "hurt" and _mode_t > 0.2
	_stars.rotation.y = _clock * 6.0
	# Spin around the middle of the belly, not the feet.
	var mid := Vector3(0, 0.75, 0)
	var turned := Basis(Vector3.BACK, _spin)
	match mode:
		"glass":
			_press = Vector3(1.22, 1.06, 0.3) if _mode_t > 0.2 else Vector3.ONE
			rotation.y = 0.0
		"flat":  # a pancake, then a paper Santa trying to remember how to be round
			if _mode_t < 0.6:
				_press = Vector3(1.75, 0.07 + 0.02 * absf(sin(_mode_t * 30.0)), 1.75)
				rotation.y = 0.0
			else:
				_press = _press.lerp(Vector3(1.25, 1.08, 0.05), 1.0 - exp(-22.0 * dt))
				rotation.y = sin(_mode_t * 15.0) * 0.9
		_:
			_press = _press.lerp(Vector3.ONE, 1.0 - exp(-24.0 * dt))
	_puppet.pull()
	(get_child(0) as Node3D).transform = Transform3D(turned, mid - turned * mid) * Transform3D(Basis.from_scale(_press), Vector3.ZERO)
	visible = safe <= 0.0 or mode in ["hurt", "slip", "flat", "glass"] or pose != "" or fmod(_clock, 0.16) < 0.11

func _leg(id: String, a: float) -> void:
	(_parts[id] as Node3D).rotation.x = a
