class_name Night
extends Node3D
## A rough test of one idea. The spell worked, but the kids walk in their sleep, straight at their own traps.
## step() is all of the rules and runs without a screen; looks() is everything you see.

const FULL := 8.5  # seconds he can keep a scream in
const HEAP := Vector2(7.15, -1.5)
const UP := Vector2(5.7, -2.15)  # in the fireplace itself
const COOL := 0.55  # between snowballs
const TOSS := 3.4  # how far he can throw a present
const CLIMB := 1.1  # seconds to squeeze up a chimney with children after him
## Where presents can go: somewhere different each night, never two close together.
## The last two are in front of the glove, from night 2, and in front of the toaster, from night 3.
const SPOTS: Array[Vector2] = [Vector2(8.6, 2.25), Vector2(3.5, 3.95), Vector2(1.35, 0.7), Vector2(11.15, 1.85), Vector2(1.55, 4.0), Vector2(8.3, 4.0), Vector2(3.5, -0.55)]
const BAGS := [["box", "dino", "guitar"], ["box", "bike", "guitar"], ["box", "dino", "guitar", "bike"], ["tall", "dino", "guitar", "bike"], ["box", "dino", "guitar", "bike", "tall"]]
const EASE := [1.7, 1.5, 1.35, 1.2, 1.1, 1.0]
const NEWS := ["Don't wake the kids.", "Night 2. Both of them.", "Night 3. One more present.", "Night %d. They walk faster."]
## Model, how he holds it, and how big it is on the floor.
const GOODS := {
	"dino": ["wrap_dino", Hands.CARRY.dino, 1.0], "guitar": ["wrap_guitar", Hands.CARRY.guitar, 1.0], "bike": ["wrap_bike", Hands.CARRY.bike, 0.95],
	"box": ["gift_a", [Vector3(0, 0.0, 0.66), Vector3(-6, 22, 4), 1.35], 1.35], "tall": ["gift_b", [Vector3(0, -0.02, 0.66), Vector3(-6, 22, 4), 1.35], 1.35],
	"teddy": ["teddy", Hands.CARRY.teddy, 1.0],
}
const MUMBLES := {
	"train": ["all aboard...", "one ticket, please...", "choo... choo..."], "glove": ["put 'em up...", "round two...", "I am the champion..."],
	"toast": ["mmm... toast...", "is it breakfast...?", "extra butter..."], "marbles": ["my marbles...", "ice skating...", "wheee..."],
}
const BUMPED := ["'scuse me, Dad...", "big pillow...", "soft wall...", "mmf...", "so squishy...", "is that... a sofa?"]
const FIXED := ["there. all better...", "good trap...", "hee hee... reset...", "sleep tight, trap..."]
const PHEW := ["much better.", "ahh. lovely.", "sorry, neighbours.", "every. single. year."]
const AWAKE := ["SANTA?!", "IT'S HIM!", "GET HIM!", "I KNEW IT!"]
const NEIGHBOURS := ["Some of us are SLEEPING!", "Every single year!", "Is that a goose?!", "I'm telling the elves!", "Put a sock in it!"]
const WHY := {
	"glove": "%s was punched awake.", "train": "%s was run over, gently, by a train.", "toast": "%s got toast for breakfast. Early.", "marbles": "%s went skating without skates.",
	"burst": "He could not hold it in.", "": "",
}

static var best := 0  # most nights in a row, for as long as the game is open
static var seen := {}  # hints that have done their job
var room: Parlour
var outside: Outside
var santa: Saver
var kids: Array[Walker] = []
var snares: Array[Snare] = []
var fx: Fx
var hud: NightHud
var stage: Node3D
var auto := Callable()  # tests play through this
var ctl := {move = Vector2.ZERO, dive = false, use = false, tap = false, fire = false, aim = {}}

var level := 1
var state := "land"  # land, work, scream, burst, chase, leave, caught, over
var clock := 0.0
var spent := 0.0  # seconds of this night
var held := ""
var heap: Array[Dictionary] = []
var spots: Array[Dictionary] = []
var loose: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var offer := {}
var using := 0.0
var placed := 0
var chase_pace := 4.0
var ease := 1.0  # traps take longer to go off on the first nights
var climb := 0.0
var note := {hits = 0, saved = 0, screams = 0, bumps = 0, snow = 0, fixed = 0, why = "", who = ""}
var headline := ""
var head_t := 99.0
var result := {}

var _rise := [INF, INF]
var _cool := 0.0
var _slow := 1.0
var _drama := 0.0
var _dry := 0.0
var _mumble := 0.0
var _shoved := {trap = null, t = -9.0}  # who he just pushed clear, and of what
var _puffs := 0.0
var _said := 0
var _cued := {}
var _t := 0.0
var _cam: Camera3D
var _shake := 0.0
var _near := 0.0  # how far the camera has leaned in
var _look := Vector2(6, 1)
var _cut := true  # jump there, instead of gliding
var _dots := []
var _ghost: Node3D
var _ghost_of := ""
var _photo: Image
var _photo_score := 0
var _photo_vp: SubViewport
var _mouse := Vector2(800, 450)
var _quick := {dive = false, tap = false, fire = false}

func _ready() -> void:
	Settings.load_all()
	room = Parlour.new()
	add_child(room)
	room.build()
	outside = Outside.new()
	add_child(outside)
	outside.build()
	snares = Snare.all(self)
	for s in snares:
		add_child(s)
	room.chart()
	for s in snares:
		room.avoid(func(q): return s.inside(q) if s.kind != "train" else q.distance_to(s.at) < Parlour.LOOP + 0.42)
	_cam = Camera3D.new()
	_cam.fov = 34.0
	_cam.far = 220.0
	add_child(_cam)
	_cam.make_current()
	for i in 2:
		_dots.append(_trail())
	hud = NightHud.new()
	add_child(hud)
	hud.setup(self)
	begin(1)

