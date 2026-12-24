class_name Trap
extends Node3D
## Every trap warns first, then goes off. Each can also be hit from a distance, and most can be switched off by hand.
## at is in world metres; lv is the running level.

var lv: Level
var at := Vector2.ZERO
var kind := ""
var word := "BONK!"
var t := 0.0
var state := "idle"
var warn := 0.0  # 0 to 1 as it gets closer to going off
var warn_up := 1.6
var off := false  # out of action for good
var stun := 0.0  # seconds out of action after being hit
var _zones: Array[ShaderMaterial] = []
var _lips: Array[Node3D] = []
var _snow: Array[Node3D] = []
var _sign: Node3D
var _swing := 0.0
var _gone := 0.0

static func make(d: Dictionary, level: Level, x0: float) -> Trap:
	var c: Trap = {"glove": Glove, "train": Train, "bucket": Bucket, "toaster": Toaster, "syrup": Syrup, "snowman": Thief,
		"marbles": Marbles, "cushion": Cushion, "vacuum": Vacuum, "present": Surprise, "bauble": Bauble}[d.kind].new()
	c.kind = d.kind
	c.lv = level
	c.at = Vector2(x0 + d.x, d.y)
	c.setup(d, x0)
	return c

func setup(_d: Dictionary, _x0: float) -> void:
	pass

func step(dt: float) -> void:
	t += dt
	warn = 0.0
	if off or stun > 0.0:
		stun = maxf(0.0, stun - dt)
		idle(dt)
		if stun <= 0.0 and not off:
			wake()
	else:
		run(dt)
	pose(dt)

## What it does while working, while out of action, on starting up again, and how it looks either way.
func run(_dt: float) -> void:
	pass
func idle(_dt: float) -> void:
	pass
func wake() -> void:
	to("idle")
func pose(_dt: float) -> void:
	pass

## What Santa could do about it by hand: where, how close he has to be, what it is called and how long it takes.
func fix() -> Dictionary:
	return {}
func fixed() -> void:
	pass

## The places a snowball can hit it, and what happens then.
func aims() -> Array:
	return []
func struck(_what: String) -> void:
	pass

func aim_at(p: Vector3, r: float, v := Vector3.ZERO) -> Dictionary:
	return {id = self, at = p, r = r, v = v, hit = struck}

func to(s: String) -> void:
	state = s
	t = 0.0

func near(x: float, y: float) -> bool:
	return absf(lv.santa.at.x - at.x) < x and absf(lv.santa.at.y - at.y) < y

## A splat of snow that stays until it wakes up.
func dab(on: Node3D, p: Vector3, size := 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var n := Hands.snowball(size)
	n.scale *= Vector3(1.5, 1.3, 0.6)
	n.position = p
	on.add_child(n)
	_snow.append(n)

## Tape on the floor, and along its front edge, showing exactly where the trap can hit.
func zone(x0: float, x1: float, z0 := -0.7, z1 := 0.75, y := -1.0) -> void:
	y = at.y if y < 0.0 else y
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/world/zone.gdshader")
	m.set_shader_parameter("size", Vector2(x1 - x0, z1 - z0))
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(x1 - x0, z1 - z0)
	q.mesh = pm
	q.material_override = m
	q.top_level = true
	q.position = Vector3((x0 + x1) * 0.5, y + 0.014, (z0 + z1) * 0.5)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	_zones.append(m)

## A kid's cardboard sign on strings, right above the trap.
func hang(x: float, up := 3.0) -> void:
	up += 0.35
	_sign = Node3D.new()
	_sign.top_level = true
	_sign.position = Vector3(x, at.y + Houses.FLOOR - 0.25, -1.25)
	add_child(_sign)
	var top := _sign.position.y - at.y
	for d in [-0.62, 0.62]:
		House.slab(_sign, Vector3(d - 0.012, up + 0.55 - top, -0.012), Vector3(d + 0.012, 0, 0.012), Mats.plain(Color("e9dcc2"), 0.9))
	var tilt := Node3D.new()
	tilt.name = "Tilt"
	tilt.position.y = up - top
	tilt.rotation.z = 0.05 if int(x) % 2 == 0 else -0.06
	tilt.scale = Vector3.ONE * 0.84
	_sign.add_child(tilt)
	House.slab(tilt, Vector3(-0.86, -0.645, -0.03), Vector3(0.86, 0.645, 0.0), Mats.textured("cardboard", Color("c79a62"), 0.95))
	if DisplayServer.get_name() == "headless":
		return
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.72, 1.29)
	face.mesh = q
	var ink := Mats.lit_paper(SignArt.texture(self, kind))
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	face.material_override = ink
	face.position.z = 0.006
	tilt.add_child(face)

## Runs every frame it is drawn: tape heat, melting snow, and the sign swinging on its strings.
func looks(dt: float) -> void:
	_gone = move_toward(_gone, 1.0 if off else 0.0, dt * 1.6)
	for m in _zones:
		m.set_shader_parameter("hot", warn)
		m.set_shader_parameter("gone", _gone if off else (0.55 if stun > 0.0 else 0.0))
	for n in _snow.duplicate():
		if stun < 0.6:
			n.scale *= 1.0 - minf(1.0, dt * 5.0)
			n.position.y -= dt * 0.12
			if n.scale.x < 0.1:
				_snow.erase(n)
				n.queue_free()
	if _sign:
		if state in ["punch", "fall", "roll", "squish"] and t < 0.1:
			_swing = 1.0
		_swing = move_toward(_swing, 0.0, dt * 0.5)
		_sign.rotation.z = sin(t * 7.0) * 0.16 * _swing + sin(lv._t * 1.1 + at.x) * 0.012
		if off:  # one string has come loose
			var k := 1.0 - exp(-_gone * 5.0) * cos(_gone * 14.0)
			(_sign.get_node("Tilt") as Node3D).rotation.z = lerpf(0.05, 0.62, k)

func at_3d(up := 0.0, z := 0.0) -> Vector3:
	return Vector3(at.x, at.y + up, z)

