class_name Snag
extends Node3D
## Something the children built for Santa. All of them have a cookie in the middle, which was a mistake.

const LOOP := Vector3(4.3, 3.7, 1.35)  # the railway: wide, deep, corner
const SPEED := 2.5
const CARS := 3
var kind := ""
var game: Evening
var house: Dollhouse
var at := Vector2.ZERO  # the cookie, which is where sleepwalkers go
var base := Vector2.ZERO  # where the thing itself stands
var face := 0.0
var armed := true
var reach := 0.3  # how near a sleepwalker wants to get
var bite := 0.5  # how near is too near
var t := 99.0  # since it last went off
var stuck := false  # it is on somebody's bottom
var way := 0.0  # how far along the track the engine is
var p := {}
var _bait: Node3D
var _marbles: Array[Dictionary] = []
var _cars: Array[Node3D] = []
var _puff := 0.0
var _toot := 6.0
var _show := 1.0

func setup(g: Evening, what: String, where: Vector2, turn: float) -> void:
	game = g
	house = g.house
	kind = what
	base = where
	face = turn
	var ahead := Vector2(sin(face), cos(face))
	match kind:
		"mousetrap":
			at = base + ahead * 0.14
			bite = 0.52
			_add("mousetrap", base, face)
		"glove":
			at = base + ahead * 1.35
			bite = 0.55
			_add("jack", base, face)
			_bait = _put("bait", at, face)
			house.blocks.append({"c": base, "r": 0.5, "tall": 0.9, "soft": false, "node": p.root})
		"marbles":
			at = base
			reach = 0.35
			bite = 0.72
			var side := -1.0 if house.flip else 1.0
			_add("tin", base + Vector2(side * 0.95, -0.35), 2.2 * side)
			var colours := ["c22a25", "7fb8ea", "f0bf4e", "7fd0a8", "b9a6ea", "f09bb0", "e08a3c", "f4ead2"]
			var r := RandomNumberGenerator.new()
			r.seed = 11
			for i in 22:
				var n := Toy.model("marble", {"paint__marble": Color(colours[i % 8])})
				add_child(n)
				var a := i * 2.39996
				var q := base + Vector2(sin(a), cos(a)) * (0.86 * sqrt((i + 1.2) / 22.0)) + Vector2(r.randf_range(-0.05, 0.05), r.randf_range(-0.05, 0.05))
				_marbles.append({"node": n, "home": q, "at": q, "v": Vector2.ZERO})
			_bait = _put("bait", at, 0.0)
			_bait.scale = Vector3.ONE * 0.8
		"train":
			var n := Toy.model("track")
			add_child(n)
			base = house.tree_at
			n.position = Vector3(base.x, 0, base.y)
			at = _nearest(where)
			reach = 0.12
			for i in CARS:
				var q := Toy.model("engine" if i == 0 else "wagon")
				add_child(q)
				_cars.append(q)
			p = Toy.parts(_cars[0])
			_bait = _put("bait", at, 0.0)
			_bait.scale = Vector3.ONE * 0.85
			_bait.position.y = 0.05

func _add(id: String, where: Vector2, turn: float) -> void:
	var n := _put(id, where, turn)
	p = Toy.parts(n)
	p["root"] = n

func _put(id: String, where: Vector2, turn: float) -> Node3D:
	var n := Toy.model(id)
	n.position = Vector3(where.x, 0, where.y)
	n.rotation.y = turn
	add_child(n)
	return n

func ahead() -> Vector2:
	return Vector2(sin(face), cos(face))

# ---------------------------------------------------------------- the railway
static func length() -> float:
	return 2.0 * (LOOP.x + LOOP.y - 4.0 * LOOP.z) + TAU * LOOP.z