## A fresh night in the same room.
func begin(n: int) -> void:
	level = n
	if stage:
		stage.queue_free()
	stage = Node3D.new()
	add_child(stage)
	fx = Fx.new()
	stage.add_child(fx)
	santa = Saver.new()
	santa.room = room
	stage.add_child(santa)
	kids.clear()
	for q: Array in [["Mia", Vector3(5.15, 0.5, 2.62), Vector2(4.75, 1.72), Vector2.UP], ["Leo", Vector3(2.53, 0.5, 1.63), Vector2(3.52, 1.88), Vector2(0.97, 0.24)]]:
		var k := Walker.new()
		k.setup(q[0])
		k.night = self
		stage.add_child(k)
		k.sit_at(q[1], q[2], q[3])
		k.pace = minf(1.3, 0.74 + 0.07 * (n - 1))
		kids.append(k)
	if n == 1:  # the longest walk first, to the trap that explains itself
		kids[0].first = "glove"
	kids[1]._side = -1.0
	for s in snares:
		s.reset()
	heap.clear()
	spots.clear()
	loose.clear()
	shots.clear()
	_ghost = null
	_ghost_of = ""
	held = ""
	placed = 0
	spent = 0.0
	using = 0.0
	offer = {}
	_cool = 0.0
	_slow = 1.0
	_drama = 0.0
	_photo = null
	_photo_score = 0
	climb = 0.0
	_shoved = {trap = null, t = -9.0}
	ease = EASE[mini(n, EASE.size()) - 1]
	chase_pace = minf(4.7, 4.1 + 0.12 * (n - 1))
	note = {hits = 0, saved = 0, screams = 0, bumps = 0, snow = 0, fixed = 0, why = "", who = ""}
	var bag: Array = BAGS[mini(n, BAGS.size()) - 1]
	for i in bag.size():
		var m := _model(bag[i])
		var a := i * 2.4 + 0.4
		m.position = Vector3(HEAP.x + cos(a) * 0.34 * float(i > 0), 0, HEAP.y + sin(a) * 0.3 * float(i > 0))
		m.rotation.y = i * 1.3
		stage.add_child(m)
		heap.append({what = bag[i], node = m})
	for p in _choose(bag.size()):
		_spot(p)
	drop_teddy(Vector2(7.55, 1.3))
	_rise = [1.6, 24.0] if n == 1 else [1.4, 6.0 if n == 2 else 3.5]
	room.show()
	outside.away()
	Sfx.muffle(false)
	Sfx.music("house", 1.0)
	Sfx.bed(0.05, 0.5, 0.4)
	santa.put(UP)
	santa.to("scene")
	santa.hide()
	_cut = true
	_go("land")

func _choose(n: int) -> Array:
	var all := SPOTS.slice(0, mini(SPOTS.size(), 4 + level))
	for turn in 60:
		all.shuffle()
		var out := all.slice(0, n)
		var close := INF
		for i in n:
			for j in i:
				close = minf(close, out[i].distance_to(out[j]))
		if close > 3.2 - turn * 0.02:
			return out
	return all.slice(0, n)

func _model(what: String) -> Node3D:
	var m := Mats.model(GOODS[what][0])
	m.scale = Vector3.ONE * float(GOODS[what][2])
	return m

func _spot(p: Vector2) -> void:
	var n := Node3D.new()
	n.position = Vector3(p.x, 0, p.y)
	stage.add_child(n)
	var mark := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * 1.7
	mark.mesh = q
	mark.position.y = 0.055
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/world/spot.gdshader")
	mark.material_override = m
	n.add_child(mark)
	var l := OmniLight3D.new()
	l.light_color = Color("ffcf86")
	l.light_energy = 0.5
	l.omni_range = 2.0
	l.position.y = 0.6
	l.light_cull_mask = House.INDOOR_MASK
	n.add_child(l)
	spots.append({at = p, node = n, mark = mark, light = l, done = false, lit = 0.6, age = 0.0, model = null})

func _go(s: String) -> void:
	state = s
	clock = 0.0
	_cued = {}

func _cue(at: float) -> bool:
	if clock < at or _cued.has(at):
		return false
	_cued[at] = true
	return true

func say(text: String) -> void:
	headline = text
	head_t = 0.0

func left() -> int:
	return spots.size() - placed

## The one piece of advice that matters, until he has done it once.
func telling() -> bool:
	return state == "work" and level == 1 and not seen.has("bump") and not seen.has("save") and santa.doing == "walk" and kids[0].doing in ["walk", "stand"] and kids[0].clock > 0.5

func paused_() -> bool:
	return get_tree().paused

# ---------------------------------------------------------------- controls
func _process(delta: float) -> void:
	_read()
	var gap := minf(delta, 0.1)
	_slow = move_toward(_slow, 0.32 if _drama > 0.0 else 1.0, delta * 9.0)
	_drama = maxf(0.0, _drama - delta)
	gap *= _slow
	while gap > 0.0001:
		var d := minf(gap, 1.0 / 60.0)
		step(d)
		ctl.dive = false
		ctl.fire = false
		ctl.tap = false
		gap -= d
	looks(delta)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_mouse = e.position
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_quick.fire = true
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_SPACE:
				_quick.dive = true
			KEY_E:
				_quick.tap = true
			KEY_ESCAPE:
				hud.pause()

func _any(keys: Array) -> float:
	return float(keys.any(func(k): return Input.is_physical_key_pressed(k)))

func _read() -> void:
	if auto.is_valid():
		ctl = auto.call(self)
		return
	ctl = {
		move = Vector2(_any([KEY_D, KEY_RIGHT]) - _any([KEY_A, KEY_LEFT]), _any([KEY_S, KEY_DOWN]) - _any([KEY_W, KEY_UP])).limit_length(1.0),
		dive = _quick.dive, tap = _quick.tap, use = _quick.tap or Input.is_physical_key_pressed(KEY_E), fire = _quick.fire, aim = aim_at(_mouse),
	}
	_quick = {dive = false, tap = false, fire = false}