# ----------------------------------------------------------------
class Glove extends Trap:
	const REACH := 3.2
	const BIG := 1.18
	var dir := 1
	var ext := 0.0
	var _box: Node3D
	var _glove: Node3D
	func setup(d: Dictionary, _x0: float) -> void:
		dir = d.get("dir", 1)
		position = at_3d()
		_box = Mats.model("jackbox")
		add_child(_box)
		_glove = Mats.model("glove")
		add_child(_glove)
		lv.space_in.wall(at.x - 0.55, at.y, at.x + 0.55, at.y + 1.1)
		zone(at.x - REACH - 1.0, at.x + REACH + 1.0)
		hang(at.x, 3.05)
	func run(_dt: float) -> void:
		var s := lv.santa
		var gap := (s.at.x - at.x) * dir
		match state:
			"idle":
				ext = 0.0
				if lv.angry and absf(s.at.x - at.x) > 0.8:
					dir = 1 if s.at.x > at.x else -1
					gap = absf(s.at.x - at.x)
				if gap > 0.3 and gap < 4.0 and absf(s.at.y - at.y) < 1.7 and s.mode != "scene":
					to("wind")
					Sfx.play("creak", -3)
			"wind":
				var full := 0.8 if lv.angry else 1.0
				warn = minf(1.0, t / full)
				ext = 0.12 + 0.05 * sin(t * 60.0)
				if t > full:
					to("punch")
					Sfx.play("boing", -2)
			"punch":
				ext = minf(1.0, t / 0.1) * REACH
				if t > 0.3:
					to("back")
			"back":
				ext = REACH * maxf(0.0, 1.0 - t / 0.5)
				if t > 2.0:
					to("idle")
		if state == "punch":
			var x0 := at.x + dir * 0.5
			var r := Rect2(minf(x0, x0 + dir * ext), at.y + 0.3, ext, 0.55)
			if r.intersects(s.rect()):
				lv.hurt(self, Vector2(dir * 11.0, 8.5), "punch")
	func idle(dt: float) -> void:
		ext = maxf(0.0, ext - dt * 9.0)
		state = "sulk"
	func wake() -> void:
		to("back")
		t = 1.5  # a moment to get clear
	func pose(_dt: float) -> void:
		var wob := sin(t * 55.0) * (0.03 + 0.05 * warn) if state == "wind" else 0.0
		var sad := 0.08 if off or stun > 0.0 else 0.0
		_box.rotation.z = wob
		_box.scale = Vector3(1.0 - 0.1 * warn + sad, 1.0 + 0.1 * warn - sad, 1.0) * BIG
		_box.rotation.y = lerp_angle(_box.rotation.y, 0.28 * dir, 0.2)
		_glove.visible = ext > 0.02
		_glove.position = Vector3(dir * 0.45, 0.6, 0.05)
		_glove.scale = Vector3(1, 1.25, 1.25)
		_glove.rotation.y = 0.0 if dir > 0 else PI
		(_glove.find_child("Glove", true, false) as Node3D).position = Vector3(ext, 0, 0)
		(_glove.find_child("Glove", true, false) as Node3D).scale = Vector3(1.4, 1.15, 1.15)
		(_glove.find_child("Spring", true, false) as Node3D).scale = Vector3(maxf(0.02, ext), 1, 1)
	func aims() -> Array:
		return [] if off else [aim_at(at_3d(0.62, 0.45), 0.62)]
	func struck(_what: String) -> void:
		if stun <= 0.0:
			lv.fx.say("hmph.", Vector3(0, 1.35, 0.4), "say", 1.5, _box)
			dab(_box, Vector3(-0.05, 0.68, 0.5), 1.7)
			dab(_box, Vector3(0.24, 0.5, 0.48), 0.9)
		stun = 4.5
	func fix() -> Dictionary:
		return {} if ext > 0.2 or state == "punch" else {at = at_3d(2.0, 0.5), reach = 1.55, text = "Shut the box", time = 0.9}
	func fixed() -> void:
		Sfx.play("clunk", 2)
		_box.add_child(_plank(Vector3(0, 0.33, 0.48), 0.09))
		_box.add_child(_plank(Vector3(0, 0.33, 0.49), -0.16))
	## A big sticking plaster across its mouth.
	func _plank(p: Vector3, tilt: float) -> Node3D:
		var n := Mats.model("plaster")
		n.position = p
		n.rotation.z = tilt
		n.scale = Vector3.ONE * 2.2
		return n

class Train extends Trap:
	const BIG := 1.35
	const HALF := 1.22
	const ROOF := 1.06
	const AWAY := Rect2(0, -90, 1, 1)
	var a := 0.0
	var b := 0.0
	var x := 0.0
	var dir := 1
	var _m: Node3D
	var _roof: Dictionary
	var _chug := 0.0
	var _wall := 0  # a stopped train is something to climb on
	func setup(d: Dictionary, x0: float) -> void:
		word = "CHOO CHOO!"
		a = x0 + d.x
		b = x0 + d.to
		x = (a + b) * 0.5
		at.x = x
		_m = Mats.model("train")
		_m.scale = Vector3.ONE * BIG
		add_child(_m)
		var long := b - a + 2.0
		var n := ceili(long / 1.2)
		for i in n:
			var tr := House.put(self, "track", Vector3(a - 1.0 + (i + 0.5) * long / n, at.y, 0))
			tr.scale = Vector3(long / n, 1.0, 1.35)
		zone(a - 1.35, b + 1.35)
		hang(x, 3.05)
		_roof = lv.space_in.ledge(x, at.y + ROOF, x, at.y + ROOF, {kind = "train"})
		_wall = lv.space_in.walls.size()
		lv.space_in.walls.append(AWAY)
		pose(0.0)
	func pose(_dt: float) -> void:
		var still := off or stun > 0.0
		_m.position = Vector3(x + dir * 0.44, at.y + 0.05 + (0.0 if still else absf(sin(t * 14.0)) * 0.02), 0)
		_m.rotation.y = 0.0 if dir > 0 else PI
		_m.rotation.z = lerpf(_m.rotation.z, 0.09 if stun > 0.0 and not off else 0.0, 0.12)
		_roof.a = Vector2(x - HALF, at.y + ROOF)
		_roof.b = Vector2(x + HALF, at.y + ROOF)
		var r := Rect2(x - HALF + 0.1, at.y, HALF * 2.0 - 0.2, ROOF - 0.08)
		if not still:
			lv.space_in.walls[_wall] = AWAY
		elif not r.intersects(lv.santa.rect()):
			lv.space_in.walls[_wall] = r
	func run(dt: float) -> void:
		var speed := 3.9 if lv.angry else 2.9
		if state == "idle":
			_roof.vx = dir * speed
			x += dir * speed * dt
			_chug -= dt
			if _chug < 0.0 and lv.inside:
				_chug = 0.5
				Sfx.play("chug", -17)
				lv.fx.puff(Vector3(x + dir * 0.85, at.y + 1.1, 0), Color(1, 1, 1, 0.7), 4, 0.8, 0.36, 0.8, -0.8)
			if (x > b and dir > 0) or (x < a and dir < 0):
				to("turn")
				_roof.vx = 0.0
				if lv.inside:
					Sfx.play("train_whistle", -9)
		elif t > 0.9:
			dir = -dir
			to("idle")
		at.x = x
		var s := lv.santa
		if state == "idle" and s.at.y < at.y + 0.62 and Rect2(x - HALF, at.y, HALF * 2.0, 0.78).intersects(s.rect()):
			lv.hurt(self, Vector2(dir * 8.0, 9.0), "bonk")
	func idle(_dt: float) -> void:
		_roof.vx = 0.0
		if not off and fmod(t, 0.4) < 0.017:
			lv.fx.puff(Vector3(x + dir * 0.7, at.y + 0.9, 0.3), Color(1, 1, 1, 0.8), 3, 1.0, 0.4, 0.8, -1.0)
	func _riding() -> bool:
		return lv.santa.grounded and is_same(lv.santa.ground, _roof)
	func aims() -> Array:
		return [] if off else [aim_at(Vector3(x, at.y + 0.6, 0.35), 0.95, Vector3(_roof.vx, 0, 0))]
	func struck(_what: String) -> void:
		if stun <= 0.0:
			Sfx.play("fizz", -2)
			Sfx.play("train_whistle", -10, 0.0, 0.7)
			lv.fx.word("SCREECH!", Vector3(x, at.y + 1.9, 0.5))
			dab(_m, Vector3(0.75, 0.42, 0.24), 1.1)
		stun = 5.0
	func fix() -> Dictionary:
		if not _riding() and stun < 0.2:
			return {}
		return {at = Vector3(x, at.y + (3.1 if _riding() else 2.0), 0.5), reach = 1.9, text = "Pull out the key", time = 0.8, tall = 1.5}
	func fixed() -> void:
		Sfx.play("clunk", 0)
		Sfx.play("fizz", -6)

