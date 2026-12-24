class_name Snare
extends Node3D
## The kids' traps on a real floor. A trap goes for Santa, for the kid who is walking to it, and for anybody awake.
## Hit by a snowball it goes off early and needs a moment. Switched off by hand it stays off until a kid sets it up again.

var night: Night
var kind := ""
var word := "BONK!"
var at := Vector2.ZERO
var off := false
var rest := 0.0  # seconds until it can go off again
var heat := 0.0  # 0 to 1, about to go off
var patience := 3.6  # how long a kid dreams on the spot before wandering off
var state := "idle"
var t := 0.0
var label := "Switch off"
var _tape: ShaderMaterial
var _gone := 0.0

static func all(n: Night) -> Array[Snare]:
	var out: Array[Snare] = []
	for s: Snare in [Rails.new(), Marbles.new(), Glove.new(), Toaster.new()]:
		s.night = n
		s.setup()
		out.append(s)
	return out

func setup() -> void:
	pass

func to(s: String) -> void:
	state = s
	t = 0.0

## As it was at the start of the night.
func reset() -> void:
	off = false
	rest = 0.0
	heat = 0.0
	_gone = 0.0
	to("idle")

func step(dt: float) -> void:
	t += dt
	rest = maxf(0.0, rest - dt)
	run(dt)

func run(_dt: float) -> void:
	pass
func looks(_dt: float) -> void:
	pass

## Where a kid would stand to be got by it, and which way they would be looking.
func bait(_from: Vector2) -> Vector2:
	return at
func toward(from: Vector2) -> Vector2:
	return (at - from).normalized()

## Could he reach the switch from here?
func near(p: Vector2) -> bool:
	return p.distance_to(at) < 1.55
func inside(_p: Vector2) -> bool:
	return false

## What a snowball aims for, and where to write things about it.
func target() -> Vector3:
	return Vector3(at.x, 0.6, at.y)
func over() -> Vector3:
	return target() + Vector3(0, 1.0, 0)

func ready_() -> bool:
	return not off and rest <= 0.0

func early() -> void:
	pass
func shut() -> void:
	off = true
	heat = 0.0
	to("off")
	Sfx.play("clunk", 0)
func arm() -> void:
	off = false
	rest = 0.0
	heat = 0.0
	to("idle")
	Sfx.play("giggle", -6)

## Everybody it would get right now.
func victims() -> Array:
	var out := []
	var s := night.santa
	if s.doing in ["walk", "dive", "belly"] and s.up < 0.95 and inside(s.p):
		out.append(s)
	for k in night.kids:
		if k.about() and k.high < 0.5 and inside(k.p) and (k.goal == self or not k.dozing()):
			out.append(k)
	return out

## Tape on the floor showing exactly where it hits.
func tape(r: Rect2) -> void:
	_tape = ShaderMaterial.new()
	_tape.shader = preload("res://scripts/world/zone.gdshader")
	_tape.set_shader_parameter("size", r.size)
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = r.size
	q.mesh = pm
	q.material_override = _tape
	q.top_level = true
	q.position = Vector3(r.get_center().x, 0.012, r.get_center().y)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)

func _tape_looks(dt: float) -> void:
	_gone = move_toward(_gone, 1.0 if off else (0.55 if rest > 0.6 else 0.0), dt * 2.5)
	_tape.set_shader_parameter("hot", heat)
	_tape.set_shader_parameter("gone", _gone)