## What the mouse is pointing at. Near something worth hitting, it finds it.
func aim_at(m: Vector2) -> Dictionary:
	var best_ := {}
	var close := 74.0
	for q in marks():
		if held != "" and not (held == "teddy" and q.who is Walker):
			continue
		var d := _cam.unproject_position(q.at).distance_to(m)
		if d < close:
			close = d
			best_ = q
	if not best_.is_empty():
		return best_
	var o := _cam.project_ray_origin(m)
	var n := _cam.project_ray_normal(m)
	var p := o + n * (o.y / maxf(0.01, -n.y))
	var q := Vector2(clampf(p.x, 0.3, Parlour.W - 0.3), clampf(p.z, Parlour.BACK + 0.3, Parlour.FRONT - 0.3))
	if held != "":
		q = santa.p + (q - santa.p).limit_length(TOSS)
	return {at = Vector3(q.x, 0.0, q.y)}

func mark_snare(s: Snare) -> Dictionary:
	return {at = s.target(), who = s}
func mark_kid(k: Walker) -> Dictionary:
	return {at = k.position + Vector3(0, 0.95, 0), who = k}
func marks() -> Array:
	var out := []
	for s in snares:
		if s.ready_():
			out.append(mark_snare(s))
	for k in kids:
		if k.about():
			out.append(mark_kid(k))
	return out

# ---------------------------------------------------------------- rules
func step(dt: float) -> void:
	clock += dt
	match state:
		"land":
			_scene_land(dt)
		"work", "chase":
			_play(dt)
		"burst":
			_scene_burst(dt)
		"scream":
			_scene_scream(dt)
		"leave":
			_scene_leave(dt)
		"caught":
			_scene_caught(dt)

func _play(dt: float) -> void:
	spent += dt
	_cool = maxf(0.0, _cool - dt)
	for i in kids.size():
		if state == "work" and kids[i].doing == "sit" and spent > _rise[i]:
			kids[i].to("rise")
			_dream(kids[i], ["mmf...", "yawwwn..."][i], 1.4)
			Sfx.play("yawn", -5)
	_use(dt)
	if ctl.fire and _cool <= 0.0 and santa.able() and santa.work <= 0.0 and not ctl.aim.is_empty():
		_throw(ctl.aim)
	var dive: bool = ctl.dive and santa.able() and santa.work <= 0.0
	santa.go(dt, ctl.move, dive)
	if dive:
		_dived()
	_touch()
	for k in kids:
		k.think(dt)
	for s in snares:
		s.step(dt)
	_fly(dt)
	_hold(dt)
	if state == "work":
		_mutter(dt)
	elif state == "chase":
		if santa.able() and santa.p.distance_to(Parlour.HEARTH) < 0.75 and not kids.any(func(k): return k.doing == "cling"):
			if climb <= 0.0:
				Sfx.play("squeeze", -4)
			climb += dt / CLIMB
			if climb >= 1.0:
				leave()
		else:
			climb = maxf(0.0, climb - dt * 2.0)
		if state == "chase":
			santa.pose = "squeeze" if climb > 0.12 and santa.able() else ""

## Things sleeping kids say, so you can guess where they are going.
func _mutter(dt: float) -> void:
	_mumble -= dt
	if _mumble > 0.0:
		return
	_mumble = randf_range(3.2, 5.0)
	var some := kids.filter(func(k): return k.doing == "walk" and k.goal and not (k == kids[0] and telling()))
	if not some.is_empty():
		var k: Walker = some.pick_random()
		_dream(k, MUMBLES[k.goal.kind].pick_random(), 2.2)
		Sfx.play(["sleeptalk1", "sleeptalk2"].pick_random(), -9, 0.08)

func _dream(k: Walker, text: String, life := 2.0) -> void:
	fx.say(text, Vector3(0, 1.75, 0), "dream", life, k)

func _speak(text: String, life := 1.8) -> void:
	fx.say(text, Vector3(0, 2.15, 0), "say", life, santa)

# ---------------------------------------------------------------- what he does with his hands
func _use(dt: float) -> void:
	offer = _offers()
	if offer.is_empty():
		using = 0.0
		if ctl.tap and held != "" and santa.able():
			_put_down()
		return
	if offer.hold <= 0.0:
		using = 0.0
		if ctl.tap:
			offer.act.call()
			offer = {}
	elif ctl.use:
		using += dt / float(offer.hold)
		santa.work = 0.12
		santa.face((offer.p as Vector2) - santa.p, 0.2)
		if using >= 1.0:
			using = 0.0
			offer.act.call()
			offer = {}
	else:
		using = maxf(0.0, using - dt * 3.0)

func _offers() -> Dictionary:
	if not santa.able():
		return {}
	var s := santa.p
	var list := []
	if held != "":
		if held != "teddy":
			for q in spots:
				if not q.done and q.at.distance_to(s) < 1.2:
					list.append({p = q.at, up = 1.1, text = "Put it down", hold = 0.0, act = _deliver.bind(q)})
	else:
		if not heap.is_empty() and HEAP.distance_to(s) < 1.6:
			list.append({p = HEAP, up = 1.45, text = "Take a present", hold = 0.0, act = _take_one})
		for e in loose:
			if e.p.distance_to(s) < 1.0 and e.up < 0.4:
				list.append({p = e.p, up = 1.0, text = "Pick it up", hold = 0.0, act = _pick_up.bind(e)})
		if state == "work":
			for q in snares:
				if not q.off and q.near(s) and not santa.brewing:
					list.append({p = q.at if q.kind != "train" else s + (q.at - s).normalized() * 0.6, up = 2.0, text = q.label, hold = 0.7, act = _switch_off.bind(q), over = q.over()})
			if left() == 0 and Parlour.HEARTH.distance_to(s) < 1.0 and not santa.brewing:
				list.append({p = Parlour.HEARTH, up = 2.3, text = "Up the chimney", hold = 0.0, act = leave})
	var out := {}
	var close := INF
	for q: Dictionary in list:
		var d := s.distance_to(q.p) - 0.35 * santa.ahead().dot(((q.p as Vector2) - s).normalized()) + (0.6 if q.hold > 0.0 else 0.0)
		if d < close:
			close = d
			out = q
	return out

func _grab(what: String) -> void:
	held = what
	santa.carry(GOODS[what][0], GOODS[what][1])
	santa.squash(-0.12)

func _take_one() -> void:
	var h: Dictionary = heap.pop_back()
	(h.node as Node3D).queue_free()
	_grab(h.what)
	Sfx.play("scoop", -4)