class Bucket extends Trap:
	var _b: Node3D
	var _wire: Node3D
	var _y := 2.75
	var _v := 0.0
	func setup(_d: Dictionary, _x0: float) -> void:
		word = "CLANG!"
		position = at_3d()
		_wire = House.put(self, "tripwire", Vector3(0, 0, 0))
		_wire.scale = Vector3(1.2, 1.2, 1.2)
		zone(at.x - 0.45, at.x + 0.45, -0.95, 0.95)
		hang(at.x + 1.35, 3.0)
		House.slab(self, Vector3(-0.55, 2.62, -1.3), Vector3(0.55, 2.7, 0.5), Mats.textured("wood", Color("a86e42"), 0.6))
		_b = House.put(self, "bucket", Vector3(-0.1, 2.75, 0.0), 0, 1.6)
		_b.rotation.z = -0.16
	func run(dt: float) -> void:
		var s := lv.santa
		match state:
			"idle":
				_b.rotation.z = -0.16 + sin(t * 1.4) * 0.05
				if s.at.y < at.y + 0.13 and absf(s.at.x - at.x) < 0.36 and s.mode == "play" and s.safe <= 0.0:
					to("fall")
					s.hold(0.55)
					_v = 0.0
					Sfx.play("snap")
					Sfx.play("whoa")
					lv.fx.say("uh oh.", Vector3(0, 1.9, 0.4), "say", 0.8, s)
					_wire.hide()
			"fall", "spill":
				if t > 0.16:
					_v += 30.0 * dt
					_y -= _v * dt
					_b.rotation.z += dt * 7.0
				_b.position.y = _y
				if state == "fall":
					_b.position.x = lerpf(_b.position.x, s.at.x - at.x, 1.0 - exp(-10.0 * dt))
				var on_him := near(0.7, 1.5) and s.hittable() if state == "spill" else near(1.4, 1.5)
				if _y < 1.2 and (on_him or state == "fall"):
					_b.hide()
					lv.fx.puff(at_3d(1.4, 0.3), Color("fffaf0"), 34, 4.5, 0.95, 1.1, 1.5)
					if on_him:
						lv.hurt(self, Vector2(s.facing * 2.0, 6.0), "clang", true)
						s.wear("bucket")
					off = true
				elif _y < 0.55:
					_b.position.y = 0.62
					_b.rotation = Vector3(0, 0.4, PI)
					Sfx.play("clang", -4)
					lv.fx.puff(at_3d(0.4, 0.3), Color("fffaf0"), 34, 4.5, 0.95, 1.1, 1.5)
					lv.fx.word("CLANG!", at_3d(1.7, 0.5))
					off = true
	func aims() -> Array:
		return [] if off or state != "idle" else [aim_at(at_3d(3.05, 0.1), 0.55), aim_at(at_3d(0.3, 0.3), 0.45)]
	func struck(_what: String) -> void:
		if state == "idle":
			to("spill")
			_wire.hide()
			Sfx.play("snap")
	func fix() -> Dictionary:
		return {} if state != "idle" else {at = at_3d(1.75, 0.6), reach = 1.15, text = "Untie the string", time = 0.7}
	func fixed() -> void:
		_wire.hide()
		_b.rotation.z = 0.0
		Sfx.play("snip", 2)

