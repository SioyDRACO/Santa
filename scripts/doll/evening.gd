class_name Evening
extends Node3D
## One night's work: who does what to whom in the house, and what the one button does.

const ORDER := [["gift1", "gift5", "gift2"], ["gift3", "gift1", "gift6", "gift4"], ["gift4", "gift5", "gift2", "gift1"], ["gift1", "gift6", "gift3", "gift2"], ["gift5", "gift1", "gift2", "gift4", "gift6"]]
static var auto := false  # tests play without waiting for the scenes
static var first := 0  # which house to begin with
static var puppet := false  # a test is steering, not the keyboard
static var diary := "user://playtests.txt"
static var minds_focus := true  # waits when another window comes to the front
var ctl := {"move": Vector2.ZERO, "dive": false, "use": false}
var mode := "scene"  # scene, title, play, over, end
var clock := 0.0
var number := 0
var home := {}
var house: Dollhouse
var nick: Nick
var kids: Array[Kiddo] = []
var snags: Array[Snag] = []
var trails: Array[Trail] = []
var gifts: Array[Dictionary] = []
var held := -1  # which present is on his head
var cam: Camera3D
var words: Words
var street: Village
var hints: Hints
var board: Board
var shots: Shots
var lull := 1.0  # both of these get kinder every time he is caught
var lively := 1.0
var chase := false
var grace := 0.0
var hug_t := 0.0
var played := 0.0
var walked := 0.0
var goal := {}  # what the arrow is pointing at
var offer := {}  # what the button would do
var result := ""  # for the tests
var stats := {}
var tries := 0
var screams := 0
var _arrow: Node3D
var _ghost: ShaderMaterial
var _freeze := 0.0
var _slow := 0.0
var _slow_k := 1.0
var _trauma := 0.0
var _doomed: Snag
var _waltz := {}
var _waltz_rest := 0.0
var _tick := 0.0
var _use_late := 0.0
var _dive_late := 0.0
var _power := -1.0
var _mouse_walk := false
var _mouse_rest := 9.0
var _lid: ColorRect
var _blink := 0.0
var _sharp := 1.0
var _late := 0.0
var _patience := 0.022  # a picture that takes longer than this counts as late
var _shown := 0
var _spent := 0.0

func _ready() -> void:
	randomize()
	words = Words.new()
	cam = Camera3D.new()
	add_child(cam)
	cam.make_current()
	words.cam = cam
	add_child(words)
	street = Village.new()
	add_child(street)
	street.setup(self)
	shots = Shots.new()
	add_child(shots)
	shots.setup(self)
	var layer := CanvasLayer.new()
	add_child(layer)
	hints = Hints.new()
	hints.game = self
	hints.cam = cam
	layer.add_child(hints)
	_lid = ColorRect.new()
	_lid.color = Color("14101a")
	_lid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lid.hide()
	layer.add_child(_lid)
	get_window().size_changed.connect(_resized)
	board = Board.new()
	board.setup(self, cam)
	_arrow = Toy.model("arrow")
	add_child(_arrow)
	_arrow.scale = Vector3.ONE * 0.001
	for m in Toy.own(_arrow):
		m.set_shader_parameter("glowing", 0.9)
		m.set_shader_parameter("tint", Color("ffc04a"))
	for q: GeometryInstance3D in _arrow.find_children("*", "GeometryInstance3D", true, false):
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost = ShaderMaterial.new()
	_ghost.shader = Shader.new()
	_ghost.shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back, shadows_disabled;