func _pick_up(e: Dictionary) -> void:
	loose.erase(e)
	(e.node as Node3D).queue_free()
	_grab(e.what)
	Sfx.play("scoop", -4)

func _empty() -> String:
	var was := held
	held = ""
	santa.empty_hands()
	return was

func _put_down() -> void:
	var what := _empty()
	_drop(what, santa.p + santa.ahead() * 0.7, 0.3, santa.ahead() * 0.6, 0.0)
	Sfx.play("put", -6)

func _drop(what: String, p: Vector2, up: float, v: Vector2, vy: float) -> void:
	var m := _model(what)
	stage.add_child(m)
	loose.append({what = what, node = m, p = room.push(p, 0.22), up = up, v = v, vy = vy, spin = randf_range(-6.0, 6.0) if vy > 1.0 else 0.0, turn = randf() * TAU, tip = 0.0, t = 0.0})

func drop_teddy(p: Vector2) -> void:
	_drop("teddy", p, 0.0, Vector2.ZERO, 0.0)

func _deliver(q: Dictionary) -> void:
	_settle(q, _empty())
	santa.work = 0.16

func _settle(q: Dictionary, what: String) -> void:
	q.done = true
	placed += 1
	var m := _model(what)
	(q.node as Node3D).add_child(m)
	m.rotation.y = randf_range(-0.5, 0.5)
	q.model = m
	fx.stars(Vector3(q.at.x, 0.7, q.at.y), 6, 3.6)
	Sfx.play("present", 0)
	if placed == 2 and _rise[1] > spent + 1.0:
		_rise[1] = spent + 1.0
	if left() == 0 and state == "work":
		Sfx.play("all_done", -3)
		say("Now the chimney.")

func _switch_off(s: Snare) -> void:
	s.shut()
	note.fixed += 1
	seen.fix = true
	fx.puff(s.over() - Vector3(0, 0.6, 0), Color(1, 1, 1, 0.8), 10, 2.0, 0.4, 0.6)
	_speak(["shh.", "bedtime.", "not tonight.", "stay."].pick_random(), 1.1)

## Snow if his hands are free. Otherwise, whatever is in them.
func _throw(a: Dictionary) -> void:
	_cool = COOL
	var to_: Vector3 = a.at
	var d := Vector2(to_.x, to_.z) - santa.p
	santa.face(d)
	santa.toss()
	Sfx.play("throw", -3)
	if held != "":
		var what := _empty()
		var far := clampf(d.length(), 0.8, TOSS)
		var time := 0.32 + far * 0.055
		_drop(what, santa.p + d.normalized() * 0.5, 1.15, d.normalized() * (far - 0.5) * 0.82 / time, 0.5 * 17.0 * time - 1.15 / time)
		return
	note.snow += 1
	seen.throw = true
	var from := santa.position + Vector3(0, 1.45, 0)
	var n: Node3D = null
	if DisplayServer.get_name() != "headless":
		n = Hands.snowball(1.15)
		stage.add_child(n)
	shots.append({node = n, from = from, mark = a, t = 0.0, all = clampf(from.distance_to(to_) / 13.5, 0.14, 0.6)})

func _fly(dt: float) -> void:
	for e in shots.duplicate():
		e.t += dt
		var who = e.mark.get("who")
		var to_: Vector3 = who.target() if who is Snare else (mark_kid(who).at if who is Walker else e.mark.at)
		var k: float = e.t / e.all
		if e.node:
			(e.node as Node3D).position = (e.from as Vector3).lerp(to_, minf(1.0, k)) + Vector3(0, 2.2 * e.all * 4.0 * k * (1.0 - k), 0)
		if k < 1.0:
			continue
		shots.erase(e)
		if e.node:
			(e.node as Node3D).queue_free()
		fx.puff(to_ + Vector3(0, 0.1, 0.1), Color.WHITE, 14, 2.8, 0.36, 0.5, 3.0)
		Sfx.play("snowhit", -3, 0.1)
		if who is Snare:
			who.early()
		elif who is Walker:
			_snowed(who)
	for e in loose.duplicate():
		e.t += dt
		if e.up > 0.0 or e.vy > 0.0:
			e.vy -= 17.0 * dt
			e.up += e.vy * dt
			e.tip += e.spin * dt
			if e.up <= 0.0:
				e.up = 0.0
				Sfx.play("land", -12)
				e.vy = -e.vy * 0.38 if e.vy < -2.0 else 0.0
				e.v *= 0.72
				e.spin *= 0.3
		else:
			e.v = (e.v as Vector2).move_toward(Vector2.ZERO, 7.0 * dt)
			e.tip = lerp_angle(e.tip, 0.0, 1.0 - exp(-14.0 * dt))
		var p: Vector2 = e.p + e.v * dt
		e.p = room.push(p, 0.2, e.up > 0.5)
		if room.bump != Vector2.ZERO:
			e.v = (e.v as Vector2).bounce(room.bump) * 0.45
		if e.up < 0.9:
			_loose_hits(e)

func _loose_hits(e: Dictionary) -> void:
	if e.what == "teddy":
		for k in kids:
			if k.can_bump() and k.p.distance_to(e.p) < 0.55 and (e.v as Vector2).length() > 0.8:
				_give(k, e)
				return
		return
	if e.t > 0.25:
		for q in spots:
			if not q.done and q.at.distance_to(e.p) < 0.72 and (e.v as Vector2).length() < 3.0 and e.up < 0.3:
				loose.erase(e)
				(e.node as Node3D).queue_free()
				_settle(q, e.what)
				fx.word("SPECIAL DELIVERY!", Vector3(q.at.x, 1.7, q.at.y), Color("ffd24a"), 0.62)
				return
	if (e.v as Vector2).length() > 2.0:
		for k in kids:
			if k.can_bump() and k.p.distance_to(e.p) < 0.5:
				k.nudge((e.v as Vector2).normalized())
				Sfx.play("squeak", -6)

func _give(k: Walker, e := {}) -> void:
	if e.is_empty():
		_empty()
	else:
		loose.erase(e)
		(e.node as Node3D).queue_free()
	k.cuddle()
	_dream(k, "teddy...", 2.4)
	Sfx.play("giggle", -8, 0.0, 0.8)