# ----------------------------------------------------------------
## A boxing glove in a box, punching along the front of the room.
class Glove extends Snare:
	const REACH := 3.3
	const WIND := 1.0
	const BIG := 1.12
	var ext := 0.0
	var lane: Rect2
	var _hit := false
	var _box: Node3D
	var _glove: Node3D
	func setup() -> void:
		kind = "glove"
		word = "POW!"
		label = "Shut the box"
		at = Vector2(11.35, 3.9)
		lane = Rect2(at.x - 0.5 - REACH, at.y - 0.48, REACH, 0.96)
		night.room.solid(at, Vector2(0.55, 0.55), 1.12)
		position = Vector3(at.x, 0, at.y)
		_box = Mats.model("jackbox")
		_box.rotation.y = PI
		add_child(_box)
		_glove = Mats.model("glove")
		_glove.position = Vector3(-0.42, 0.62, 0)
		_glove.rotation.y = PI
		_glove.scale = Vector3(1, 1.25, 1.25)
		(_glove.find_child("Glove", true, false) as Node3D).scale = Vector3(1.4, 1.15, 1.15)
		add_child(_glove)
		tape(lane)
	func bait(_from: Vector2) -> Vector2:
		return Vector2(at.x - 2.25, at.y)
	func toward(_from: Vector2) -> Vector2:
		return Vector2.RIGHT
	func inside(p: Vector2) -> bool:
		return lane.grow(0.12).has_point(p)
	func target() -> Vector3:
		return Vector3(at.x - 0.3, 0.7, at.y)
	func run(_dt: float) -> void:
		match state:
			"idle":
				ext = 0.0
				heat = 0.0
				if rest <= 0.0 and not victims().is_empty():
					to("wind")
					Sfx.play("creak", -2)
			"wind":
				heat = minf(1.0, t / (WIND * night.ease))
				ext = 0.1 + 0.05 * sin(t * 60.0)
				if heat >= 1.0:
					go()
			"punch":
				ext = minf(1.0, t / 0.11) * REACH
				if not _hit:
					var got := victims().filter(func(v): return v.p.x > at.x - 0.5 - ext - 0.35)
					got.sort_custom(func(a, b): return a.p.x > b.p.x)  # whoever is nearest takes it for the rest
					if not got.is_empty():
						_hit = true
						night.struck(self, got[0], Vector2.LEFT)
				if t > 0.32:
					to("back")
			"back":
				heat = 0.0
				ext = REACH * maxf(0.0, 1.0 - t / 0.7)
				if t > 0.7:
					to("idle")
			"off":
				ext = 0.0
	func go() -> void:
		_hit = false
		rest = 4.2
		to("punch")
		Sfx.play("boing", -1)
	func early() -> void:
		if ready_() and state != "punch":
			go()
	func looks(dt: float) -> void:
		_tape_looks(dt)
		var wob := sin(t * 55.0) * (0.03 + 0.06 * heat) if state == "wind" else 0.0
		var sad := 0.1 if off else 0.0
		_box.rotation.x = wob
		_box.scale = _box.scale.lerp(Vector3(1.0 + sad, 1.0 + 0.12 * heat - sad * 1.6, 1.0 - 0.12 * heat) * BIG, 0.3)
		_glove.visible = ext > 0.02
		(_glove.find_child("Glove", true, false) as Node3D).position = Vector3(ext, 0, 0)
		(_glove.find_child("Spring", true, false) as Node3D).scale = Vector3(maxf(0.02, ext), 1, 1)