instance uniform float want = 0.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float beat = 0.8 + 0.2 * sin(TIME * 4.0);
	ALBEDO = mix(vec3(0.95, 0.52, 0.16), vec3(1.5, 0.80, 0.16), want);
	ALPHA = mix(0.12 + 0.50 * rim, (0.40 + 0.60 * rim) * beat, want);
}"""
	if DisplayServer.get_name() != "headless" and not auto:
		Settings.load_all()
		var fixed := Engine.is_embedded_in_editor() or puppet
		if not FileAccess.file_exists(Settings.path) and not fixed:
			Settings.set_fullscreen(true)
		var hz := DisplayServer.screen_get_refresh_rate()
		if hz > 0.0:
			_patience = maxf(_patience, 1.25 / hz)
	build(first)
	if auto:
		street.opening(1.0)
		begin()
	else:
		shots.play("title")

# ---------------------------------------------------------------- building
func build(n: int) -> void:
	for q: Node in [house, nick]:
		if q:
			q.queue_free()
	for list: Array in [kids, snags, trails]:
		for q: Node in list:
			q.queue_free()
		list.clear()
	for g in gifts:
		(g.node as Node3D).queue_free()
		if g.ghost:
			(g.ghost as Node3D).queue_free()
	gifts.clear()
	words.clear()
	if n != number or house == null:
		lull = 1.0
		lively = 1.0
		tries = 0
	number = n
	home = Homes.get_home(n)
	held = -1
	chase = false
	grace = 0.0
	played = 0.0
	result = ""
	_doomed = null
	_waltz = {}
	_waltz_rest = 0.0
	_power = -1.0
	stats = {"hits": 0, "screams": 0, "too_late": 0, "woken": 0, "hugs": 0, "lost": 0, "bumps": 0, "saves": 0}
	house = Dollhouse.new()
	add_child(house)
	house.build(home)
	nick = Nick.new()
	add_child(nick)
	nick.setup(self)
	nick.at = house.hearth
	for q: Array in home.traps:
		var s := Snag.new()
		add_child(s)
		s.setup(self, q[0], house.place(q[1]), deg_to_rad(q[2]) * (-1.0 if house.flip else 1.0))
		snags.append(s)
	for i in home.kids.size():
		var k := Kiddo.new()
		add_child(k)
		k.setup(self, home.kids[i], house.place(home.nests[i]), 1.0 + i * 3.2)
		kids.append(k)
		var tr := Trail.new()
		add_child(tr)
		tr.setup(self, k)
		trails.append(tr)
	var ids: Array = (ORDER[n] as Array).duplicate() if n < ORDER.size() else ["gift1", "gift2", "gift3", "gift4", "gift5", "gift6"]
	if n >= ORDER.size():
		ids.shuffle()
	for i in int(home.gifts):
		var node := Toy.model(ids[i])
		add_child(node)
		node.hide()
		var ghost := Toy.model(ids[i])
		add_child(ghost)
		var q: Vector2 = house.spots[i]
		ghost.position = Vector3(q.x, 0.01, q.y)
		ghost.rotation.y = i * 1.1
		for m: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for j in m.mesh.get_surface_count():
				m.set_surface_override_material(j, _ghost)
		gifts.append({"id": ids[i], "node": node, "ghost": ghost, "where": "sack", "at": Vector2.ZERO, "up": 0.0, "v": Vector3.ZERO, "still": true, "turn": Vector3.ZERO, "pop": 0.0})
	if n > 0:  # something to give a child instead of a cookie
		var t := Toy.model("teddy")
		add_child(t)
		gifts.append({"id": "teddy", "node": t, "ghost": null, "where": "floor", "at": house.open_near(house.place(Vector2(3.7, 3.4))), "up": 0.0, "v": Vector3.ZERO, "still": true, "turn": Vector3(0, 0.4, 0), "pop": 0.0})
	house.chart()
	for s in snags:
		if s.kind == "train":
			house.avoid(func(p: Vector2) -> bool: return s.on_track(p, 0.55))
	house.empty_sack(home.gifts)
	if not auto:
		street.paint(home, n == 0)

## He is in, and the clock is running.
func begin() -> void:
	mode = "play"
	nick.go("free")
	nick.tilt = Vector3.ZERO
	nick.up = 0.0
	grace = 1.0
	tries += 1
	if home.get("dark", false):
		_power = 2.2
	Sfx.music("house")
	Sfx.bed(0.12, 0.5, 0.3)

## Straight to another house, from the pause sign.
func jump(n: int) -> void:
	build(n)
	shots.play("arrive")

# ---------------------------------------------------------------- the presents
func left() -> int:
	return gifts.filter(func(g): return g.where == "sack").size()

func done() -> bool:
	return gifts.all(func(g): return g.where == "tree" or g.id == "teddy")

func _top(g: Dictionary) -> Vector3:
	return Vector3(g.at.x, g.up + 0.95, g.at.y)

## What the button would do if it were pressed now.
func what() -> Dictionary:
	if nick.state != "free" or mode != "play":
		return {}
	if held >= 0:
		if gifts[held].id == "teddy":
			return {"do": "drop", "word": "Drop", "at": nick.global_position + Vector3(0, 2.6, 0), "quiet": true}
		var q := house.spots[held]
		if nick.at.distance_to(q) < 1.05:
			return {"do": "put", "word": "Put it here", "at": Vector3(q.x, 1.0, q.y)}
		return {}
	var best := -1
	for i in gifts.size():
		if gifts[i].where == "floor" and nick.at.distance_to(gifts[i].at) < 0.95 and (best < 0 or nick.at.distance_to(gifts[i].at) < nick.at.distance_to(gifts[best].at)):
			best = i
	if best >= 0:
		return {"do": "lift", "word": "Pick up", "at": _top(gifts[best]), "i": best}
	if left() > 0 and nick.at.distance_to(house.sack_at) < 1.2:
		return {"do": "take", "word": "Take a present", "at": Vector3(house.sack_at.x, 1.55, house.sack_at.y)}
	if done() and not nick.aching and nick.at.distance_to(house.hearth) < 0.95:
		return {"do": "up", "word": "Up the chimney", "at": Vector3(house.hearth.x, 1.75, house.hearth.y - 0.5)}
	return {}

func use() -> bool:
	var w := what()
	if w.is_empty():
		return false
	match w.do:
		"take", "lift":
			var i: int = w.get("i", -1)
			if i < 0:
				i = 0
				while gifts[i].where != "sack":
					i += 1
			held = i
			var g := gifts[i]
			g.where = "held"
			g.node.show()
			nick.carry(g.node, g.id)
			house.empty_sack(left())
			hear("tok3" if g.id != "gift5" else "squeak", -4)
			hear("ho" if w.do == "take" else "hup", -8, 0.1)
			words.dust(Vector3(nick.at.x, 0.1, nick.at.y), 4, 0.1)
		"drop":
			_spill(nick.ahead() * 1.2, 1.0)
		"put":
			var g := gifts[held]
			g.where = "tree"
			g.at = house.spots[held]
			g.up = 0.0
			g.turn = Vector3(0, held * 1.1, 0)
			g.pop = 1.0
			g.ghost.hide()
			nick.drop()
			nick.thump(0.3)
			held = -1
			var n := gifts.filter(func(q): return q.where == "tree").size()
			hear("put", 2)
			hear("note%d" % mini(6, n + (6 - int(home.gifts))), 0, 0.0)
			words.burst(Vector3(g.at.x, 0.5, g.at.y), "star", 14, 3.0, 0.04)
			words.ring(Vector3(g.at.x, 0.05, g.at.y), 8, 0.11, 2.0)
			if done():
				hear("all_done", 2)
				house.jolt_all(0.0)
				for i in 3:
					words.burst(Vector3(house.tree_at.x, 0.8 + i * 0.8, house.tree_at.y + 0.6), "star", 14, 3.6, 0.045)
		"up":
			_log("done")
			if auto:
				result = "done"
				mode = "end"
			else:
				shots.play("leave")
	return true

func _spill(v: Vector2, high: float) -> void:
	if held < 0:
		return
	var g := gifts[held]
	nick.drop()
	held = -1
	g.where = "floor"
	g.at = nick.at
	g.up = 1.3
	g.v = Vector3(v.x, high, v.y)
	g.still = false

func put_down_teddy(at: Vector2) -> void:
	for g in gifts:
		if g.id == "teddy":
			g.where = "floor"
			g.at = house.push(at, 0.25)
			g.up = 0.5
			g.v = Vector3(0, 1, 0)
			g.still = false

func _loose(dt: float) -> void:
	for g in gifts:
		if g.where != "floor" or g.still:
			continue
		g.v.y -= 15.0 * dt
		g.at += Vector2(g.v.x, g.v.z) * dt
		g.up += g.v.y * dt
		g.turn += Vector3(g.v.z, 0.6, -g.v.x) * dt * 1.6
		var q := house.push(g.at, 0.3)
		if house.bump != Vector2.ZERO:
			var f := Vector2(g.v.x, g.v.z).bounce(house.bump) * 0.5
			g.v = Vector3(f.x, g.v.y, f.y)
			g.at = q
		if g.up <= 0.0:
			g.up = 0.0
			if g.v.y < -1.6:
				g.v.y *= -0.36
				hear("tok%d" % (1 + randi() % 3), -7, 0.12)
			else:
				g.v.y = 0.0
			var roll := 1.4 if g.id == "gift3" else 5.0
			g.v.x *= exp(-dt * roll)
			g.v.z *= exp(-dt * roll)
			g.turn.x = lerpf(g.turn.x, 0.0, 1.0 - exp(-dt * 9.0)) if g.id != "gift3" else g.turn.x
			g.turn.z = lerpf(g.turn.z, 0.0, 1.0 - exp(-dt * 9.0)) if g.id != "gift3" else g.turn.z
			if Vector2(g.v.x, g.v.z).length() < 0.08 and g.v.y == 0.0:
				g.still = true

# ---------------------------------------------------------------- the rules
func step(dt: float) -> void:
	clock += dt
	if mode == "play":
		_rules(dt)

func _took(what_: String) -> bool:
	var on: bool = ctl[what_]
	ctl[what_] = false
	return on

func _rules(dt: float) -> void:
	played += dt
	grace -= dt
	_waltz_rest -= dt
	if _took("use"):
		_use_late = 0.16
	if _took("dive"):
		_dive_late = 0.16
	var dive := false
	if _dive_late > 0.0 and (nick.state == "free" or nick.state == "hug"):
		dive = true
		_dive_late = 0.0
	_dive_late -= dt
	var was := nick.at
	nick.step(dt, ctl.move, dive)
	walked += was.distance_to(nick.at)
	if _use_late > 0.0 and use():
		_use_late = 0.0
	_use_late -= dt
	if mode != "play":
		return
	for s in snags:
		s.step(dt)
	for k in kids:
		k.step(dt)
	house.step(dt)
	_loose(dt)
	_touch(dt)
	_hugging(dt)
	_dance(dt)
	_dark(dt)
	if chase and kids.all(func(k): return k.asleep()):
		chase = false
		Sfx.music("house")
		words.shout("word_phew", nick.global_position + Vector3(0, 2.6, 0), 0.8)
	if nick.aching:
		if nick.at.distance_to(house.window_at) < 0.95 and nick.state in ["free", "dive", "rise"]:
			_scream_out()
		elif nick.full >= 1.0 and nick.state in ["free", "dive", "rise", "hug"]:
			_scream_in()
	_point()

func _dark(dt: float) -> void:
	if _power > 0.0:
		_power -= dt
		if _power <= 0.0:
			hear("powerdown", 2)
			nick.light_up()
			for k in kids:
				k.shine()
	if _power <= 0.0 and home.get("dark", false):
		house.dark = move_toward(house.dark, 1.0, dt * (3.0 + 5.0 * absf(sin(clock * 37.0))))

## Bumping, saving, and being got hold of.
func _touch(dt: float) -> void:
	if _doomed:
		var to := _doomed.at - nick.at
		nick.vel = to.normalized() * maxf(5.0, nick.vel.length())
		if to.length() < 0.35 or nick.state != "dive" or nick.t > 0.5:
			var s := _doomed
			_doomed = null
			if s.armed:
				s.go_off(nick)
	for k in kids:
		var d := k.at - nick.at
		var near := nick.r + k.r + 0.04
		if nick.load_id == "gift6":  # the long one swings about
			near += 0.32 * absf(d.normalized().dot(nick.ahead().orthogonal()))
		if d.length() > near or nick.up > 0.7 or k.up > 0.6:
			continue
		if k.state == "lunge" and catchable():
			_hug(k)
			continue
		if not k.asleep():
			if k.state in ["chase", "missed", "wake"]:
				k.at = house.push(k.at + d.normalized() * (near - d.length()) * 0.6, k.r)
			continue
		if k.state in ["ride", "sat", "air", "waltz"] or (k.state == "spun" and k.t < 0.3):
			continue
		if not nick.state in ["free", "dive", "slip", "air", "rise"]:
			continue
		if k.elder:
			if _waltz.is_empty() and _waltz_rest <= 0.0 and nick.state in ["free", "dive"]:
				_ask_to_dance(k)
			continue
		if held >= 0 and gifts[held].id == "teddy" and k.state != "cuddle":
			var g := gifts[held]
			g.where = "hugged"
			nick.drop()
			held = -1
			k.give(g.node)
			hear("yum", -4, 0.05, 1.5)
			words.heart(k.global_position + Vector3(0, 1.5, 0.2))
			continue
		if k.state in ["cuddle", "bed", "doze"]:
			nick.at = house.push(nick.at - d.normalized() * (near - d.length()), nick.r)
			continue
		_bump(k, d)

func _bump(k: Kiddo, d: Vector2) -> void:
	var hard := nick.state == "dive"
	stats.bumps += 1
	if not k.wears.is_empty():
		for what_ in k.give_back():
			nick.dress_again(what_)
		hear("present", 0)
		words.burst(nick.global_position + Vector3(0, 1.8, 0), "star", 12, 2.6, 0.04)
	var s := k.goal
	if hard and s and s.armed and s.kind != "train" and k.state in ["walk", "munch"] and k.at.distance_to(s.at) < 1.75 and not nick.aching:
		stats.saves += 1
		_doomed = s
		nick.look_along(s.at - nick.at)
		nick.t = minf(nick.t, 0.12)
		slow(0.28, 0.65)
		shots.drama(0.9)
		k.bumped((k.at - s.at).normalized().rotated(0.5), true)
	else:
		k.bumped(_mercy(k, d.normalized()), hard)
		words.shout("word_shh", k.global_position + Vector3(0, 1.75, 0.2), 0.75, 0.8)
	hear("tok%d" % (1 + randi() % 3), 1, 0.06, 1.15)
	hear("sleeptalk%d" % (1 + randi() % 2), -10, 0.1)
	words.ring(Vector3(k.at.x, 0.05, k.at.y), 8, 0.12, 2.2)
	if not hard:
		nick.vel *= 0.55

## Nobody gets pushed straight into a trap.
func _mercy(k: Kiddo, d: Vector2) -> Vector2:
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
		var q := d.rotated(turn)
		var ok := true
		for s in snags:
			for i in 7:
				var at := k.at + q * (0.4 + i * 0.4)
				if (s.armed and s.kind != "train" and at.distance_to(s.at) < s.bite + 0.32) or s.on_track(at, 0.5):
					ok = false
		if ok and house.clear_at(k.at + q * 0.8, k.r):
			return q
	return d

func catchable() -> bool:
	return mode == "play" and grace <= 0.0 and nick.state in ["free", "hug", "rise", "dazed"] and nick.up < 0.3

func _hug(k: Kiddo) -> void:
	if nick.state != "hug":
		stats.hugs += 1
		nick.clingers.clear()
		nick.go("hug")
		nick.shakes = 0.0
		hug_t = 0.0
		hear("oof", -2)
	nick.clingers.append(k)
	k.go("cling")
	nick.thump(0.5)
	hear("squeak", -4, 0.1)
	freeze(0.05)
	words.heart(nick.global_position + Vector3(0.2, 2.2, 0.2))

func need() -> int:
	return 3 + nick.clingers.size()

func _hugging(dt: float) -> void:
	if nick.state != "hug":
		if not nick.clingers.is_empty():
			_let_go(3.0)
		return
	hug_t += dt
	if nick.shakes >= need():  # off they come, but not empty-handed
		var k: Kiddo = nick.clingers[0]
		var had := nick.hat_on
		_let_go(5.5)
		if had:
			_rob(k)
		nick.go("free")
		grace = 1.8
		words.ring(Vector3(nick.at.x, 0.1, nick.at.y), 14, 0.2, 4.0)
		hear("boing", 0)
	elif hug_t > 2.6:
		var k: Kiddo = nick.clingers[0]
		if nick.bare():
			_caught()
			return
		_let_go(4.0)
		_rob(k)
		nick.go("free")
		grace = 2.6
		words.ring(Vector3(nick.at.x, 0.1, nick.at.y), 14, 0.2, 4.0)

## The hat first. It can be had back once whoever took it is asleep again.
func _rob(k: Kiddo) -> void:
	var what_ := nick.strip()
	stats.lost += 1
	k.wear(what_)
	k.go("cheer")
	k.vel = Vector2(signf(6.0 - nick.at.x) if absf(6.0 - nick.at.x) > 0.2 else 1.0, 0.35).normalized() * 6.0
	hear("cheer", -2)
	hear("rip" if what_ == "coat" else "pop", 0)
	words.burst(nick.global_position + Vector3(0, 2.0, 0), "star", 8, 2.6, 0.04)

func _let_go(fast: float) -> void:
	for k: Kiddo in nick.clingers:
		var d := k.at - nick.at
		k.let_go((d if d.length() > 0.05 else Vector2.DOWN).normalized() * fast)
	nick.clingers.clear()

func _caught() -> void:
	_log("caught")
	lull = maxf(0.6, lull * 0.88)
	lively = maxf(0.75, lively * 0.94)
	if auto:
		result = "caught"
		mode = "over"
	else:
		shots.play("caught")

# ---------------------------------------------------------------- Grandma
func _ask_to_dance(k: Kiddo) -> void:
	nick.go("waltz")
	k.go("waltz")
	k.path = PackedVector2Array()
	var far := house.tree_at if not done() else house.hearth
	var to := k.at
	for i in 24:  # anywhere but where he was going
		var q := somewhere(k.at)
		if q.distance_to(far) > to.distance_to(far):
			to = q
	_waltz = {"k": k, "way": house.route(k.at, to), "c": (nick.at + k.at) * 0.5, "a": (nick.at - k.at).angle(), "t": 0.0}
	hear("waltz", 0, 0.0)
	words.heart(k.global_position + Vector3(0, 1.9, 0.2))

func _dance(dt: float) -> void:
	if _waltz.is_empty():
		return
	var w := _waltz
	var k: Kiddo = w.k
	w.t += dt
	w.a += dt * 4.4
	var way: PackedVector2Array = w.way
	if not way.is_empty():
		var d := way[0] - (w.c as Vector2)
		if d.length() < 0.12:
			way.remove_at(0)
			w.way = way
		else:
			w.c = (w.c as Vector2) + d.normalized() * minf(d.length(), 1.9 * dt)
	var o := Vector2.from_angle(w.a) * 0.44
	nick.at = house.push((w.c as Vector2) + o, nick.r)
	k.at = house.push((w.c as Vector2) - o, k.r)
	nick.look_along(-o)
	k.look_along(o)
	if fmod(w.t, 0.7) < dt:
		words.heart(Vector3(w.c.x, 2.1, w.c.y))
	if w.t > 2.7 or nick.state != "waltz":
		_waltz = {}
		_waltz_rest = 8.0
		if nick.state == "waltz":
			nick.go("free")
			nick.dizzy = 0.8
		k.set_off()

# ---------------------------------------------------------------- the traps
func sprung(s: Snag, d: Doll) -> void:
	var f := s.ahead()
	var over := Vector3(s.at.x, 1.7, s.at.y)
	freeze(0.10)
	shake(0.7)
	shots.drama(0.5)
	var away := (Vector2(6, 1) - s.at).normalized().rotated(randf_range(-0.8, 0.8))
	match s.kind:
		"mousetrap":
			hear("mousetrap", 5, 0.05)
			hear("knockout", 0)
			words.shout("word_snap", over, 1.0)
			words.burst(Vector3(s.at.x, 0.2, s.at.y), "crumb", 16, 3.6, 0.05)
		"glove":
			hear("punch", 3)
			hear("boing_big", 0)
			words.shout("word_boing", over + Vector3(-f.x, 0.3, 0), 1.0)
			words.burst(Vector3(s.at.x, 0.9, s.at.y), "star", 10, 3.4, 0.05)
		"marbles":
			hear("marbles", 4)
			words.shout("word_whoops", over, 0.95)
		"train":
			hear("train_whistle", 3)
			hear("tok1", 3)
			words.shout("word_choo", over, 1.0)
	if d is Nick:
		stats.hits += 1
		_doomed = null
		if not nick.clingers.is_empty():
			_let_go(4.0)
		_spill(Vector2(randf_range(-1.6, 1.6), randf_range(0.4, 1.8)), 3.2)
		nick.hurt()
		match s.kind:
			"mousetrap":
				s.stuck = true
				nick.rump.show()
				nick.launch(away * 2.4, 6.8, Vector3(-TAU * 1.27, 0, 0), 1)
				hear("ouch", -1)
			"glove":
				nick.look_along(-f)
				nick.launch(f * 8.6, 4.2, Vector3(-3.4, 0, 0), 1)
				nick.headache()
				hear("oof", 1)
			"marbles":
				nick.go("slip")
				nick.look_along(nick.vel if nick.vel.length() > 0.5 else away)
				hear("whoa", 0)
			"train":
				nick.on_train = s
				nick.go("ride")
				hear("waah", 0)
		return
	var k := d as Kiddo
	k.was_awake = not k.asleep()
	k.eyes("open")
	stats.sprung = stats.get("sprung", 0) + 1
	match s.kind:
		"mousetrap": k.fling(away * 2.2, 6.4, Vector3(TAU * 1.27, 0, 0))
		"glove": k.fling(f * 7.0, 4.0, Vector3(0, 13, 0))
		"marbles":
			k.fling((k.vel.normalized() if k.vel.length() > 0.2 else away) * 3.2, 4.2, Vector3(-TAU * 1.3, 0, 0))
		"train":
			k.on_train = s
			k.go("ride")
	hear("gasp", 0, 0.1, 1.1)

func landed() -> void:
	shake(0.5)
	hear("clatter", 2)
	words.ring(Vector3(nick.at.x, 0.05, nick.at.y), 14, 0.2, 3.6)
	house.jolt_all(0.35)

func knock(at: Vector2, soft: bool) -> void:
	if soft:
		hear("flump", -3)
		words.dust(Vector3(at.x, 0.5, at.y), 6, 0.16)
	else:
		hear("knockout", 1)
		shake(0.45)
		words.burst(Vector3(at.x, 1.2, at.y), "star", 8, 2.6, 0.045)

func hurting() -> void:
	hear("kettle", -12)

func _scream_out() -> void:
	stats.screams += 1
	nick.clingers.clear()
	if auto:
		nick.relief()
		grace = 1.5
		return
	shots.play("scream")

func _scream_in() -> void:
	stats.too_late += 1
	nick.relief()
	nick.go("yell")
	nick.yelling = 1.2
	hear("scream", 5)
	hear("shatter", -6)
	shake(1.0)
	house.jolt_all(1.0)
	words.shout("word_aaargh", nick.global_position + Vector3(0, 2.7, 0.2), 1.25, 1.4)
	words.ring(nick.global_position + Vector3(0, 0.6, 0), 20, 0.28, 6.0)
	wake_all(null)

## Everybody up.
func wake_all(k: Kiddo) -> void:
	var any := false
	for q in kids:
		if q.asleep() and not q.elder and not q.state in ["air", "ride"]:
			q.wake(q == k)
			any = true
	if not any:
		return
	stats.woken += 1
	if not chase:
		chase = true
		Sfx.music("escape")
		var who := k if k else kids[0]
		words.shout("word_santa", who.global_position + Vector3(0, 2.0, 0.2), 1.0, 1.3)
		hear("gasp", 0)
		hear("cheer", -5)

func tucked_in(k: Kiddo) -> void:
	hear("yawn", -4, 0.05, 1.2)
	words.heart(Vector3(k.at.x, 1.6, k.at.y))

func cookie_for(k: Kiddo) -> Snag:
	var best: Snag = null
	var low := INF
	for s in snags:
		if s.stuck:
			continue
		var d := s.at.distance_to(k.at) + (0.0 if s.armed else 4.0) + randf() * 3.0
		for o in kids:
			if o != k and o.goal == s and o.state in ["walk", "munch", "rearm"]:
				d += 9.0
		if d < low:
			low = d
			best = s
	return best

func somewhere(from: Vector2) -> Vector2:
	for i in 20:
		var q := Vector2(randf_range(1.0, 11.0), randf_range(-1.6, 4.2))
		if q.distance_to(from) > 3.0 and house.clear_at(q, 0.5) and not snags.any(func(s): return s.at.distance_to(q) < 1.0 or s.on_track(q, 0.6)):
			return q
	return house.open_near(Vector2(6, 2.4))

# ---------------------------------------------------------------- where to go next
func danger() -> Kiddo:
	var worst: Kiddo = null
	for k in kids:
		if k.state in ["walk", "munch"] and k.close > (worst.close if worst else 0.0):
			worst = k
	return worst

func _point() -> void:
	offer = what()
	goal = {}
	var k := danger()
	if nick.aching:
		goal = {"at": Vector3(house.window_at.x, 2.15, house.window_at.y + 0.35), "why": "window"}
	elif k and number < 2 and k.close > 0.25:
		goal = {"at": k.global_position + Vector3(0, 2.55, 0), "why": "kid"}
	elif held >= 0 and gifts[held].id != "teddy":
		var q := house.spots[held]
		goal = {"at": Vector3(q.x, 0.95, q.y), "why": "spot"}
	else:
		var near := INF
		for g in gifts:
			if g.where == "floor" and g.id != "teddy" and nick.at.distance_to(g.at) < near:
				near = nick.at.distance_to(g.at)
				goal = {"at": _top(g), "why": "floor"}
		if goal.is_empty():
			if left() > 0:
				goal = {"at": Vector3(house.sack_at.x, 1.35, house.sack_at.y), "why": "sack"}
			elif done():
				goal = {"at": Vector3(house.hearth.x, 1.5, house.hearth.y - 0.35), "why": "chimney"}
	# One word with one key, and only one at a time
	hints.word = ""
	if nick.state == "hug":
		hints.key = "dive"
		hints.word = "Shake!"
		hints.spot = nick.global_position + Vector3(0, 2.75, 0)
	elif not offer.is_empty() and not offer.get("quiet", false):
		hints.key = "use"
		hints.word = offer.word
		hints.spot = offer.at
	elif k and number < 3 and k.close > 0.55 and nick.state == "free" and not nick.aching:
		var d := nick.at.distance_to(k.at)
		if d > 1.3 and d < 3.1:
			hints.key = "dive"
			hints.word = "Dive!"  # never on top of the child it is about
			hints.spot = nick.global_position + (Vector3(0, 2.75, 0) if k.at.y > nick.at.y - 0.4 else Vector3(0, -0.2, 1.0))

# ---------------------------------------------------------------- the feel of it
func hear(id: String, volume := 0.0, vary := 0.05, pitch := 1.0) -> void:
	if not auto:
		Sfx.play(id, volume, vary, pitch * (1.0 if _slow <= 0.0 else 0.72))

func freeze(t: float) -> void:
	if not auto:
		_freeze = maxf(_freeze, t)

func slow(k: float, t: float) -> void:
	if not auto:
		_slow_k = k
		_slow = t

func shake(power: float) -> void:
	if Settings.shake:
		_trauma = maxf(_trauma, power)

func _process(delta: float) -> void:
	if auto:
		return
	_pace(delta)
	delta = minf(delta, 0.05)
	if not puppet:
		_read()
		_mouse_rest += delta
		var arrow := board.open_ or _mouse_walk or _mouse_rest < 1.5
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if arrow else Input.MOUSE_MODE_HIDDEN
	board.looks(delta)
	if board.open_ or board._k > 0.5:
		shots.update(delta, true)
		hints.legs = 0.0
		hints.word = ""
		hints.step(delta)
		return
	var dt := delta
	if _freeze > 0.0:
		_freeze -= delta
		dt = 0.0
	elif _slow > 0.0:
		_slow -= delta
		dt *= lerpf(1.0, _slow_k, smoothstep(0.0, 0.18, _slow))
	if shots.hurry():
		dt = delta * 3.0
	var n := maxi(1, ceili(dt / 0.0175))
	for i in n:
		step(dt / n)
		shots.step(dt / n)
	looks(maxf(dt, delta * 0.04))
	shots.update(delta, false)
	hints.step(delta)

func looks(dt: float) -> void:
	nick.looks(dt)
	for k in kids:
		k.looks(dt)
	for s in snags:
		s.looks(dt)
	for q in trails:
		q.looks(dt)
	var lit := 1.0 if shots.scene in ["morning", "close"] else float(gifts.filter(func(g): return g.where == "tree").size()) / float(home.gifts)
	house.lit = move_toward(house.lit, lit, dt * 0.7)
	words.dark = house.dark
	house.looks(dt)
	street.looks(dt)
	words.step(dt)
	for i in gifts.size():
		var g := gifts[i]
		var n: Node3D = g.node
		g.pop = maxf(0.0, g.pop - dt * 2.4)
		if g.where in ["floor", "tree"]:
			n.show()
			n.position = Vector3(g.at.x, g.up, g.at.y)
			n.rotation = g.turn
			var q: float = sin(g.pop * 9.0) * g.pop * 0.35
			n.scale = Vector3(1.0 - q * 0.6, 1.0 + q, 1.0 - q * 0.6)
		if g.ghost and g.ghost.visible:
			var want := 1.0 if i == held else 0.0
			for m: MeshInstance3D in g.ghost.find_children("*", "MeshInstance3D", true, false):
				m.set_instance_shader_parameter("want", want)
	var show_ := mode == "play" and not goal.is_empty() and hints.word == "" and nick.state != "hug"
	_arrow.scale = _arrow.scale.lerp(Vector3.ONE * (0.62 if show_ else 0.001), 1.0 - exp(-dt * 14.0))
	_arrow.visible = _arrow.scale.x > 0.02
	if not goal.is_empty():
		var at: Vector3 = goal.at + Vector3(0, 0.13 + 0.13 * absf(sin(clock * 4.2)), 0)
		_arrow.position = at if not show_ or _arrow.position.distance_to(at) > 9.0 else _arrow.position.lerp(at, 1.0 - exp(-dt * 13.0))
	_arrow.rotation.y = sin(clock * 2.1) * 0.5
	hints.legs = move_toward(hints.legs, 1.0 if mode == "play" and number == 0 and walked < 1.6 and played > 0.6 and not board.open_ else 0.0, dt * 5.0)
	_trauma = maxf(0.0, _trauma - dt * 1.9)
	if mode == "play" and not chase:
		var k := danger()
		_tick -= dt
		if k and _tick <= 0.0:
			_tick = lerpf(0.55, 0.11, k.close)
			hear("tick", lerpf(-20.0, -7.0, k.close), 0.0, 1.0 + 0.35 * k.close)
	if nick.aching and mode == "play":
		_steam -= dt
		if _steam <= 0.0:
			_steam = 0.40
			hear("kettle", lerpf(-22.0, -5.0, nick.full), 0.0, lerpf(0.7, 1.45, nick.full))
var _steam := 0.0

# ---------------------------------------------------------------- hands on the keys
func _read() -> void:
	var m := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		m.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		m.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		m.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		m.y += 1
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if stick.length() > 0.25:
		m = stick.normalized() * smoothstep(0.25, 0.85, stick.length())
	if m == Vector2.ZERO and _mouse_walk and mode == "play":  # hold the right button to walk to the pointer
		var p := get_viewport().get_mouse_position()
		var d := cam.project_ray_normal(p)
		var o := cam.project_ray_origin(p)
		if d.y < -0.05:
			var q: Vector3 = o + d * (-o.y / d.y)
			var to := Vector2(q.x, q.z) - nick.at
			if to.length() > 0.3:
				m = to.normalized()
	ctl.move = m

## When the window changes size, the old picture buffers have to be gone before the new ones are
## made. Otherwise the new ones land in slow memory and the game runs at half speed from then on.
func _resized() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_lid.show()
	_blink = 0.35
	get_viewport().scaling_3d_scale = 0.1

## On a slower computer the picture gets a little less sharp, so that everything keeps moving smoothly.
func _pace(delta: float) -> void:
	if _blink > 0.0:
		_blink -= delta
		if _blink <= 0.0:
			var vp := get_viewport()
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if _sharp < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = _sharp
			_lid.hide()
		return
	if delta > 0.12 or board.open_ or mode != "play":
		return
	_shown += 1
	_spent += delta
	_late = _late + delta if delta > _patience else maxf(0.0, _late - delta)
	if _late > 1.2 and _sharp > 0.55 and not puppet:
		_late = 0.0
		_sharp = maxf(0.55, _sharp - 0.17)
		_blink = 0.1
		get_viewport().scaling_3d_scale = 0.1

func _notification(what_: int) -> void:
	if what_ == NOTIFICATION_APPLICATION_FOCUS_OUT and minds_focus and not auto and not puppet and mode == "play" and board and not board.open_:
		board.toggle()

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		Kit.pad = true
	elif e is InputEventKey or e is InputEventMouseButton:
		Kit.pad = false
	if auto:
		return
	if e is InputEventMouse:
		_mouse_rest = 0.0
	var key: int = e.physical_keycode if e is InputEventKey and e.pressed and not e.echo else 0
	var button: int = e.button_index if e is InputEventJoypadButton and e.pressed else -1
	if key == KEY_ESCAPE or button == JOY_BUTTON_START:
		board.toggle()
		return
	if key == KEY_F11 or (key == KEY_ENTER and e.alt_pressed):
		Settings.set_fullscreen(not Settings.fullscreen)
		Settings.save()
		return
	if board.open_:
		board.input(e)
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
		_mouse_walk = e.pressed
	var use_: bool = key in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_F] or button in [JOY_BUTTON_A, JOY_BUTTON_X] or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT)
	var dive: bool = key in [KEY_SPACE, KEY_SHIFT] or button in [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER]
	if use_ or dive:
		hints.pressed()
	if mode == "play":
		if use_:
			ctl.use = true
		if dive:
			ctl.dive = true
		if use_ and nick.state == "hug":
			ctl.dive = true
	elif use_ or dive:
		shots.pressed()

## How each try went, in a small text file, so that play tests can be talked about afterwards.
func _log(how: String) -> void:
	if auto or puppet:
		return
	var f := FileAccess.open(diary, FileAccess.READ_WRITE) if FileAccess.file_exists(diary) else FileAccess.open(diary, FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line("%s  house %d (%s), try %d: %s after %d s. Hits %d, saves %d, bumps %d, screams at the window %d, indoors %d, kids woken %d, hugs %d, clothes lost %d. %d pictures a second" % [Time.get_datetime_string_from_system(false, true), number + 1, home.who, tries, how, int(played), stats.hits, stats.saves, stats.bumps, stats.screams, stats.too_late, stats.woken, stats.hugs, stats.lost, roundi(_shown / maxf(0.1, _spent))])
		_shown = 0
		_spent = 0.0