class Toaster extends Trap:
	const FLIGHT := 1.05
	const G := 11.0
	const BIG := 1.55
	var _m: Node3D
	var _from := Vector3.ZERO
	var _shots := 0
	var _fly: Array[Dictionary] = []
	var _steam := 0.0
	func setup(d: Dictionary, _x0: float) -> void:
		word = "DING!"
		warn_up = 2.6
		_from = Vector3(at.x, at.y + d.top + 0.75, d.z)
		_m = House.put(self, "toaster", Vector3(at.x, at.y + d.top, d.z + 0.1), 8, BIG)
		hang(at.x + 0.05, 3.05)
	func run(dt: float) -> void:
		var s := lv.santa
		match state:
			"idle":
				_m.scale = _m.scale.lerp(Vector3.ONE * BIG, minf(1.0, dt * 12.0))
				if t > (1.5 if lv.angry else 2.1) and near(4.2, 1.8) and not s.syrup:
					to("wind")
			"wind":
				warn = minf(1.0, t / 0.85)
				_m.scale = Vector3.ONE * BIG * Vector3(1.0 + 0.05 * sin(t * 60.0), 1.0 - 0.22 * warn, 1.0)
				if t > 0.85:
					to("idle")
					Sfx.play("toast", -4)
					_m.scale = Vector3(0.9, 1.35, 0.9) * BIG
					# Aims a little behind a runner, so standing still is what gets you.
					_launch(s.at.x + s.vel.x * 0.5)
					_shots += 1
					if lv.angry:
						_launch(s.at.x + s.vel.x * 0.5 - 1.9 * s.facing)
	func idle(dt: float) -> void:
		state = "idle"
		_m.scale = _m.scale.lerp(Vector3(1.04, 0.9, 1.04) * BIG, minf(1.0, dt * 8.0))
		_steam -= dt
		if _steam < 0.0 and not off:
			_steam = 0.22
			lv.fx.puff(_from + Vector3(randf_range(-0.3, 0.3), 0.1, 0.1), Color(1, 1, 1, 0.75), 3, 1.4, 0.5, 1.1, -1.6)
	func pose(dt: float) -> void:
		var s := lv.santa
		for e: Dictionary in _fly.duplicate():
			e.age += dt
			var n: Node3D = e.node
			if e.age < FLIGHT + 0.05:
				e.v.y -= G * dt
				n.position += e.v * dt
				n.rotation += Vector3(3.0, 5.0, 7.0) * dt
				var p := n.position
				if absf(p.z) < 0.55 and s.rect().grow(0.12).has_point(Vector2(p.x, p.y)) and s.hittable():
					lv.hurt(self, Vector2(signf(s.at.x - at.x + 0.01) * 4.5, 6.5), "bonk")
					for id in ["toast", "toast2", "toast3"]:
						if s.wear(id):
							break
					e.age = 99.0
			elif e.age < 90.0:
				n.position.y = at.y + 0.05
				n.rotation = Vector3(-PI * 0.5, 0, n.rotation.z)
				(e.ring as Node3D).hide()
			var k := minf(1.0, e.age / FLIGHT)
			((e.ring as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("near", k)
			if e.age > FLIGHT + 1.0:
				n.queue_free()
				(e.ring as Node3D).queue_free()
				_fly.erase(e)
	## A chalk ring marks the landing spot; the outer line shrinks in as the toast comes down.
	func _launch(x: float) -> void:
		x = clampf(x, at.x - 4.4, at.x + 3.0)
		var n := House.put(self, "toast", _from, 0, 1.75)
		var d := Vector3(x, at.y + 0.1, 0) - _from
		var ring := Trap.chalk(0.95)
		ring.position = Vector3(x, at.y + 0.025, 0)
		add_child(ring)
		_fly.append({node = n, ring = ring, age = 0.0, v = Vector3(d.x / FLIGHT, (d.y + 0.5 * G * FLIGHT * FLIGHT) / FLIGHT, d.z / FLIGHT)})
	func aims() -> Array:
		return [] if off else [aim_at(_from + Vector3(0, -0.25, 0.3), 0.62)]
	func struck(_what: String) -> void:
		if stun <= 0.0:
			Sfx.play("fizz", 2)
			dab(_m, Vector3(0, 0.46, 0.14), 1.0)
			lv.fx.word("PFFFF!", _from + Vector3(0, 0.9, 0.5))
		stun = 8.0
	func fix() -> Dictionary:
		return {at = at_3d(2.35, -0.6), reach = 1.4, text = "Unplug the toaster", time = 0.9}
	func fixed() -> void:
		Sfx.play("clunk", 0)

## A ring drawn on the floor: near goes from 0 to 1 as whatever it is lands.
static func chalk(r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * r * 2.0
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/world/chalk.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

class Syrup extends Trap:
	var _sound := 0.0
	var _m: Node3D
	func setup(_d: Dictionary, _x0: float) -> void:
		position = at_3d(0.005)
		_m = House.put(self, "syrup", Vector3(0, 0, 0.0), 0, 1.1)
		hang(at.x + 0.3, 3.0)
	func run(dt: float) -> void:
		var s := lv.santa
		_sound -= dt
		s.syrup = s.grounded and s.at.y < at.y + 0.1 and s.at.y > at.y - 0.1 and absf(s.at.x - at.x) < 1.15
		if s.syrup:
			s.sticky = 9.0
			if _sound < 0.0 and absf(s.vel.x) > 0.5:
				_sound = 0.24
				Sfx.play("squelch", -4, 0.15)
	func aims() -> Array:
		return [] if off else [aim_at(at_3d(0.12, 0.35), 0.8)]
	func struck(_what: String) -> void:
		off = true
		lv.santa.syrup = false
		Sfx.play("ice", 0)
		lv.fx.word("CRACKLE!", at_3d(1.0, 0.5))
		for mi: MeshInstance3D in _m.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(i).resource_name.begins_with("syrup") and not mi.mesh.surface_get_material(i).resource_name.contains("bottle"):
					mi.set_surface_override_material(i, Mats.plain(Color("cfe6f2"), 0.08))
	func fix() -> Dictionary:
		return {at = at_3d(1.75, 0.6), reach = 1.5, text = "Lick it up", time = 1.4}
	func fixed() -> void:
		lv.santa.syrup = false
		Sfx.play("slurp", 2)
		_m.hide()

## Harmless on their own. What you slide into is not.
class Marbles extends Trap:
	var _m: Node3D
	func setup(_d: Dictionary, _x0: float) -> void:
		word = "WHOOPS!"
		position = at_3d()
		_m = House.put(self, "marbles", Vector3(0, 0, 0.1), 0, 1.15)
		zone(at.x - 1.25, at.x + 1.25)
		hang(at.x + 0.3, 3.0)
	func run(_dt: float) -> void:
		var s := lv.santa
		_m.rotation.y = sin(t * 30.0) * 0.12 * maxf(0.0, 1.0 - t * 1.5) if state == "roll" else 0.0
		if t > 0.8 and s.grounded and s.mode == "play" and s.safe <= 0.0 and near(1.0, 0.2) and absf(s.vel.x) > 1.0:
			to("roll")
			s.slip(1 if s.vel.x > 0.0 else -1)
			lv.hands.fumble()
			lv.gag(self, 2)
			Sfx.play("slip")
			Sfx.play("marbles", -2)
			Sfx.play("whoa", -3)
	func aims() -> Array:
		return [] if off else [aim_at(at_3d(0.15, 0.3), 0.85)]
	func struck(_what: String) -> void:
		off = true
		_m.hide()
		Sfx.play("marbles", 2)
		lv.fx.bits(at_3d(0.2, 0.1), [Color("c8323a"), Color("2f77b8"), Color("3c9a5f"), Color("e0a02c"), Color("8a56b0")], 24, 6.0, 0.09)
		lv.fx.word("SCATTER!", at_3d(1.1, 0.5))
	func fix() -> Dictionary:
		return {at = at_3d(1.75, 0.6), reach = 1.7, text = "Pick them up", time = 0.9}
	func fixed() -> void:
		_m.hide()
		Sfx.play("marbles", -6)

## A rude cushion that is also a very good springboard.
class Cushion extends Trap:
	const BIG := 1.4
	var _m: Node3D
	func setup(_d: Dictionary, _x0: float) -> void:
		word = "PFFFRRT!"
		position = at_3d()
		_m = House.put(self, "cushion", Vector3(0, 0, 0.05), 0, BIG)
		hang(at.x, 3.1)
	func run(_dt: float) -> void:
		var s := lv.santa
		var k := exp(-t * 5.0) * cos(t * 22.0) if state == "squish" else 0.0
		_m.scale = Vector3(BIG + 0.45 * k, BIG * (1.0 - 0.75 * k), BIG + 0.45 * k)
		if (state == "idle" or t > 0.45) and s.mode in ["play", "hurt", "slip"] and s.vel.y <= 0.1 and absf(s.at.x - at.x) < 0.8 and s.at.y < at.y + 0.25 and s.at.y > at.y - 0.2:
			s.vel.y = 12.4
			s.grounded = false
			s._rising = false
			if s.mode == "slip":
				s.mode = "play"
			s.squash(0.4)
			_toot()
			lv.gag(self, 1)
			lv.kid_says(["ew...", "that was you...", "...excuse you."].pick_random())
	func _toot() -> void:
		to("squish")
		Sfx.play("fart", 3, 0.12)
		lv.fx.puff(at_3d(0.3, 0.4), Color(0.66, 0.86, 0.4, 0.8), 18, 3.0, 0.7, 1.1, -0.6)
	func aims() -> Array:
		return [aim_at(at_3d(0.35, 0.2), 0.7)]
	func struck(_what: String) -> void:
		_toot()
		lv.fx.word(word, at_3d(1.3, 0.5), Color("a6d86a"))
		if randf() < 0.6:
			lv.quip("that was NOT me.", 0.3)

## The robot vacuum does laps of the bedroom with the cat on top. It wants his trousers.
class Vacuum extends Trap:
	const BIG := 1.4
	const TOP := 1.25
	const HALF := 0.85
	var a := 0.0
	var b := 0.0
	var dir := -1
	var fed := false
	var _m: Node3D
	var _loot: Node3D
	var _top: Dictionary
	var _hum := 0.0
	var _toy := {}  # the yarn it has gone after
	var _cat := Vector3.ZERO
	func setup(d: Dictionary, x0: float) -> void:
		a = x0 + d.x
		b = x0 + d.to
		at.x = b
		_m = Mats.model("vacuum")
		add_child(_m)
		_loot = House.put(_m, "trousers", Vector3(-0.5, 0.0, 0.0), 0, 1.0)
		_loot.hide()
		_top = lv.space_in.ledge(at.x, at.y + TOP, at.x, at.y + TOP, {bounce = 12.5, kind = "cat"})
		zone(a - 0.9, b + 0.9)
		hang((a + b) * 0.5, 3.1)
		_cat = Vector3(at.x, at.y + 0.47, 0.1)
		pose(0.0)
	func pose(dt: float) -> void:
		_m.position = Vector3(at.x, at.y, 0.12)
		# The eyes are on the camera side, so it turns by flipping, not by spinning.
		_m.scale = Vector3(BIG * (1.0 if dir > 0 else -1.0), BIG, BIG)
		_m.rotation.y = _m.rotation.y + dt * 8.0 if stun > 0.0 and not off else lerp_angle(_m.rotation.y, 0.0, minf(1.0, dt * 8.0))
		var cat := lv.house.cat
		cat.scale = Vector3.ONE * 1.12
		var seat := Vector3(at.x, at.y + 0.47 + (absf(sin(t * 21.0)) * 0.015 if not off else 0.0), 0.1)
		if _toy.is_empty():
			_cat = seat
			cat.rotation.y = 0.5 * dir + (_m.rotation.y if stun > 0.0 else 0.0)
		else:  # sat with its yarn, somewhere he will not trip over it
			var k := minf(1.0, dt * 5.0)
			_cat = _cat.lerp(Vector3(_toy.at.x + 0.7, at.y, -1.0), k)
			cat.rotation.y = lerp_angle(cat.rotation.y, -0.5 + sin(t * 3.0) * 0.12, k)
		cat.position = _cat - Vector3(Level.HOUSE_X, 0, 0)
		_loot.rotation.y = sin(t * 9.0) * 0.25 if not off else 0.0
		_top.a = Vector2(at.x - 0.75, at.y + TOP)
		_top.b = Vector2(at.x + 0.75, at.y + TOP)
		_top.off = not _toy.is_empty()
	func run(dt: float) -> void:
		var s := lv.santa
		if state == "idle":
			at.x += dir * (3.0 if lv.angry else 2.0) * dt
			if (at.x > b and dir > 0) or (at.x < a and dir < 0):
				to("turn")
			_hum -= dt
			if _hum < 0.0 and near(7.0, 2.0):
				_hum = 0.8
				Sfx.play("vacuum", -19, 0.03)
		elif t > (0.6 if lv.angry else 0.9):
			dir = -dir
			to("idle")
		if s.at.y < at.y + 0.75 and s.at.y > at.y - 0.4 and absf(s.at.x - at.x) < HALF - 0.1 + Santa.HALF and s.hittable():
			word = "YOINK!" if not fed else "MROW!"
			lv.hurt(self, Vector2(signf(s.at.x - at.x + 0.01) * 6.5, 9.0), "rip" if not fed else "bonk")
			if not fed:
				fed = true
				_loot.show()
				s.wear("boxers")
				lv.quip("my trousers!", 0.7)
				Sfx.play("vacuum", -2)
	func aims() -> Array:
		return [] if off else [aim_at(Vector3(at.x, at.y + 0.6, 0.4), 0.8, Vector3(dir * 2.0 if state == "idle" and stun <= 0.0 else 0.0, 0, 0))]
	func struck(what: String) -> void:
		if what == "yarn":
			for e in lv.hands.loose:
				if e.kind == "yarn":
					_toy = e
					e.rest = false
					e.v = Vector2(signf(e.v.x) * 1.0, 3.0)
			off = true
			stun = 0.0
			lv.fixed_n += 1
			Sfx.play("meow", 2)
			lv.fx.say("YARN.", Vector3(0, 0.95, 0.4), "cat", 1.6, lv.house.cat)
			_return()
			return
		if stun <= 0.0:
			Sfx.play("meow", -2)
			lv.fx.word("WHEEE!", Vector3(at.x, at.y + 1.9, 0.5))
		stun = 4.0
	func fix() -> Dictionary:
		return {} if stun < 0.2 else {at = Vector3(at.x, at.y + 2.3, 0.5), reach = 1.6, text = "Switch it off", time = 0.7}
	func fixed() -> void:
		Sfx.play("clunk", 0)
		lv.fx.say("rude.", Vector3(0, 0.95, 0.4), "cat", 1.4, lv.house.cat)
		_return()
	func _return() -> void:
		if fed:  # it gives them back, slightly chewed
			fed = false
			_loot.hide()
			lv.santa.take_off("boxers")
			lv.quip("my trousers! slightly chewed.", 0.8)

## A present that says it is not a trap.
class Surprise extends Trap:
	const REACH := 2.1
	const BIG := 1.25
	var ext := 0.0
	var _gift: Node3D
	var _glove: Node3D
	var _spent := 0.0
	func setup(d: Dictionary, _x0: float) -> void:
		word = "SURPRISE!"
		position = at_3d(0.0, d.get("z", -0.3))
		_gift = House.put(self, "gift_trap", Vector3.ZERO, -14, BIG)
		_glove = Mats.model("glove")
		_glove.rotation.z = PI * 0.5
		_glove.position.y = 0.6
		add_child(_glove)
		zone(at.x - 0.85, at.x + 0.85)
		hang(at.x, 3.15)
	func run(dt: float) -> void:
		var s := lv.santa
		_spent = maxf(0.0, _spent - dt)
		match state:
			"idle":
				ext = 0.0
				if t > 0.3 and _spent <= 0.0 and near(1.1, 1.9) and s.mode in ["play", "held", "slip"]:
					to("wind")
					Sfx.play("creak", -4)
			"wind":
				warn = minf(1.0, t / 0.8)
				if t > 0.8:
					_pop()
			"punch":
				ext = minf(1.0, t / 0.08) * REACH
				if t > 0.34:
					to("back")
			"back":
				ext = REACH * maxf(0.0, 1.0 - t / 0.45)
				if t > 1.1:
					to("idle")
		if state == "punch" and Rect2(at.x - 0.42, at.y + 0.3, 0.84, ext + 0.3).intersects(s.rect()):
			lv.hurt(self, Vector2(s.facing * 1.6, 15.0), "punch")
	func _pop() -> void:
		to("punch")
		Sfx.play("boing", -2)
		lv.fx.puff(at_3d(0.7, 0.0), Color("ffe08a"), 12, 4.0, 0.3, 0.6)
	func idle(_dt: float) -> void:
		ext = 0.0
	func pose(_dt: float) -> void:
		_gift.rotation.z = sin(t * 50.0) * 0.09 if state == "wind" and not off else 0.0
		_gift.scale = Vector3.ONE * BIG * (Vector3(1.0, 1.0 + 0.14 * absf(sin(t * 24.0)), 1.0) if state == "wind" and not off else Vector3.ONE)
		_glove.visible = ext > 0.02
		(_glove.find_child("Glove", true, false) as Node3D).position = Vector3(ext, 0, 0)
		(_glove.find_child("Glove", true, false) as Node3D).scale = Vector3.ONE * 1.3
		(_glove.find_child("Spring", true, false) as Node3D).scale = Vector3(maxf(0.02, ext), 1, 1)
	func aims() -> Array:
		return [] if off else [aim_at(at_3d(0.55, 0.0), 0.62)]
	func struck(_what: String) -> void:
		if state in ["idle", "wind"] and _spent <= 0.0:
			_pop()
			lv.fx.word(word, at_3d(3.0, 0.4))
		_spent = 5.0
	func fix() -> Dictionary:
		return {} if ext > 0.2 or state == "punch" else {at = at_3d(2.1, 0.5), reach = 1.7, text = "Tie it shut", time = 0.75}
	func fixed() -> void:
		Sfx.play("squeeze", -2)
		var n := House.put(_gift, "lights_wrap", Vector3(0, -0.12, 0), 0, 1.0)
		n.scale = Vector3(1.32, 1.0, 1.26)

## Waits in a cardboard chute until everything is delivered, then chases him all the way to the fireplace.
class Bauble extends Trap:
	const R := 0.7
	var dir := 1
	var v := Vector2.ZERO
	var p := Vector2.ZERO  # its middle
	var _x0 := 0.0
	var _m: Node3D
	var _grumble := 0.0
	var _spare := 0.0  # just bounced off the top
	var _slow := 0.0
	func setup(_d: Dictionary, x0: float) -> void:
		_x0 = x0
		word = "SPLAT!"
		House.put(self, "chute", Vector3(at.x, at.y + 2.4, -1.3), 180, 1.0)
		p = Vector2(at.x + 0.05, at.y + 2.4)
		_m = House.put(self, "bigbauble", Vector3(p.x, p.y, -1.3), 0, 0.55)
		state = "wait"
	func _ground(x: float) -> float:
		if dir > 0:
			return Houses.FLOOR if x < lv.house.def.stairs.top else lv.house.stair_y(x, true)
		return lv.house.stair_y(x, false)
	func run(dt: float) -> void:
		var s := lv.santa
		match state:
			"wait":
				if lv.state == "escape":
					to("rumble")
					Sfx.play("rumble", 2)
					lv.fx.word("RUMBLE", Vector3(at.x + 1.3, at.y + 2.9, 0.4), Color("ff8a5c"), 0.8)
			"rumble":
				_m.position = Vector3(p.x + sin(t * 60.0) * 0.04, p.y + cos(t * 53.0) * 0.04, -1.3)
				lv._shake = maxf(lv._shake, 0.22)
				if t > 1.05:
					to("roll")
					v = Vector2(4.6, 1.0)
					Sfx.play("whoosh")
			"roll":
				_slow = maxf(0.0, _slow - dt)
				v.y -= 30.0 * dt
				var top := (lv.house.def.chase as float) * (0.3 if _slow > 0.0 else 1.0)
				v.x = move_toward(v.x, dir * top, (26.0 if _slow > 0.0 else 9.0) * dt)
				p += v * dt
				var x := p.x - _x0
				var g := _ground(x) + R
				if p.y < g:
					p.y = g
					if v.y < -5.0:
						Sfx.play("land", 4)
						lv._shake = maxf(lv._shake, 0.35)
						lv.fx.puff(Vector3(p.x, p.y - R, 0.3), Color(0.95, 0.88, 0.75, 0.6), 10, 3.0, 0.5, 0.5)
						v.y *= -0.36
					else:
						v.y = 0.0
					# It hops over whatever is in the way rather than stopping to argue.
					for tr in lv.traps_in:
						if (tr is Trap.Glove or (tr is Trap.Train and (tr.off or tr.stun > 0.0))) and absf(tr.at.y - (g - R)) < 0.3 and (tr.at.x - p.x) * dir > 0.0 and (tr.at.x - p.x) * dir < (2.4 if tr is Trap.Train else 1.4):
							v.y = 9.0 if tr is Trap.Train else 8.0
				if x > lv.house.width - R and dir > 0:
					dir = -1
					v.x = -3.0
					Sfx.play("crash", -5)
					lv._shake = 0.4
				if x < R + 0.15 and dir < 0:
					to("gone")
					_m.hide()
					Sfx.play("shatter", 2)
					lv.fx.bits(Vector3(p.x, p.y, 0.4), [Color("c4323a"), Color("e8c25a")], 40, 8.0, 0.11)
					lv.fx.stars(Vector3(p.x, p.y, 0.6), 14, 8.0)
					lv.fx.word("CRASH!", Vector3(p.x + 1.4, p.y + 1.0, 0.5))
				_grumble -= dt
				_spare -= dt
				if _grumble < 0.0 and absf(s.at.x - p.x) < 9.0:
					_grumble = 1.1
					Sfx.play("rumble", -7)
				var deep := Level.FAR * smoothstep(lv.house.def.stairs.top - 1.7, lv.house.def.stairs.top, x) if dir > 0 else move_toward(_m.position.z, 0.0, dt * 5.0)
				_m.position = Vector3(p.x, p.y, lerpf(-1.3, 0.0, minf(1.0, t * 2.4)) if x < 6.0 and dir > 0 else deep)
				_m.scale = Vector3.ONE * lerpf(0.55, R, minf(1.0, t * 2.4))
				_m.rotation.z -= v.x / R * dt
				if state == "roll" and s.mode != "scene":
					var r := s.rect()
					var near_p := p.clamp(r.position, r.end)
					if near_p.distance_to(p) < R * 0.94:
						if s.at.y > p.y + R * 0.3 and s.vel.y <= 0.5 and s.mode in ["play", "hurt", "slip"]:
							_spare = 0.5
							s.vel.y = 12.5
							s.grounded = false
							s.squash(0.3)
							Sfx.play("boing_big", -3)
							lv.fx.word("BOING!", lv._santa_mid(1.6))
						elif s.hittable() and _spare <= 0.0:
							lv.hurt(self, Vector2.ZERO, "flatten", false, "flat")
	func aims() -> Array:
		return [aim_at(_m.position + Vector3(0, 0, 0.3), 0.75, Vector3(v.x, 0, 0))] if state == "roll" else []
	func struck(_what: String) -> void:
		if _slow <= 0.0:
			lv.fx.word("TINK!", _m.position + Vector3(0, 1.2, 0.6))
			Sfx.play("ice", -4)
		_slow = 1.5

## A snowman with a cold head. He takes Santa's hat and hops off with it until he is snowballed or sat on.
class Thief extends Trap:
	const LEFT := 6.6
	const RIGHT := 18.0
	const TOP := 1.92
	const GATE := 19.2  # Santa will not go to work bareheaded
	var z := 1.35
	var up := 0.0
	var knocks := 0
	var _m: Node3D
	var _hat: Node3D
	var _nose: Node3D
	var _head: Dictionary
	var _hop := Vector2.ZERO  # from, to
	var _long := 0.4
	var _high := 0.7
	var _hops := 0
	var _hp := Vector2.ZERO
	var _hv := Vector2.ZERO
	var _hz := 0.0
	var _nag := 0.0
	var _yaw := 0.0
	var _squish := 0.0
	func setup(_d: Dictionary, _x0: float) -> void:
		word = "YOINK!"
		_m = House.put(self, "snowman", Vector3(at.x, 0, z))
		_nose = _m.find_child("Nose", true, false)
		_head = lv.space_out.ledge(at.x - 0.5, TOP, at.x + 0.5, TOP, {bounce = 13.0, kind = "snowman", trap = self})
	## On another try he has already learnt his lesson.
	func tame() -> void:
		knocks = 2
		_nose.hide()
		to("lost")
	func has_hat() -> bool:
		return _hat != null and state != "lost"
	func hat_at() -> Vector2:  # where the player should be looking
		return _hp if state == "lost" else at
	func run(dt: float) -> void:
		var s := lv.santa
		match state:
			"wait", "idle":
				if s.hat_on and absf(s.at.x - at.x) < 2.4 and s.at.y < 2.4 and s.mode == "play":
					to("snatch")
					Sfx.play("whoosh", -2)
			"snatch":
				if _hat == null and t > 0.16:
					_hat = s.hat_copy()
					_hp = s.at + Vector2(0, 1.75)
					add_child(_hat)
					s.hat(false)
					s.squash(-0.25)
					Sfx.play("pop", 2)
					Sfx.play("giggle", -4)
					lv.fx.word(word, lv._santa_mid(2.2))
				if t > 0.5:
					lv.quip("my HAT!", 0.1)
					lv.stole()
					_hops = 1
					to("land")
			"land":
				up = 0.0
				if t > 0.1:
					_next()
			"hop":
				var k := minf(1.0, t / _long)
				at.x = lerpf(_hop.x, _hop.y, k)
				up = 4.0 * _high * k * (1.0 - k)
				if k >= 1.0:
					to("land")
					_squish = -0.22
					Sfx.play("step_snow", -4)
					lv.fx.puff(Vector3(at.x, 0.1, z + 0.3), Color.WHITE, 7, 2.0, 0.4, 0.5, 2.0)
			"taunt":
				if t > 1.15 or (t > 0.4 and absf(s.at.x - at.x) < 1.5):
					_next()
			"ouch":
				if t > 0.9:
					_hops = 0
					_next()
			"lost":
				_loose_hat(dt)
		if state != "wait" and state != "idle" and state != "snatch" and state != "lost":
			z = move_toward(z, Street.LANE - 0.1, dt * 3.0)
		if not s.hat_on and s.at.x > GATE:
			s.at.x = GATE
			s.vel.x = minf(0.0, s.vel.x)
			_nag -= dt
			if _nag <= 0.0:
				_nag = 2.6
				lv.fx.say("not without my hat!", Vector3(0, 1.95, 0.4), "say", 1.8, s)
				Sfx.play("mumble1", -6)
	func _next() -> void:
		var s := lv.santa
		var gap := s.at.x - at.x
		if (_hops >= 3 or absf(gap) > 6.0) and absf(gap) > 1.6:
			_hops = 0
			to("taunt")
			lv.fx.say((Houses.THIEF as Array).pick_random(), Vector3(0, 2.75, 0.4), "say", 1.3, _m)
			Sfx.play("giggle", -8, 0.1, 0.8)
			return
		_hops += 1
		var away := -signf(gap) if gap != 0.0 else 1.0
		var goal := at.x + away * 2.1
		to("hop")
		if goal > RIGHT or goal < LEFT:  # cornered, so over the top
			_hop = Vector2(at.x, clampf(s.at.x - away * 3.4, LEFT, RIGHT))
			_long = 0.85
			_high = 3.0
			Sfx.play("rise", -8)
		else:
			_hop = Vector2(at.x, goal)
			_long = 0.42
			_high = 0.75
			Sfx.play("boing", -14, 0.1)
	func _loose_hat(dt: float) -> void:
		if _hat == null:
			return
		var s := lv.santa
		_hv.y -= 24.0 * dt
		_hp += _hv * dt
		_hp.x = clampf(_hp.x, LEFT - 1.0, GATE - 0.4)
		_hz = move_toward(_hz, Street.LANE, dt * 2.0)
		if _hp.y < 0.12:
			_hp.y = 0.12
			_hv = Vector2(_hv.x * 0.4, absf(_hv.y) * 0.3 if absf(_hv.y) > 3.0 else 0.0)
		if t > 0.35 and absf(s.at.x - _hp.x) < 0.75 and _hp.y < s.at.y + 1.7 and _hp.y > s.at.y - 0.7:
			_hat.queue_free()
			_hat = null
			s.hat(true)
			s.squash(0.25)
			lv.hat_back()
	func pose(dt: float) -> void:
		var s := lv.santa
		_squish = lerpf(_squish, 0.0, 1.0 - exp(-9.0 * dt))
		var stretch := 0.16 if state == "hop" and t < _long * 0.4 else 0.0
		_m.position = Vector3(at.x, up, z)
		_m.scale = Vector3(1.0 - _squish * 0.6 - stretch * 0.5, 1.0 + _squish + stretch, 1.0 - _squish * 0.6 - stretch * 0.5)
		var turn := clampf((s.at.x - at.x) * 0.3, -1.0, 1.0)
		if state == "hop":
			turn = signf(_hop.y - _hop.x) * 0.9
		_yaw = lerp_angle(_yaw, turn, 1.0 - exp(-7.0 * dt))
		_m.rotation = Vector3(0, _yaw, 0)
		var arm := _m.find_child("Arm", true, false) as Node3D
		match state:
			"snatch":
				arm.rotation.z = lerpf(arm.rotation.z, 1.7 if t < 0.12 else -0.9, minf(1.0, dt * 22.0))
				_m.rotation.z = -0.22 * signf(s.at.x - at.x) * sin(minf(1.0, t / 0.4) * PI)
			"taunt":
				_m.rotation.z = sin(t * 13.0) * 0.13
				arm.rotation.z = 0.7 + sin(t * 17.0) * 0.5
			"ouch":
				_m.rotation.z = sin(t * 26.0) * 0.16 * (1.0 - t)
				_m.rotation.x = -0.18
				arm.rotation.z = lerpf(arm.rotation.z, 1.2, minf(1.0, dt * 9.0))
			"lost":
				_m.rotation.x = 0.13
				arm.rotation.z = lerpf(arm.rotation.z, -1.35, minf(1.0, dt * 4.0))
			_:
				arm.rotation.z = lerpf(arm.rotation.z, 0.25, minf(1.0, dt * 8.0))
		_head.a = Vector2(at.x - 0.5, up + TOP)
		_head.b = Vector2(at.x + 0.5, up + TOP)
		if _hat == null:
			return
		if state == "snatch":
			var k := clampf((t - 0.16) / 0.3, 0.0, 1.0)
			var goal := _m.transform * Vector3(0, 2.2, 0)
			var from := Vector3(_hp.x, _hp.y, Street.LANE)
			_hat.position = from.lerp(goal, k) + Vector3(0, sin(k * PI) * 0.9, 0)
			_hat.rotation = Vector3(0, k * TAU, 0)
		elif state == "lost":
			_hat.position = Vector3(_hp.x, _hp.y, _hz)
			_hat.rotation.z += _hv.x * dt * 2.0
			_hat.rotation.z = lerp_angle(_hat.rotation.z, 0.0, minf(1.0, dt * (8.0 if _hp.y < 0.2 else 0.0)))
		else:
			_hat.transform = _m.transform * Transform3D(Basis(Vector3.BACK, 0.1 + sin(lv._t * 9.0) * 0.04).scaled(Vector3.ONE * 1.15), Vector3(0.0, 2.2, 0.0))
	func aims() -> Array:
		var q := aim_at(Vector3(at.x, up + 1.25, z + 0.25), 0.68)
		q.soon = _soon
		return [q]
	## Where he will be by the time a snowball gets there, counting the next hop too.
	func _soon(fly: float) -> Vector3:
		var x := at.x
		var y := up
		if state == "hop":
			var k := (t + fly) / _long
			x = lerpf(_hop.x, _hop.y, minf(1.0, k))
			y = 4.0 * _high * k * (1.0 - k) if k < 1.0 else 0.0
			if k > 1.2 and _hops < 3:
				x = clampf(x + signf(_hop.y - _hop.x) * 5.0 * (t + fly - _long - 0.1), LEFT, RIGHT)
				y = 0.5
		return Vector3(x, y + 1.25, z + 0.25)
	func struck(_what: String) -> void:
		_squish = 0.16
		match state:
			"wait", "idle", "snatch":
				lv.fx.say("hey!", Vector3(0, 2.6, 0.4), "say", 1.0, _m)
			"lost":
				lv.fx.say(["ow.", "I said sorry.", "I know, I know."].pick_random(), Vector3(0, 2.5, 0.4), "say", 1.2, _m)
			_:
				knocks += 1
				if knocks == 1:
					_nose.hide()
					lv.fx.bits(Vector3(at.x, up + 1.7, z + 0.5), [Color("e07a28")], 3, 4.0, 0.12)
					lv.fx.say("my NOSE!", Vector3(0, 2.75, 0.4), "say", 1.2, _m)
					up = 0.0
					to("ouch")
				else:
					_drop()
	## Santa landed on him.
	func sat_on() -> void:
		_squish = -0.34
		if has_hat():
			_nose.hide()
			_drop()
		else:
			lv.fx.say("oof.", Vector3(0, 2.4, 0.4), "say", 1.0, _m)
	func _drop() -> void:
		up = 0.0
		_hp = Vector2(at.x, 2.3)
		_hz = z
		_hv = Vector2(clampf(lv.santa.at.x - at.x, -2.2, 2.2), 6.5)
		to("lost")
		Sfx.play("pop", 3)
		Sfx.play("sulk", -2)
		lv.fx.puff(Vector3(at.x, 1.9, z + 0.3), Color.WHITE, 24, 4.0, 0.5, 0.7, 3.0)
		lv.fx.say("fine. it was itchy.", Vector3(0, 2.5, 0.4), "say", 2.0, _m)