# ----------------------------------------------------------------
## A toaster on the toy shelf. It fires across the room at about the height of a face.
class Toaster extends Snare:
	const WIND := 1.15
	const SPEED := 9.5
	const LAST := 5.0  # how far along the room the toast gets
	var lane: Rect2
	var toasts: Array[Dictionary] = []
	var _m: Node3D
	var _y := 1.0
	var _shots := 0
	func setup() -> void:
		kind = "toast"
		word = "DING!"
		label = "Pull the plug"
		at = Vector2(0.4, -0.55)
		lane = Rect2(0.95, at.y - 0.45, LAST - 0.95, 0.9)
		night.room.solid(at, Vector2(0.32, 0.72), 1.6)
		House.put(self, "toyshelf", Vector3(at.x - 0.12, 0, at.y), 90, 0.82)
		_y = 1.17 * 0.82
		_m = House.put(self, "toaster", Vector3(at.x - 0.1, _y, at.y - 0.18), 90, 0.78)
		tape(lane)
	func reset() -> void:
		super()
		for q in toasts:
			if q.node:
				(q.node as Node3D).queue_free()
		toasts.clear()
	func bait(_from: Vector2) -> Vector2:
		return Vector2(2.75, at.y)
	func toward(_from: Vector2) -> Vector2:
		return Vector2.LEFT
	func near(p: Vector2) -> bool:
		return p.distance_to(at) < 1.4
	func inside(p: Vector2) -> bool:
		return lane.grow(0.1).has_point(p)
	func target() -> Vector3:
		return Vector3(at.x, _y + 0.3, at.y)
	func run(dt: float) -> void:
		match state:
			"idle":
				heat = 0.0
				if rest <= 0.0 and not victims().is_empty():
					to("wind")
					Sfx.play("tick", 0, 0.0, 1.4)
			"wind":
				heat = minf(1.0, t / (WIND * night.ease))
				if fmod(t, 0.2) < dt:
					Sfx.play("tick", -6, 0.0, 1.4 + heat * 0.5)
				if heat >= 1.0:
					go()
			"fire":
				heat = 0.0
				if _shots < 2 and t > _shots * 0.16:
					_shots += 1
					_loose()
				if t > 0.6:
					to("idle")
			"off":
				heat = 0.0
		for q in toasts.duplicate():
			q.x += SPEED * dt
			q.t += dt
			if q.x < LAST + 0.2:
				for v in victims():
					if absf(v.p.x - q.x) < 0.42 and not q.gone:
						q.gone = true
						night.struck(self, v, Vector2.RIGHT)
			if q.gone or q.x > LAST + 0.2:
				if not q.gone:
					night.fx.puff(Vector3(q.x, 1.0, q.z), Color("c98d4e"), 8, 2.0, 0.22, 0.5, 5.0)
				if q.node:
					(q.node as Node3D).queue_free()
				toasts.erase(q)
	func go() -> void:
		_shots = 0
		rest = 4.2
		to("fire")
	func early() -> void:
		if ready_() and state != "fire":
			go()
	func _loose() -> void:
		Sfx.play("toast", -1, 0.08)
		var n: Node3D = null
		if DisplayServer.get_name() != "headless":
			n = Mats.model("toast")
			n.scale = Vector3.ONE * 0.95
			n.top_level = true
			add_child(n)
			night.fx.puff(Vector3(0.7, _y + 0.6, at.y), Color(1, 0.95, 0.9, 0.7), 8, 1.6, 0.4, 0.7, -0.6)
		toasts.append({x = 0.75, z = at.y + randf_range(-0.08, 0.08), t = 0.0, node = n, gone = false, spin = randf_range(-9.0, 9.0)})
	func looks(dt: float) -> void:
		_tape_looks(dt)
		var jolt := 0.0
		if state == "fire":
			jolt = 0.22 * exp(-t * 7.0) * cos(t * 30.0)
		_m.position.y = _y + maxf(0.0, jolt) * 0.6
		_m.rotation = Vector3(sin(t * 57.0) * 0.05 * heat, PI * 0.5, sin(t * 49.0) * 0.05 * heat + (0.16 if off else 0.0))
		_m.scale = Vector3(1.0 - jolt * 0.3, 1.0 + jolt + heat * 0.1, 1.0 - jolt * 0.3) * 0.78
		if state == "wind" and randf() < dt * 9.0:
			night.fx.puff(Vector3(at.x, _y + 0.55, at.y), Color(1, 1, 1, 0.5), 2, 0.9, 0.3, 0.8, -1.0)
		for q in toasts:
			if q.node:
				(q.node as Node3D).position = Vector3(q.x, 1.0 + 0.32 * sin(minf(1.0, q.t / 0.45) * PI) - 0.1, q.z)
				(q.node as Node3D).rotation = Vector3(q.t * q.spin, PI * 0.5, q.t * 11.0)

