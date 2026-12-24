class_name Saver
extends Santa
## Santa on a real floor: he walks in every direction, dives, gets hit for other people, and holds the scream in.

signal crashed(hard: float)  # flew into something
signal landed_on(low: Dictionary)
signal flopped

const R := 0.42
const PACE := 4.4
const DIVE := 7.2
const HOP := 3.7
const DOWN := 17.0

var room: Parlour
var p := Vector2.ZERO
var v := Vector2.ZERO
var up := 0.0
var vy := 0.0
var turn := 0.0  # which way he faces; 0 is towards the viewer
var doing := "walk"  # walk, dive, belly, fly, sit, skid, ride, scene
var clock := 0.0
var brew := 0.0  # how full of scream he is; 1 is too full
var brewing := false
var drag := 1.0  # slower with a kid on his leg
var tilt := 0.0
var lag := Vector2.ZERO  # still on his way to where he already is, for last-second saves
var _bounces := 0
var _hops := 0  # off the furniture
var _skins: Array = []
var _big: Node3D
var _strain := 0.0
var yell := 0.0  # letting it all out

func _ready() -> void:
	super()
	mode = "play"
	(_parts.Sack as Node3D).hide()
	_big = big_mouth(_parts.Head)
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):  # his own copy of the skin, so he can go red
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			var src := mi.mesh.surface_get_material(i)
			if m and src and src.resource_name in ["skin", "nose", "cheek"]:
				var own := m.duplicate() as ShaderMaterial
				mi.set_surface_override_material(i, own)
				_skins.append([own, own.get_shader_parameter("tint")])