func _snowed(k: Walker) -> void:
	if not k.dozing():
		if k.doing == "chase":
			k.shaken((k.p - santa.p).normalized() * 0.7)
			fx.word("BRRR!", k.position + Vector3(0, 1.7, 0), Color("8fe3ff"), 0.6)
		return
	if k.feed():
		_dream(k, ["mmm. ice cream...", "brain freeze...", "snow day..."].pick_random(), 2.0)
		Sfx.play("slurp", -6)

# ---------------------------------------------------------------- bumping into people
func _touch() -> void:
	var s := santa
	for k in kids:
		var d := k.p - s.p
		var gap := Saver.R + Walker.R + (0.2 if s.doing == "dive" else 0.06)
		if d.length() > gap or s.up > 1.0 or not k.dozing() or s.doing in ["scene", "ride"] or k.high > 0.2:
			continue
		var n := d.normalized() if d.length() > 0.02 else s.ahead()
		if k.can_bump():
			if held == "teddy":
				_give(k)
				continue
			if k.goal and k.danger() > 0.75:
				_shoved = {trap = k.goal, t = spent}
			k.p = room.push(s.p + n * gap, Walker.R)
			var hard := s.aloft() or s.doing == "belly"
			k.nudge(n.rotated(randf_range(-0.45, 0.45)), 0.75 if hard else 1.5)
			s.squash(0.2)
			note.bumps += 1
			seen.bump = true
			Sfx.play("boing", -9, 0.1, 1.15)
			if randf() < 0.6:
				_dream(k, BUMPED.pick_random(), 1.5)
		elif k.doing in ["cuddle", "rise"]:
			s.p = room.push(k.p - n * gap, Saver.R)
		else:
			k.p = room.push(s.p + n * gap, Walker.R)
	var d := kids[0].p - kids[1].p
	if d.length() < Walker.R * 2.0 and kids[0].high + kids[1].high < 0.2:  # two sleepwalkers, one corridor
		var n := d.normalized() if d.length() > 0.02 else Vector2.RIGHT
		for i in 2:
			var k := kids[i]
			if k.can_bump():
				k.nudge(n * (1.0 - 2.0 * i), 0.8)
				_dream(k, ["you first...", "no, you..."][i], 1.6)

## Diving. If a kid is about to get it, time stretches so everybody can enjoy the moment.
func _dived() -> void:
	seen.dive = true
	Sfx.play("whoosh", -6)
	if held != "":  # nobody can dive with their arms full
		_drop(_empty(), santa.p + santa.ahead() * 0.5, 1.2, santa.ahead() * 5.6, 4.6)
	for k in kids:
		if k.doing == "cling":
			k.shaken(-santa.v.normalized())
			santa.drag = 1.0
			Sfx.play("pop", 0)
		elif k.dozing() and k.p.distance_to(santa.p) < 3.6 and (k.danger() > 0.8 or (k.goal and k.goal.heat > 0.4 and k.doing == "stand")) and santa.v.normalized().dot((k.p - santa.p).normalized()) > 0.4:
			_drama = 0.42
			_speak("NOOOOO!", 1.0)
			Sfx.play("nooo", 0)
			return
	Sfx.play("hup", -8, 0.1)

## Is he close enough to get in front?
func _reaches(k: Walker) -> bool:
	return santa.doing in ["walk", "dive", "belly"] and santa.p.distance_to(k.p) < (2.1 if santa.doing == "dive" else 1.45)

## A trap has gone off on somebody.
func struck(s: Snare, who: Node3D, d: Vector2) -> void:
	if who is Walker:
		var k := who as Walker
		if not k.dozing():
			k.tangle(s, d)
			fx.word(s.word, k.position + Vector3(0, 1.7, 0), Color.TRANSPARENT, 0.75)
			Sfx.play("bonk", -3)
			Sfx.play("waah", -8, 0.1, 1.5)
			return
		if not _reaches(k):
			_bonk(k, s, d)
			return
		_shoved = {trap = s, t = spent}
		var was := santa.p
		santa.p = room.push(k.p, Saver.R)
		santa.lag = santa.p - was
		santa.v = d * 2.0
		var side := d.orthogonal() * (1.0 if randf() < 0.5 else -1.0)
		k.p = room.push(k.p + side * 0.8 - d * 0.2, Walker.R)
		k.nudge(side - d * 0.3, 1.2)
	_hurt(s, d)

func _hurt(s: Snare, d: Vector2) -> void:
	var at := santa.position + Vector3(0, 1.0, 0)
	for k in kids:  # nobody holds on through that
		if k.doing == "cling":
			k.shaken(-d)
			santa.drag = 1.0
	if held != "":
		_drop(_empty(), santa.p, 1.1, Vector2(randf_range(-2.5, 2.5), randf_range(-1.5, 2.0)), 4.5)
	if _shoved.trap == s and spent - _shoved.t < 1.6:  # that one was meant for somebody else
		_shoved.trap = null
		note.saved += 1
		seen.save = true
	match s.kind:
		"glove":
			santa.fling(d * 10.5, 5.2)
			Sfx.play("punch", 1)
		"toast":
			if santa.ahead().dot(-d) > 0.55 and not santa.aloft():  # caught it, no harm done
				fx.word("NOM!", at + Vector3(0, 0.9, 0), Color("ffd24a"), 0.8)
				Sfx.play("yum", 0)
				fx.puff(at + Vector3(0, 0.5, 0), Color("c98d4e"), 10, 2.0, 0.2, 0.5, 5.0)
				santa.squash(-0.15)
				santa.brew = maxf(0.0, santa.brew - 0.25)
				return
			for id in ["toast", "toast2", "toast3"]:
				if santa.wear(id):
					break
			santa.fling(d * 3.4, 3.4)
			Sfx.play("bonk", 0)
		"train":
			(s as Snare.Rails).ride(santa)
			Sfx.play("bonk", 0)
		"marbles":
			santa.skid(santa.v if santa.v.length() > 1.0 else d)
			Sfx.play("whoa", -3)
	fx.word(s.word, at + Vector3(0, 1.1, 0), Color.TRANSPARENT, 1.0)
	fx.stars(at, 7, 5.0)
	_shake = 0.4
	_near = 1.0
	_snapshot({"glove": 5, "toast": 4, "train": 7, "marbles": 6}[s.kind], s.kind)
	_pain()