# ----------------------------------------------------------------
## Forty marbles behind the sofa. They scatter, and then, slowly, come rolling back.
class Marbles extends Snare:
	const WIDE := Vector2(1.0, 0.7)
	const COUNT := 38
	const WIND := 1.25
	var balls: Array[Dictionary] = []
	var _wobble := 0.0
	func setup() -> void:
		kind = "marbles"
		word = "WHOOPS!"
		label = "Sweep them up"
		at = Vector2(5.75, 4.2)
		var jar := Mats.model("marbles")
		var colors := []
		for mi: MeshInstance3D in jar.find_children("*", "MeshInstance3D", true, false):  # keep the jar, and bring our own marbles
			var only := ArrayMesh.new()
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
				if m.resource_name.begins_with("marble"):
					colors.append(m.albedo_color)
				elif m.resource_name in ["jar_glass", "hazard__tape"]:
					only.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(i))
					only.surface_set_material(only.get_surface_count() - 1, mi.get_active_material(i))
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, null)
			mi.mesh = only
		jar.rotation.y = PI * 0.5
		add_child(jar)
		var box := AABB()
		for mi: MeshInstance3D in jar.find_children("*", "MeshInstance3D", true, false):
			var b := (jar.transform * mi.transform) * mi.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		var mid := box.get_center()  # behind them, so it never hides whoever is about to slip
		jar.position = Vector3(at.x - 0.35 - mid.x, 0, at.y - 0.52 - mid.z)
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for i in COUNT:
			var a := i * 2.39996
			var r := sqrt((i + 0.5) / COUNT)
			var home := Vector2(cos(a), sin(a)) * r * WIDE + Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
			var b := {home = at + home + Vector2(0.12, 0), p = at + home + Vector2(0.12, 0), v = Vector2.ZERO, out = Vector2.ZERO, node = null, r = rng.randf_range(0.055, 0.082)}
			b.swept = at + Vector2(-0.62 + rng.randf_range(-0.12, 0.2), rng.randf_range(-0.14, 0.14))
			if DisplayServer.get_name() != "headless":
				var n := MeshInstance3D.new()
				n.mesh = Fx._bit_mesh()
				n.material_override = Mats.plain(colors[i % colors.size()], 0.08)
				n.scale = Vector3.ONE * float(b.r)
				add_child(n)
				b.node = n
			balls.append(b)
	## The edge of them, whichever side is nearer.
	func bait(from: Vector2) -> Vector2:
		return Vector2(at.x + (1.35 if from.x > at.x else -1.3), at.y)
	func toward(from: Vector2) -> Vector2:
		return Vector2.RIGHT if from.x < at.x else Vector2.LEFT
	func near(p: Vector2) -> bool:
		return p.distance_to(at) < 1.75
	func inside(p: Vector2) -> bool:
		var d := (p - at - Vector2(0.1, 0)) / (WIDE + Vector2(0.16, 0.2))
		return d.length() < 1.0
	func target() -> Vector3:
		return Vector3(at.x, 0.1, at.y)
	func run(_dt: float) -> void:
		heat = 0.0
		if not ready_():
			return
		for k in night.kids:
			if k.goal == self and k.doing == "stand":  # one foot in the air, for as long as it takes
				heat = maxf(heat, minf(1.0, k.clock / (WIND * night.ease)))
				if heat >= 1.0:
					_got(k)
					return
			elif k.doing == "chase" and inside(k.p):
				_got(k)
				return
		var s := night.santa
		if s.doing in ["walk", "dive", "belly"] and inside(s.p):
			if s.doing == "walk":
				if s.v.length() > 1.0:
					_got(s)
			elif s.up < 0.35:  # a belly flop clears the floor
				early()
				night.fx.word("STRIKE!", Vector3(at.x, 1.2, at.y), Color("8fe3ff"), 0.8)
	func _got(v: Node3D) -> void:
		var d: Vector2 = v.v if v is Saver else v.way
		Sfx.play("slip")
		_scatter(0.75)
		rest = 5.0
		night.struck(self, v, d.normalized())
	func early() -> void:
		if ready_():
			_scatter(1.0)
			rest = 5.5
	func shut() -> void:
		super()
		Sfx.play("marbles", -4)
	func arm() -> void:
		super()
		Sfx.play("marbles", -2)
	func reset() -> void:
		super()
		for b in balls:
			b.p = b.home
			b.v = Vector2.ZERO
	func _scatter(hard: float) -> void:
		Sfx.play("marbles", 0)
		for b in balls:
			var d: Vector2 = ((b.p as Vector2) - at).normalized().rotated(randf_range(-0.5, 0.5))
			b.v = d * randf_range(3.0, 8.0) * hard
	func looks(dt: float) -> void:
		for b in balls:
			var want: Vector2 = b.swept if off else b.home
			var v: Vector2 = b.v
			if rest > 2.0 and not off:  # still running away
				v = v.move_toward(Vector2.ZERO, 4.5 * dt)
			else:
				var gap := want - (b.p as Vector2)
				v = v.lerp(gap * (7.0 if off else 2.6), 1.0 - exp(-6.0 * dt))
			var p: Vector2 = (b.p as Vector2) + v * dt
			if p.x < 0.2 or p.x > Parlour.W - 0.2:
				v.x *= -0.6
			if p.y < 3.5 and p.x > 4.2 and p.x < 7.2 or p.y > Parlour.FRONT - 0.12:
				v.y *= -0.6
			b.v = v
			b.p = (b.p as Vector2) + v * dt
			if b.node:
				(b.node as Node3D).position = Vector3(b.p.x, b.r + (0.1 * absf(sin(t * 9.0 + b.r * 90.0)) if off and v.length() > 0.6 else 0.0), b.p.y)