## A mouth big enough for the whole street.
static func big_mouth(head: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(0, -0.09, 0.4)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 40
	ball.rings = 20
	for q: Array in [[Vector3.ZERO, Vector3(0.16, 0.2, 0.06), Color("32090d")], [Vector3(0, -0.105, 0.03), Vector3(0.105, 0.075, 0.045), Color("e0616b")], [Vector3(0, 0.145, 0.03), Vector3(0.095, 0.034, 0.035), Color("fff4e2")]]:
		var mi := MeshInstance3D.new()
		mi.mesh = ball
		mi.position = q[0]
		mi.scale = q[1]
		mi.material_override = Mats.plain(q[2], 0.35)
		n.add_child(mi)
	n.hide()
	head.add_child(n)
	return n

func put(at_: Vector2) -> void:
	p = at_
	v = Vector2.ZERO
	up = 0.0
	vy = 0.0
	to("walk")
	_place()

func to(s: String) -> void:
	doing = s
	clock = 0.0

func ahead() -> Vector2:
	return Vector2(sin(turn), cos(turn))

func aloft() -> bool:
	return doing in ["dive", "fly"]

## Free to walk, carry and fiddle with things.
func able() -> bool:
	return doing == "walk"

func face(d: Vector2, rate := 1.0) -> void:
	if d.length() > 0.05:
		turn = lerp_angle(turn, atan2(d.x, d.y), rate)

# ---------------------------------------------------------------- things that happen to him
func leap(d: Vector2) -> void:
	if d.length() < 0.1:
		d = ahead()
	face(d)
	_hops = 0
	v = d.normalized() * DIVE
	vy = HOP
	squash(0.3)
	to("dive")

func fling(speed: Vector2, high: float) -> void:
	v = speed
	vy = high
	up = maxf(up, 0.05)
	_bounces = 0
	_hops = 0
	_spin_v = randf_range(9.0, 12.0) * (1.0 if speed.x < 0.0 else -1.0)
	squash(-0.35)
	mode = "hurt"
	to("fly")

## Marbles: feet go first, the rest follows.
func skid(d: Vector2) -> void:
	v = (d.normalized() if d.length() > 0.1 else ahead()) * 7.6
	up = 0.0
	vy = 0.0
	face(v)
	squash(0.2)
	mode = "slip"
	to("skid")

func sit_down() -> void:
	mode = "hurt"
	to("sit")

# ---------------------------------------------------------------- moving
func go(dt: float, move: Vector2, dive: bool) -> void:
	_clock += dt
	clock += dt
	_mode_t = clock
	work = maxf(0.0, work - dt)
	lag = lag.lerp(Vector2.ZERO, 1.0 - exp(-13.0 * dt))
	if doing == "scene" or doing == "ride":
		_place()
		return
	move = move.limit_length(1.0)
	match doing:
		"walk":
			var top := PACE * (0.72 if _load else 1.0) * (1.12 if brewing else 1.0) * drag * (0.0 if work > 0.0 else 1.0)
			v = v.move_toward(move * top, (36.0 if move.length() > 0.1 else 27.0) * dt)
			face(move, 1.0 - exp(-15.0 * dt))
			if dive and work <= 0.0:
				leap(move)
		"belly":
			v = v.move_toward(Vector2.ZERO, 20.0 * dt)
			if clock > 0.4:
				to("walk")
		"sit":
			v = v.move_toward(Vector2.ZERO, 14.0 * dt)
			if clock > 0.45:
				mode = "play"
				to("walk")
		"skid":
			v = v.rotated(clampf(v.angle_to(move), -1.0, 1.0) * 1.4 * dt) if move.length() > 0.1 else v
			v = v.move_toward(Vector2.ZERO, (1.5 if clock < 0.9 else 11.0) * dt)
			face(v)
			if v.length() < 1.2 or clock > 1.7:
				sit_down()
	if aloft():
		vy -= DOWN * dt
		up += vy * dt
	var want := p + v * dt
	p = room.push(want, R, aloft())
	if room.bump != Vector2.ZERO:
		var into := -v.dot(room.bump)
		if into > 0.0:
			if doing in ["fly", "skid"] and into > 2.4:
				v = v.bounce(room.bump) * 0.42
				squash(0.25)
				crashed.emit(into)
				if doing == "skid":
					sit_down()
			else:
				v += room.bump * into
	if aloft() and up <= 0.0:
		_touch_down()
	_place()

func _touch_down() -> void:
	var b := room.under(p)
	if not b.is_empty() and _hops < 2:  # nobody stays on the sofa: it throws him on
		_hops += 1
		vy = 4.6 if b.soft else 3.4
		up = 0.02
		var out := Vector2(6, 1) - p if v.length() < 1.5 else v  # out of the corner, if that is where he is
		v = out.normalized() * maxf(3.8, v.length() * 0.8)
		squash(0.34)
		landed_on.emit(b)
		return
	p = room.push(p, R)
	up = 0.0
	if doing == "dive":
		squash(-0.3)
		to("belly")
		flopped.emit()
	elif _bounces == 0 and vy < -4.0:
		_bounces = 1
		vy *= -0.38
		v *= 0.6
		squash(-0.3)
		flopped.emit()
	else:
		vy = 0.0
		sit_down()

func _place() -> void:
	var y := up
	if aloft():
		var b := room.under(p)
		if not b.is_empty():
			y = maxf(y, b.tall * 0.85)
	position = Vector3(p.x - lag.x, y, p.y - lag.y)

# ---------------------------------------------------------------- looks
func animate(dt: float) -> void:
	vel = Vector2(v.length() if doing in ["walk", "belly"] else 0.0, vy if aloft() else 0.0)  # the old legs only know one direction
	grounded = not aloft()
	facing = 1
	super(dt)
	rotation = Vector3(0, turn, 0)
	visible = true
	var lying := doing in ["dive", "belly"]
	tilt = lerpf(tilt, 1.38 if lying else 0.0, 1.0 - exp(-(22.0 if lying else 13.0) * dt))
	_strain = lerpf(_strain, clampf(brew, 0.0, 1.0) if brewing else 0.0, 1.0 - exp(-9.0 * dt))
	if tilt > 0.05:
		_hold_arms(-2.9, 0.12, -2.9, 0.12)
		(_parts.LegR as Node3D).rotation.x = 0.35 + sin(_clock * 21.0) * 0.4
		(_parts.LegL as Node3D).rotation.x = 0.35 - sin(_clock * 21.0) * 0.4
		(_parts.Head as Node3D).rotation.x -= 0.75 * tilt / 1.38
	elif _strain > 0.02 and doing in ["walk", "ride"] and _load == null and work <= 0.0:  # both hands clamped over his mouth
		_hold_arms(-1.95, -0.62, -1.95, -0.62)
		(_parts.ForeR as Node3D).rotation.y += 0.9
		(_parts.ForeL as Node3D).rotation.y -= 0.9
	if _strain > 0.02:
		var s := _strain
		var head := _parts.Head as Node3D
		var shake := sin(_clock * 47.0) * 0.045 * s
		head.scale = Vector3(1.0 + 0.3 * s + shake, 1.0 + 0.07 * s, 1.0 + 0.2 * s)
		head.position.x += shake * 0.4
		for id in ["EyeR", "EyeL"]:
			(_parts[id] as Node3D).scale = Vector3(1.15 + 0.35 * s, 1.15 + 0.45 * s, 1.0)
		for id in ["BrowR", "BrowL"]:
			(_parts[id] as Node3D).position.y += 0.05 * s
		(_parts.Mouth as Node3D).scale = Vector3(0.55, 0.22, 1.0)
	if yell > 0.0:
		shout(self, _big, yell, _clock)
	_big.visible = yell > 0.0
	for q: Array in _skins:
		(q[0] as ShaderMaterial).set_shader_parameter("tint", (q[1] as Color).lerp(Color("d62a1c"), 0.88 * smoothstep(0.0, 0.75, _strain)))
	_puppet.pull()
	if tilt > 0.01:
		var m := get_child(0) as Node3D
		var tip := Basis(Vector3.RIGHT, tilt)
		var mid := Vector3(0, 0.62, 0)
		m.transform = Transform3D(tip, mid - tip * mid + Vector3(0, -0.12 * tilt, 0)) * m.transform

## Everything about a face when it lets go.
static func shout(s: Santa, big: Node3D, y: float, t: float) -> void:
	big.scale = Vector3(1.0 + 0.05 * sin(t * 71.0), 1.0 + 0.09 * sin(t * 60.0), 1.0) * maxf(0.02, y)
	(s._parts.Mouth as Node3D).visible = y < 0.2
	(s._parts.Beard as Node3D).position.y -= 0.1 * y
	(s._parts.Tache as Node3D).position.y += 0.045 * y
	(s._parts.Head as Node3D).rotation.x -= 0.5 * y
	for id in ["EyeR", "EyeL"]:
		(s._parts[id] as Node3D).scale = Vector3(1.35, lerpf(1.1, 0.22, y), 1.0)
	for id in ["BrowR", "BrowL"]:
		(s._parts[id] as Node3D).position.y -= 0.025 * y

## Arms by hand: raise is forward and up, out is sideways.
func _hold_arms(raise_r: float, out_r: float, raise_l: float, out_l: float) -> void:
	(_parts.ArmR as Node3D).basis = Basis(Vector3.RIGHT, raise_r) * Basis(Vector3.BACK, -out_r) * (_rest.ArmR as Transform3D).basis
	(_parts.ArmL as Node3D).basis = Basis(Vector3.RIGHT, raise_l) * Basis(Vector3.BACK, out_l) * (_rest.ArmL as Transform3D).basis
	for id in ["ForeR", "ForeL"]:
		(_parts[id] as Node3D).transform = _rest[id]

func ears() -> Array:
	var side := Vector3(cos(turn), 0, -sin(turn)) * 0.4
	return [position + Vector3(0, 1.25, 0) + side, position + Vector3(0, 1.25, 0) - side]