func _pain() -> void:
	note.hits += 1
	if state != "work":
		Sfx.play("ouch", 0)
		return
	Sfx.play("mmf", 2)
	_speak(["mmMMMF!", "nngh!", "mmf! mMF!"].pick_random(), 1.5)
	santa.brew = santa.brew + 0.25 if santa.brewing else 0.0
	santa.brewing = true

## Too late: the trap got one of them. A big soft bonk, and wide awake.
func _bonk(k: Walker, s: Snare, d: Vector2) -> void:
	k.tangle(s, d)
	k.to("bonked")
	note.why = s.kind
	note.who = k.who
	fx.word(s.word, k.position + Vector3(0, 1.9, 0), Color.TRANSPARENT, 1.0)
	fx.stars(k.position + Vector3(0, 1.2, 0), 7, 4.5)
	Sfx.play("bonk", 1)
	Sfx.play("squeak", -4)
	_shake = 0.35
	_near = 1.0
	wake()

# ---------------------------------------------------------------- keeping it in
func _hold(dt: float) -> void:
	if not santa.brewing:
		return
	if santa.able():
		santa.brew += dt / FULL
	_puffs -= dt
	if _puffs <= 0.0:
		_puffs = lerpf(0.5, 0.2, santa.brew)
		Sfx.play("kettle", lerpf(-17.0, -5.0, santa.brew), 0.0, 0.75 + santa.brew * 0.75)
		for e: Vector3 in santa.ears():
			fx.puff(e, Color(1, 1, 1, 0.8), 4, 1.8 + santa.brew * 1.6, 0.28 + 0.2 * santa.brew, 0.55, -1.0)
	if santa.able() and santa.p.distance_to(Parlour.WINDOW) < 0.85:
		seen.window = true
		if held != "":
			_put_down()
		santa.to("scene")
		_go("scream")
	elif santa.brew >= 1.0 and santa.able():
		note.why = "burst"
		santa.to("scene")
		_go("burst")

func _scene_scream(dt: float) -> void:
	var long := 2.75 if note.screams == 0 else 2.3
	if _cue(0.0):
		Sfx.play("creak", -4)
	if clock < 0.32:
		santa.p = santa.p.move_toward(Parlour.WINDOW + Vector2(0, -0.1), dt * 4.0)
		santa.face(Vector2.UP, 0.3)
		santa.v = Vector2.ZERO
		santa._place()
	if _cue(0.32):
		Sfx.music("")
		Sfx.bed(0.5, 0.0, 0.0)
		room.hide()
		stage.hide()
		outside.come(note.screams)
	if _cue(0.62):
		Sfx.play("whoosh", -4)
		outside.lean_out()
	if _cue(0.86):
		Sfx.play("scream", 3, 0.03)
		fx.comics.clear()
		fx.word("AAAARGH!", outside.word_at(), Color("ffd24a"), 1.75)
		_shake = 0.7
		outside.yelling = 1.0
	if _cue(1.4):
		outside.wake_up(note.screams)
	if _cue(1.62):
		fx.say(NEIGHBOURS[_said % NEIGHBOURS.size()], outside.neighbour_at(), "say", 1.3)
	if clock > long:
		note.screams += 1
		_said += 1
		outside.away()
		room.show()
		stage.show()
		_cut = true
		santa.brewing = false
		santa.brew = 0.0
		santa.put(Parlour.WINDOW + Vector2(0, 0.1))
		santa.turn = 0.0
		santa.squash(-0.2)
		fx.comics.clear()
		_speak(PHEW[(note.screams - 1) % PHEW.size()], 1.6)
		Sfx.music("house", 1.0)
		Sfx.bed(0.05, 0.5, 0.4)
		state = "work"

func _scene_burst(dt: float) -> void:
	santa.v = Vector2.ZERO
	if _cue(0.0):
		santa.turn = 0.0
		Sfx.music("")
	santa.yell = clampf((clock - 0.25) * 7.0, 0.0, 1.0) * smoothstep(1.5, 1.2, clock)
	if _cue(0.25):
		Sfx.play("scream", 4, 0.03)
		fx.word("AAAARGH!", santa.position + Vector3(0, 2.6, 0), Color("ffd24a"), 1.7)
		_shake = 0.9
		_near = 1.0
		_snapshot(8, "burst")
	santa.go(dt, Vector2.ZERO, false)
	if clock > 1.35:
		santa.yell = 0.0
		santa.brewing = false
		santa.brew = 0.0
		santa.to("walk")
		state = "work"
		wake()

# ---------------------------------------------------------------- they are awake
func wake() -> void:
	if state != "work":
		return
	_go("chase")
	santa.brewing = false
	santa.brew = 0.0
	for k in kids:
		if k.doing == "cuddle" and k._teddy:
			k._teddy.queue_free()
		if k.doing != "bonked":
			k.to("wake")
	kids.sort_custom(func(a, b): return a.p.distance_to(santa.p) < b.p.distance_to(santa.p))
	kids[0]._side = 1.0  # one runs after him, and the other minds the chimney
	kids[1]._side = -1.0
	Sfx.play("gasp", 0)
	Sfx.music("escape", 1.0)

func shout(k: Walker) -> void:
	fx.say(AWAKE.pick_random(), Vector3(0, 1.8, 0), "say", 1.3, k)
	Sfx.play("cheer", -6)

func grabbed(k: Walker) -> void:
	if state != "chase":
		return
	if kids.any(func(o): return o != k and o.doing == "cling"):
		caught()
		return
	k.cling_on()
	santa.drag = 0.42
	Sfx.play("giggle", -2)
	if held != "":
		_drop(_empty(), santa.p, 1.1, Vector2(randf_range(-2.0, 2.0), 1.5), 3.5)
	_speak("let GO!", 1.4)

func rearmed(k: Walker, _s: Snare) -> void:
	_dream(k, FIXED.pick_random(), 1.8)