## A place on the track and which way it goes there: (x, z, facing).
static func lap(s: float) -> Vector3:
	var a := LOOP.x - 2.0 * LOOP.z
	var b := LOOP.y - 2.0 * LOOP.z
	var r := LOOP.z
	var c := PI / 2.0 * r
	s = fposmod(s, length())
	var x := -a / 2.0
	var y := -LOOP.y / 2.0
	var h := 0.0
	for i in 8:
		var bend := i % 2 == 1
		var l := c if bend else (a if i % 4 == 0 else b)
		var cx := x - sin(h) * r
		var cy := y + cos(h) * r
		if s <= l:
			if not bend:
				return Vector3(x + cos(h) * s, -(y + sin(h) * s), atan2(cos(h), -sin(h)))
			var q := h + s / r
			return Vector3(cx + sin(q) * r, -(cy - cos(q) * r), atan2(cos(q), -sin(q)))
		s -= l
		if bend:
			h += PI / 2.0
			x = cx + sin(h) * r
			y = cy - cos(h) * r
		else:
			x += cos(h) * l
			y += sin(h) * l
	return Vector3(x, -y, 0)

func _nearest(q: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var near := INF
	for i in 160:
		var l := lap(i / 160.0 * length())
		var w := base + Vector2(l.x, l.y)
		if w.distance_to(q) < near:
			near = w.distance_to(q)
			best = w
	return best

func car(i: int) -> Vector3:
	var l := lap(way - (0.0 if i == 0 else 1.10 + (i - 1) * 0.98))
	return Vector3(base.x + l.x, base.y + l.y, l.z)

func seat() -> Vector2:
	var c := car(0)
	return Vector2(c.x, c.y) + Vector2(sin(c.z), cos(c.z)) * 0.42

func heading() -> float:
	return car(0).z

## Straight off the track, away from the tree.
func outward() -> Vector2:
	return (seat() - base).normalized()

## How long until the engine gets to a place on the track.
func due(q: Vector2) -> float:
	for i in 40:
		var l := lap(way + i * 0.35)
		if (base + Vector2(l.x, l.y)).distance_to(q) < 0.5:
			return i * 0.35 / SPEED
	return 9.0

func on_track(q: Vector2, wide := 0.42) -> bool:
	return kind == "train" and _nearest(q).distance_to(q) < wide

# ---------------------------------------------------------------- going off
func arm() -> void:
	armed = true
	t = 99.0
	game.hear("click", -6)
	game.words.dust(Vector3(at.x, 0.1, at.y), 3, 0.1)

func can_bite(d: Doll) -> bool:
	if d is Nick:
		return d.state in ["free", "hug", "rise"] or (d.state == "dive" and d.t > 0.36)
	return not d.state in ["air", "sat", "ride", "bed", "cling", "cuddle", "wake", "cheer", "doze"]

func step(dt: float) -> void:
	t += dt
	if kind == "train":
		_run(dt)
		return
	if stuck and not game.nick.rump.visible:
		stuck = false
	for m in _marbles:
		if m.v.length() > 0.02:
			m.at = house.push(m.at + m.v * dt, 0.08)
			if house.bump != Vector2.ZERO:
				m.v = m.v.bounce(house.bump) * 0.6
			m.v *= exp(-dt * 1.1)
		elif armed:
			m.at = m.at.lerp(m.home, 1.0 - exp(-dt * 5.0))
	if not armed:
		return
	var all: Array[Doll] = [game.nick]
	all.append_array(game.kids)
	for d in all:
		if d.at.distance_to(at) < bite and can_bite(d):
			go_off(d)
			return

func go_off(d: Doll) -> void:
	armed = false
	t = 0.0
	for m in _marbles:
		m.v = (m.at - at).normalized().rotated(randf_range(-0.7, 0.7)) * randf_range(1.2, 4.6)
	game.sprung(self, d)

func _run(dt: float) -> void:
	way += SPEED * dt
	_toot -= dt
	if not armed and t > 7.0:
		armed = true
	var c := car(0)
	var nose := Vector2(c.x, c.y) + Vector2(sin(c.z), cos(c.z)) * 0.5
	var all: Array[Doll] = [game.nick]
	all.append_array(game.kids)
	for g in game.gifts:  # it does not stop for presents either
		if g.where == "floor" and g.up < 0.4 and (g.at as Vector2).distance_to(nose) < 0.55:
			var o := outward().rotated(randf_range(-0.4, 0.4))
			g.v = Vector3(o.x * 3.4, 3.4, o.y * 3.4)
			g.still = false
			game.hear("tok2", 0, 0.1)
	for d in all:
		if not can_bite(d) or d.up > 0.5:
			continue
		if d.at.distance_to(nose) < 0.33 + d.r * 0.55:
			armed = false
			t = 0.0
			game.sprung(self, d)
			return
		for i in range(1, CARS):  # the wagons only shove
			var w := car(i)
			var q := Vector2(w.x, w.y)
			var gap := 0.34 + d.r * 0.7 - d.at.distance_to(q)
			if gap > 0.0:
				d.at = house.push(d.at + (d.at - q).normalized() * gap, d.r)

# ---------------------------------------------------------------- what it looks like
func looks(dt: float) -> void:
	var k := 1.0 - exp(-dt * 12.0)
	var snapped_ := clampf(t / 0.05, 0.0, 1.0) if not armed else 0.0
	match kind:
		"mousetrap":
			var root: Node3D = p.root
			var bar: Node3D = p.Bar
			bar.rotation.x = PI * snapped_ if not armed else lerpf(bar.rotation.x, 0.0, k * 0.7)
			(p.Cookie as Node3D).visible = armed
			(p.Latch as Node3D).rotation.x = -1.9 * snapped_
			var hop := 0.0
			if not armed and t < 0.5:
				hop = absf(sin(t * 13.0)) * 0.35 * (1.0 - t / 0.5)
			root.position.y = hop
			root.rotation.z = sin(t * 26.0) * 0.12 * maxf(0.0, 1.0 - t / 0.5) if not armed else 0.0
			_show = move_toward(_show, 0.0 if stuck else 1.0, dt * (30.0 if stuck else 4.0))
			root.scale = Vector3.ONE * maxf(0.001, _show)
			root.visible = _show > 0.01
		"glove":
			var out := 0.0
			if not armed:
				out = 1.0 if t < 0.07 else 0.62 + 0.38 * exp(-(t - 0.07) * 3.0) * cos((t - 0.07) * 24.0)
				out = lerpf(0.05, out, clampf(t / 0.05, 0.0, 1.0))
				if t > 1.5:
					out = lerpf(out, 0.22, smoothstep(1.5, 2.3, t))
			var glove: Node3D = p.Glove
			var spring: Node3D = p.Spring
			var far := lerpf(-0.30, 1.42, out) if not armed else lerpf(glove.position.z, -0.30, k)
			glove.position.z = far
			glove.position.y = 0.44 - (0.12 * smoothstep(1.4, 2.2, t) if not armed else 0.0)
			spring.position.z = -0.30
			spring.scale.z = maxf(0.05, far + 0.32)
			var lid: Node3D = p.Lid
			lid.rotation.x = lerpf(lid.rotation.x, (PI / 2.0 - 0.05) if not armed else 0.0, clampf(dt * (40.0 if not armed else 9.0), 0.0, 1.0))
			(p.root as Node3D).position = Vector3(base.x, 0, base.y)
			if not armed and t < 0.4:
				(p.root as Node3D).position -= Vector3(sin(face), 0, cos(face)) * 0.16 * sin(t / 0.4 * PI)
			_bait.visible = true
			(_bait.find_child("Cookie", true, false) as Node3D).visible = armed
		"marbles":
			(_bait.find_child("Cookie", true, false) as Node3D).visible = armed
			for m in _marbles:
				var n: Node3D = m.node
				n.position = Vector3(m.at.x, 0, m.at.y)
		"train":
			(_bait.find_child("Cookie", true, false) as Node3D).visible = armed
			for i in CARS:
				var c := car(i)
				_cars[i].position = Vector3(c.x, 0.05 + 0.008 * sin(way * 14.0 + i), c.y)
				_cars[i].rotation = Vector3(0, c.z, 0.018 * sin(way * 9.0 + i * 2.0))
			for i in 3:
				(p["Wheels%d" % (i + 1)] as Node3D).rotation.x = way / 0.15
			_puff -= dt
			if _puff < 0.0:
				_puff = 0.22
				var c := car(0)
				game.words.smoke(Vector3(c.x, 1.0, c.y) + Vector3(sin(c.z), 0, cos(c.z)) * 0.42)
				game.hear("chug", -21, 0.1)