# ----------------------------------------------------------------
## The little train, going round and round the tree.
class Rails extends Snare:
	const BIG := 0.62
	const TOP := 2.35
	const NOSE := 0.24  # how far round the loop the front is from the middle, in radians
	var a := 2.6
	var speed := TOP
	var riders: Array = []
	var _m: Node3D
	var _chug := 0.0
	var _toot := 0.0
	func setup() -> void:
		kind = "train"
		word = "CHOO CHOO!"
		label = "Stop the train"
		at = Parlour.TREE
		patience = 5.2
		for i in 16:
			var q := i * TAU / 16.0
			var tr := House.put(self, "track", Vector3(at.x + cos(q) * Parlour.LOOP, 0.004, at.y + sin(q) * Parlour.LOOP), 90.0 - rad_to_deg(q))
			tr.scale = Vector3(0.66, 0.62, 0.62)
		_m = Mats.model("train")
		_m.scale = Vector3.ONE * BIG
		add_child(_m)
		_pose()
	func reset() -> void:
		super()
		riders.clear()
		speed = TOP
		a = 2.6
	func on_loop(q: float) -> Vector2:
		return at + Vector2(cos(q), sin(q)) * Parlour.LOOP
	func front() -> Vector2:
		return on_loop(a + NOSE)
	func heading() -> Vector2:
		return Vector2(-sin(a + NOSE), cos(a + NOSE))
	## The nearest bit of track with room to stand on.
	func bait(from: Vector2) -> Vector2:
		var d := from - at
		var q := atan2(d.y, d.x)
		if q < -PI * 0.5:
			q += TAU
		return on_loop(clampf(q, 0.75, 3.0))
	func toward(from: Vector2) -> Vector2:
		return (front() - from).normalized()
	func near(p: Vector2) -> bool:
		return absf(p.distance_to(at) - Parlour.LOOP) < 1.0
	func target() -> Vector3:
		var p := on_loop(a)
		return Vector3(p.x, 0.4, p.y)
	func over() -> Vector3:
		return Vector3(at.x - 1.1, 1.5, at.y + 1.4)
	## How far the train still has to go to reach somebody on the track.
	func gap(p: Vector2) -> float:
		var d := p - at
		return fposmod(atan2(d.y, d.x) - (a + NOSE), TAU) * Parlour.LOOP
	func inside(p: Vector2) -> bool:
		var g := gap(p)
		return absf(p.distance_to(at) - Parlour.LOOP) < 0.46 and (g < 0.3 or g > TAU * Parlour.LOOP - 0.75)
	func run(dt: float) -> void:
		var go := 0.0 if off or rest > 0.0 else TOP
		speed = move_toward(speed, go, dt * (2.6 if go > 0.0 else 7.0))
		a = wrapf(a + speed / Parlour.LOOP * dt, -PI, PI)
		_toot -= dt
		_chug -= dt
		if speed > 1.0 and _chug <= 0.0:
			_chug = 0.46
			Sfx.play("chug", -25)
			if night.fx:
				night.fx.puff(Vector3(front().x, 0.62, front().y), Color(1, 1, 1, 0.6), 3, 0.6, 0.2, 0.8, -0.8)
		heat = 0.0
		for k in night.kids:
			if k.goal == self and k.doing == "stand" and speed > 0.5:
				heat = maxf(heat, 1.0 - gap(k.p) / 4.0)
				if gap(k.p) < 3.0 and _toot <= 0.0:
					_toot = 3.0
					Sfx.play("train_whistle", -10)
		if speed > 1.2:
			for v in victims():
				night.struck(self, v, heading())
		for r: Dictionary in riders.duplicate():
			r.t += dt
			var s: Saver = r.who
			s.p = front() + heading() * 0.1
			s.turn = atan2(-heading().x, -heading().y)
			if r.t > 1.55 or speed < 0.6:
				riders.erase(r)
				s.up = 0.3
				s.fling((front() - at).normalized() * 4.6 + heading() * 2.0, 4.2)
				Sfx.play("whoa", -4)
	func ride(s: Saver) -> void:
		s.v = Vector2.ZERO
		s.up = 0.24
		s.mode = "hurt"
		s.to("ride")
		riders.append({who = s, t = 0.0})
		Sfx.play("train_whistle", -3)
	func early() -> void:
		if ready_():
			rest = 4.6
			Sfx.play("fizz", -3)
			Sfx.play("train_whistle", -9, 0.0, 0.7)
			night.fx.word("SCREECH!", target() + Vector3(0, 1.0, 0), Color("8fe3ff"), 0.75)
	func arm() -> void:
		super()
		speed = 0.0
	func _pose() -> void:
		var p := on_loop(a)
		_m.position = Vector3(p.x, 0.05 + absf(sin(t * 14.0)) * 0.012 * speed / TOP, p.y)
		_m.rotation.y = atan2(-cos(a), -sin(a))
	func looks(_dt: float) -> void:
		_pose()
		_m.rotation.z = lerpf(_m.rotation.z, 0.07 if rest > 0.5 and not off else 0.0, 0.12)