func caught() -> void:
	if state != "chase":
		return
	_go("caught")
	santa.to("scene")
	santa.brewing = false
	santa.v = Vector2.ZERO
	_shake = 0.4
	Sfx.music("")
	Sfx.play("caught", 2)

func leave() -> void:
	var ran := state == "chase"
	if held != "":
		_put_down()
	for k in kids:
		if k.doing == "cling":
			k.shaken(Vector2.DOWN)
	santa.drag = 1.0
	santa.to("scene")
	santa.v = Vector2.ZERO
	note.kind = "fled" if ran else "clean"
	_go("leave")

func _scene_land(_dt: float) -> void:
	if _cue(0.1):
		Sfx.play("fall", -9, 0.0, 1.3)
	if _cue(0.35):
		fx.puff(Vector3(UP.x, 0.5, UP.y + 0.4), Color(0.12, 0.1, 0.1, 0.8), 10, 1.4, 0.6, 0.8, 1.0)
	if clock > 0.55 and clock < 0.8:
		santa.show()
		santa.pose = "squeeze"
		santa.p = UP
		santa.up = 1.1 * (1.0 - pow((clock - 0.55) / 0.25, 2.0))
	if _cue(0.8):
		santa.up = 0.0
		santa.pose = ""
		santa.squash(-0.42)
		Sfx.play("land", 2)
		Sfx.play("poof", -2)
		fx.puff(Vector3(UP.x, 0.5, UP.y + 0.5), Color(0.12, 0.1, 0.1, 0.9), 26, 4.0, 0.9, 1.0, 0.5)
		_shake = 0.25
		var news: String = NEWS[mini(level, NEWS.size()) - 1]
		say(news % level if news.contains("%d") else news)
	if clock > 0.95:
		var k := minf(1.0, (clock - 0.95) / 0.35)
		santa.p = UP.lerp(Parlour.HEARTH, k)
		santa.up = 0.5 * sin(k * PI)
	santa._place()
	if clock > 1.35:
		santa.put(Parlour.HEARTH)
		_go("work")
		_mumble = 3.0

func _scene_leave(_dt: float) -> void:
	var k := clampf(clock / 0.3, 0.0, 1.0)
	if _cue(0.0):
		Sfx.play("hup", -4)
	santa.turn = lerp_angle(santa.turn, 0.0, 0.2)
	if clock < 0.3:
		santa.p = santa.p.lerp(UP, k * 0.3)
		santa.up = 0.4 * sin(k * PI)
	else:
		santa.p = UP
		if _cue(0.3):
			santa.pose = "squeeze"
			Sfx.play("squeeze", -2)
		santa.up = pow(maxf(0.0, clock - 0.55) / 0.2, 2.0) * 0.9
		if _cue(0.58):
			Sfx.play("rise", -4)
			Sfx.play("pop", 0)
			fx.puff(Vector3(UP.x, 0.7, UP.y + 0.5), Color(0.12, 0.1, 0.1, 0.9), 24, 4.0, 0.9, 1.0, 0.5)
		if clock > 0.63:  # gone, in a cloud of soot
			santa.hide()
	santa._place()
	for q in kids:
		if not q.dozing():
			q.think(_dt)
	if clock > 1.5:
		if note.kind == "clean":
			best = maxi(best, level)
			Sfx.play("hoho", 0)
		_finish()

func _scene_caught(dt: float) -> void:
	if _cue(0.05):
		santa.wear("lights_wrap")
		santa.pose = "tied"
		fx.puff(santa.position + Vector3(0, 1.0, 0.4), Color.WHITE, 22, 3.4, 0.9, 0.7)
		Sfx.play("squeak", -2)
	santa.turn = lerp_angle(santa.turn, 0.0, 0.2)
	santa.up = 0.0
	santa._place()
	for i in 2:
		var k := kids[i]
		k.high = 0.0
		if k.doing != "smug":
			k.to("smug")
		var want := santa.p + Vector2(-0.95 if i == 0 else 0.95, 0.12)
		k.p = k.p.lerp(want, 1.0 - exp(-9.0 * dt))
		k.way = Vector2.DOWN
		k._place()
	if _cue(0.4):
		Sfx.play("cheer", 0)
	if clock > 1.25:
		note.kind = "caught"
		_finish()

func _finish() -> void:
	result = note.duplicate()
	result.merge({level = level, placed = placed, total = spots.size(), time = spent, photo = _photo})
	Sfx.music("" if note.kind == "caught" else "menu")
	Sfx.bed(0.05, 0.4, 0.2)
	_go("over")
	hud.finish(result)

# ---------------------------------------------------------------- looks
func looks(dt: float) -> void:
	_t += dt
	head_t += dt
	var alive := dt * (_slow if state != "scream" else 1.0)
	fx.step(dt)
	if state == "scream" and clock > 0.32:
		outside.looks(dt)
		_camera(dt)
		hud.sync(dt)
		return
	santa.animate(alive)
	for k in kids:
		k.looks(alive)
	for s in snares:
		s.looks(alive)
	room.looks(dt, santa.position)
	for e in loose:
		(e.node as Node3D).position = Vector3(e.p.x, e.up, e.p.y)
		(e.node as Node3D).rotation = Vector3(e.tip, e.turn, 0)
	_glow(dt)
	for i in kids.size():
		_dot(_dots[i], kids[i], dt)
	_camera(dt)
	hud.sync(dt)

func _glow(dt: float) -> void:
	var gift := held != "" and held != "teddy"
	var want := {}
	for q in spots:
		var near: bool = gift and not q.done and q.at.distance_to(santa.p) < 2.4
		q.lit = move_toward(q.lit, 0.0 if q.done else (1.0 if gift else 0.5), dt * 3.0)
		((q.mark as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("lit", q.lit)
		(q.mark as Node3D).visible = q.lit > 0.01
		(q.light as OmniLight3D).light_energy = 0.35 + 0.75 * q.lit if not q.done else 0.35
		if near and (want.is_empty() or q.at.distance_to(santa.p) < want.at.distance_to(santa.p)):
			want = q
		if q.done and q.age < 1.0:
			q.age = minf(1.0, q.age + dt * 1.6)
			var a: float = q.age
			(q.model as Node3D).position.y = absf(cos(a * PI * 2.5)) * (1.0 - a) * 0.5
	if _ghost and _ghost_of != held:
		_ghost.queue_free()
		_ghost = null
	if gift and _ghost == null:
		_ghost = _model(held)
		_ghost_of = held
		for mi: MeshInstance3D in _ghost.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = _glass()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(_ghost)
	if _ghost:
		_ghost.visible = not want.is_empty()
		if _ghost.visible:
			_ghost.position = Vector3(want.at.x, 0.06 + 0.03 * sin(_t * 3.0), want.at.y)

static var _glass_m: ShaderMaterial
func _glass() -> ShaderMaterial:
	if _glass_m == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_always, shadows_disabled;\nvoid fragment() { float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6); ALBEDO = vec3(1.0, 0.86, 0.6); ALPHA = 0.10 + 0.55 * f; }"
		_glass_m = ShaderMaterial.new()
		_glass_m.shader = sh
	return _glass_m

## The dotted path a sleepwalker is about to take, and a ring where it ends.
func _trail() -> Dictionary:
	var ball := SphereMesh.new()
	ball.radius = 0.1
	ball.height = 0.03
	ball.radial_segments = 18
	ball.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ball
	mm.instance_count = 30
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-2, -1, -5), Vector3(16, 4, 12))
	add_child(mi)
	var ring := Trap.chalk(0.52)
	add_child(ring)
	return {dots = mm, node = mi, ink = m, ring = ring, a = 0.0}

func _dot(d: Dictionary, k: Walker, dt: float) -> void:
	var on := k.doing in ["walk", "stand"] and k.goal != null and state == "work"
	d.a = move_toward(d.a, 1.0 if on else 0.0, dt * 5.0)
	(d.node as Node3D).visible = d.a > 0.01
	(d.ring as Node3D).visible = d.a > 0.01 and on
	if not on:
		(d.ink as StandardMaterial3D).albedo_color.a = d.a
		return
	var hot := smoothstep(0.35, 0.9, k.danger())
	var c := Color(1.0, 0.9, 0.66).lerp(Color(1.0, 0.24, 0.14), hot)
	if k.goal.off:
		c = Color(0.62, 0.86, 1.0)
	(d.ink as StandardMaterial3D).albedo_color = Color(c * (1.15 + 0.35 * hot * sin(_t * 14.0)), d.a * 0.95)
	var end: Vector2 = k.path[-1] if not k.path.is_empty() else k.p
	(d.ring as Node3D).position = Vector3(end.x, 0.06, end.y)
	((d.ring as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("near", k.danger())
	((d.ring as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("colour", c)
	var mm: MultiMesh = d.dots
	var i := 0
	var a := k.p
	var skip := 0.62 - fposmod(_t * 0.55, 0.42)
	for q in k.path:
		var far := a.distance_to(q)
		while skip < far and i < mm.instance_count:
			var p := a.lerp(q, skip / far)
			var size := 1.0 if p.distance_to(end) > 0.5 else 0.0
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(p.x, 0.065, p.y)))
			i += 1
			skip += 0.42
		skip -= far
		a = q
	while i < mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		i += 1

func _camera(dt: float) -> void:
	_shake = maxf(0.0, _shake - dt * 1.6)
	_near = maxf(0.0, _near - dt * 1.1)
	var jolt := Vector3(sin(_t * 61.0), cos(_t * 53.0), 0) * _shake * _shake * (0.55 if Settings.shake else 0.0)
	if state == "scream" and clock > 0.32:
		_cam.fov = 34.0
		_cam.transform = outside.view()
		_cam.position += jolt * 0.6
		return
	var v := get_viewport().get_visible_rect().size
	var wide := maxf(1.0, 1.68 / (v.x / v.y))
	var close := 0.0
	if state in ["caught", "over"] and note.get("kind", "caught") == "caught":
		close = 1.0
	_look = _look.lerp(santa.p, 1.0 - exp(-(6.0 if close > 0.0 else 2.4) * dt))
	var at := Vector3(6.05 + (_look.x - 6.0) * 0.13, 10.9, 14.1 + (_look.y - 1.0) * 0.1)
	var tilt := -38.5
	if close > 0.0:
		at = Vector3(_look.x, 3.1, _look.y + 6.0)
		tilt = -20.0
	var k := 1.0 - exp(-(5.0 if close > 0.0 else 9.0) * dt)
	if _cut:
		k = 1.0
		_look = santa.p
		at.x = 6.05 + (_look.x - 6.0) * 0.13
	_cut = false
	_cam.position = _cam.position.lerp(at, k) + jolt
	_cam.rotation_degrees = Vector3(lerpf(_cam.rotation_degrees.x, tilt, k), -(_look.x - 6.0) * 0.28 * (1.0 - close), 0)
	_cam.fov = lerpf(_cam.fov, (34.0 - 2.6 * smoothstep(0.0, 1.0, _near) - 5.0 * float(_drama > 0.0)) * wide, 1.0 - exp(-10.0 * dt))

## One extra picture of the scene for the end, taken at the silliest moment so far.
func _snapshot(score: int, id: String) -> void:
	if score <= _photo_score or DisplayServer.get_name() == "headless":
		return
	_photo_score = score
	note.worst = id
	if _photo_vp == null:
		_photo_vp = SubViewport.new()
		_photo_vp.size = Vector2i(960, 540)
		_photo_vp.msaa_3d = Viewport.MSAA_4X
		_photo_vp.positional_shadow_atlas_size = 2048
		_photo_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_photo_vp)
		var c := Camera3D.new()
		c.fov = 34.0
		c.cull_mask = 0xFFFFF & ~Fx.SPARKLE
		_photo_vp.add_child(c)
		c.make_current()
	await get_tree().create_timer(0.14).timeout
	var cam := _photo_vp.get_child(0) as Camera3D
	cam.position = santa.position + Vector3(0, 3.1, 5.6)
	cam.rotation_degrees.x = -22.0
	_photo_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_photo = _photo_vp.get_texture().get_image()
