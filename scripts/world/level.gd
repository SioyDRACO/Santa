class_name Level
extends Node3D
## One delivery, from the sleigh to the getaway. step() runs without rendering so tests can play it.

signal finished(result: Dictionary)

const HOUSE_X := 24.0
const CHIMNEY := HOUSE_X + 1.6
const PENGUIN := 21.4
const COOKIES := 4
const FAR := -2.0  # how far back the second flight of stairs is
const DOZEN := 10  # candy canes that are worth a cookie
const SNAP := 38.0  # pixels: how near the edge of something the mouse has to be for a throw to find it
const CANDY_OUT := [[20.3, 2.4], [21.1, 3.0], [21.4, 4.6], [21.6, 6.2], [21.9, 7.8], [22.4, 9.4], [23.1, 10.8]]
## Quiet things heard now and then between the music, and how loud.
const FAR_OFF := {
	out = [["owl", -17.0], ["church", -16.0], ["gust", -16.0], ["sleigh", -27.0]],
	home = [["creak", -23.0], ["snore", -22.0], ["gust", -20.0], ["owl", -25.0]],
}
const JUMP_KEYS := [KEY_SPACE, KEY_W, KEY_UP]
const PAD := {using = JOY_BUTTON_X, next = JOY_BUTTON_RIGHT_SHOULDER, last = JOY_BUTTON_LEFT_SHOULDER}

var santa: Santa
var hands: Hands
var street: Street
var house: House
var fx: Fx
var hud: Hud
var thief: Trap.Thief
var space_out := Space2.new()
var space_in := Space2.new()
var traps_in: Array[Trap] = []
var traps_out: Array[Trap] = []
var drifts: Array[Vector2] = []
var inside := false
var angry := false
var state := "street"  # street, down, deliver, escape, up, caught, over
var clock := 0.0
var cookies := COOKIES
var delivered := 0
var total := 0
var candy := 0
var candy_total := 0
var hits := {}
var cause := ""
var escape_left := 0.0
var escape_all := 1.0
var run_time := 0.0
var fixed_n := 0
var ask := {}  # a scene is waiting for the jump button: {text, left, all, t}
var ctl := {x = 0.0, jump = false, hold = false, down = false, aim = Vector3.ZERO, firing = false, using = false, swap = 0}
var auto := Callable()  # tests steer with this
var fast := 1.0
var pad := false  # the last thing touched was a gamepad
var mouse := Vector2.ZERO
var lock := false  # the aim has found something worth hitting
var lock_at := Vector3.ZERO
var again := false  # not the first try
var _spots: Array[Dictionary] = []
var _candies: Array[Dictionary] = []
var _snack: Node3D
var _pet_wait := 0.0
var _penguin: Node3D
var _penguin_squash := 0.0
var _penguin_v := 0.0
var _spell: MeshInstance3D
var _sleigh: Node3D
var _deer: Array[Node3D] = []
var _cam: Camera3D
var _cam_at := Vector3(2, 3, 16)
var _look := 0.0
var _shake := 0.0
var _freeze := 0.0
var _cued := {}
var _t := 0.0
var _dt := 0.0
var _hold_was := false
var _armed := false  # the throw button has been let go since the last menu
var _wheel := 0
var _quick := {jump = false, using = false, firing = false}  # taps too short for a slow frame to notice
var _talk := 4.0
var _hugs := {}
var _alarm := 0.0
var _streak := 0.0
var _streak_n := 0
var _glass_t := 0.0
var _glass_n := 0
var _glass_from := Vector3.ZERO
var _glass_light: OmniLight3D
var _quip := {}
var _photo: Image
var _photo_score := 0
var _photo_due := {}
var _photo_vp: SubViewport
var worst := "none"
var _indoor := 0.0
var _hush := 5.0  # until the next far-off sound
var _heard := ""
var _forward := false
var _flight := "low"  # which way round the stairs he is going: low, land_up, high, land_down
var _far: Dictionary
var _ghosts := {}
static var packed := COOKIES  # one more for every failed try, until he makes it
var _full := COOKIES

## retry starts him by the penguin with his hat on, so trying again is quick.
func build(retry := false) -> void:
	again = retry
	mouse = get_viewport().get_mouse_position()
	_full = packed
	cookies = packed
	hud = Hud.new()
	add_child(hud)
	fx = Fx.new()
	add_child(fx)
	santa = Santa.new()
	add_child(santa)
	hands = Hands.new()
	hands.lv = self
	add_child(hands)
	hands.fill_sack()
	house = House.new()
	house.position.x = HOUSE_X
	add_child(house)
	var def: Dictionary = Houses.MIA
	house.build(def)
	street = Street.new()
	add_child(street)
	street.build(space_out, HOUSE_X, house.width)
	_collision(def)
	_things(def)
	santa.space = space_out
	santa.lane = Street.LANE
	santa.place(Vector2(18.6 if retry else 2.4, 0.0))
	if retry:
		thief.tame()
	santa.jumped.connect(func(): Sfx.play("hup", -9, 0.12))
	santa.landed.connect(_on_landed)
	santa.bounced.connect(_on_bounced)
	santa.head_bumped.connect(func():
		Sfx.play("bonk", -6)
		fx.stars(_santa_mid(0.7), 3, 3.0))
	santa.popped.connect(func():
		Sfx.play("pop", 2)
		fx.word("POP!", _santa_mid(1.7), Color("ffffff"), 0.8))
	santa.stepped.connect(func():
		if inside:
			Sfx.play("step", -17, 0.15)
		elif santa.ground.get("kind", "") == "snow":
			Sfx.play("step_snow", -13, 0.15)
			street.footprint(santa.at.x, santa.lane, santa.facing)
		else:
			Sfx.play("step_snow", -15, 0.15))
	_cam = Camera3D.new()
	_cam.fov = 34.0
	_cam.far = 220.0
	add_child(_cam)
	_cam.make_current()
	_glass_light = OmniLight3D.new()
	_glass_light.position = Vector3(0.7, 0.9, -1.0)
	_glass_light.light_color = Color("ffe6c4")
	_glass_light.light_energy = 1.5
	_glass_light.omni_range = 6.0
	_glass_light.hide()
	_cam.add_child(_glass_light)
	var attrs := CameraAttributesPractical.new()
	_forward = RenderingServer.get_current_rendering_method() == "forward_plus"
	attrs.dof_blur_far_enabled = _forward
	attrs.dof_blur_far_distance = 24.0
	attrs.dof_blur_far_transition = 14.0
	attrs.dof_blur_amount = 0.06
	_cam.attributes = attrs
	Sfx.music("street")
	Sfx.bed(0.3, 0.0, 0.0)
	hud.setup(self)
	_go("street")
	_cam_at = Vector3(santa.at.x + 1.0, 3.8, 17)
	_place_camera(0.0, true)

func _collision(def: Dictionary) -> void:
	var w := house.width
	var x := HOUSE_X
	var y := 2.0 * Houses.FLOOR
	space_out.ledge(x - 0.8, y, x + w * 0.5, House.roof_y(w * 0.5, w), {kind = "roof"})
	space_out.ledge(x + w * 0.5, House.roof_y(w * 0.5, w), x + w + 0.8, y, {kind = "roof"})
	space_out.wall(CHIMNEY - 0.68, y, CHIMNEY + 0.68, house.chimney_top())
	space_out.ledge(PENGUIN - 0.75, 1.6, PENGUIN + 0.75, 1.6, {bounce = 27.2, kind = "penguin"})
	space_in.ledge(x, 0.0, x + w, 0.0, {kind = "floor"})
	var q: Dictionary = def.stairs
	space_in.wall(x, Houses.FLOOR - 0.25, x + q.top, Houses.FLOOR)
	space_in.wall(x, y - 0.2, x + w, y)
	space_in.wall(x - 1.0, -1.0, x, y + 1.0)
	space_in.wall(x + w, -1.0, x + w + 1.0, y + 1.0)
	space_in.wall(x + q.turn, -0.5, x + w, q.mid)
	# The landing comes first, so it wins where the flights meet it.
	space_in.ledge(x + q.turn, q.mid, x + w, q.mid, {kind = "landing"})
	space_in.ledge(x + q.foot, 0.0, x + q.turn, q.mid, {kind = "stairs"})
	_far = space_in.ledge(x + q.top, Houses.FLOOR, x + q.turn, q.mid, {kind = "stairs_far", off = true})
	for b: Dictionary in def.bounces:
		space_in.ledge(x + b.x0, b.y, x + b.x1, b.y, {bounce = b.power, kind = b.kind})

func _things(def: Dictionary) -> void:
	for d: Dictionary in def.traps:
		var tr := Trap.make(d, self, HOUSE_X)
		tr.top_level = true
		house.inside.add_child(tr)
		traps_in.append(tr)
	thief = Trap.make({kind = "snowman", x = 10.1, y = 0.0}, self, 0.0)
	add_child(thief)
	traps_out.append(thief)
	_penguin = House.put(self, "penguin", Vector3(PENGUIN, 0, 1.3), -12)
	total = def.spots.size()
	var wants := Hands.GIFTS.duplicate()
	wants.shuffle()  # every try is a new letter
	for i in total:
		_spot(def.spots[i], wants[i])
	for c: Array in CANDY_OUT:
		_candy(Vector2(c[0], c[1]), false)
	for c: Array in def.candy:
		_candy(Vector2(HOUSE_X + c[0], c[1]), true)
	candy_total = _candies.size()
	for t: Array in def.toys:
		var e := hands.add_loose(t[0], Vector2(HOUSE_X + t[1], t[2]))
		e.rest = true
		e.t = 9.0
	for q: Array in def.drifts:
		drifts.append(Vector2(HOUSE_X + q[0], q[1]))
		House.put(house.inside, "mound", Vector3(q[0], q[1] - 0.05, -1.75), 20, 0.62)
	_snack = House.put(house.inside, "milk_cookies", Vector3(def.cookies[0] - 0.05, def.cookies[1], def.cookies[2] + 0.1), 0, 1.15)
	_spell = MeshInstance3D.new()
	var pm := QuadMesh.new()
	pm.size = Vector2(26, 26)
	_spell.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://scripts/world/spell.gdshader")
	_spell.material_override = sm
	_spell.hide()
	add_child(_spell)
	_sleigh = Node3D.new()
	House.put(_sleigh, "sleigh", Vector3.ZERO, 0, 1.25)
	for i in 2:
		_deer.append(House.put(_sleigh, "reindeer", Vector3(2.75 + i * 1.5, 0, -0.3 + 0.35 * i), 84, 0.95))
	var lamp := OmniLight3D.new()  # the lantern, so his reindeer show up against the night
	lamp.position = Vector3(2.7, 2.0, 1.7)
	lamp.light_color = Color("ffb870")
	lamp.light_energy = 1.7
	lamp.omni_range = 5.5
	_sleigh.add_child(lamp)
	_sleigh.position = Vector3(-1.6, 0, 0.6)
	add_child(_sleigh)

## A circle on the floor, a letter to go with it, and one kid who knows exactly what they asked for.
func _spot(s: Dictionary, want: String) -> void:
	var n := Node3D.new()
	n.position = Vector3(HOUSE_X + s.x, s.y, s.z)
	n.top_level = true
	house.inside.add_child(n)
	var mark := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * 2.1
	mark.mesh = q
	mark.position.y = 0.075  # clear of the rugs
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/world/spot.gdshader")
	mark.material_override = m
	n.add_child(mark)
	var l := OmniLight3D.new()
	l.light_color = Color("ffcf86")
	l.light_energy = 0.35
	l.omni_range = 2.4
	l.position.y = 0.7
	n.add_child(l)
	var wish := Wish.new().setup_wish(s.who, want)
	var page := Node3D.new()
	page.position = Vector3(s.letter[0], s.letter[1], s.letter[2])
	page.rotation.z = -0.045
	house.inside.add_child(page)
	if s.stand:  # a little easel
		var wood := Mats.textured("wood", Color("a9713f"), 0.6)
		for d in [-1.0, 1.0]:
			var leg := House.slab(page, Vector3(-0.03, -0.72, -0.03), Vector3(0.03, 0.66, 0.03), wood)
			leg.position = Vector3(d * 0.3, -0.53, -0.09)
			leg.rotation.z = d * 0.1
		House.slab(page, Vector3(-0.46, -0.57, -0.06), Vector3(0.46, -0.51, 0.05), wood)
	if DisplayServer.get_name() != "headless":
		var sheet := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.84, 1.04)
		sheet.mesh = qm
		sheet.material_override = Mats.lit_paper(wish.texture(self))
		page.add_child(sheet)
		var pin := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.035
		pm.height = 0.07
		pin.mesh = pm
		pin.material_override = Mats.plain(Color("b3222c"), 0.25)
		pin.position = Vector3(0, 0.47, 0.02)
		page.add_child(pin)
	else:
		page.add_child(wish)
	_spots.append({who = s.who, want = want, at = Vector2(HOUSE_X + s.x, s.y), node = n, mark = mark, light = l, wish = wish, page = page, done = false, busy = false, lit = 0.4, age = 0.0, model = null})

func _candy(at: Vector2, indoors: bool) -> void:
	var n := Mats.model("candycane")
	n.scale = Vector3.ONE * 0.42
	n.position = Vector3(at.x, at.y, 0.0 if indoors else (Street.LANE if at.y < 5.0 else 0.3))
	if indoors:
		n.top_level = true
		house.inside.add_child(n)
	else:
		add_child(n)
	_candies.append({at = at, node = n, indoors = indoors})

# ---------------------------------------------------------------- running
func _process(delta: float) -> void:
	_read_controls()
	var left := minf(delta, 0.1) * fast
	while left > 0.0001:
		var d := minf(left, 1.0 / 60.0)
		step(d)
		ctl.jump = false
		ctl.swap = 0
		left -= d
	looks(delta)

func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_armed = false
		_hold_was = true
		_wheel = 0
		_quick = {jump = false, using = false, firing = false}

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		mouse = e.position
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_quick.firing = true
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_wheel = -1
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_wheel = 1
	elif e is InputEventKey and e.pressed and not e.echo:
		pad = false
		if e.physical_keycode == KEY_Q:
			_wheel = 1
		elif e.physical_keycode == KEY_E:
			_quick.using = true
		elif e.physical_keycode in JUMP_KEYS:
			_quick.jump = true
	elif e is InputEventMouseMotion:
		pad = false
	elif e is InputEventJoypadButton and e.pressed:
		pad = true
		if e.button_index == PAD.next:
			_wheel = 1
		elif e.button_index == PAD.using:
			_quick.using = true
		elif e.button_index == JOY_BUTTON_A:
			_quick.jump = true
		elif e.button_index == PAD.last:
			_wheel = -1
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.4:
		pad = true

func _any(keys: Array) -> bool:
	return keys.any(func(k): return Input.is_physical_key_pressed(k))

func _read_controls() -> void:
	if auto.is_valid():
		ctl = auto.call(self)
		return
	var x := float(_any([KEY_D, KEY_RIGHT])) - float(_any([KEY_A, KEY_LEFT]))
	var stick := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(stick) > 0.3:
		x = stick
	if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
		x = 1.0
	elif Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
		x = -1.0
	var hold := _any(JUMP_KEYS) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	ctl.x = x
	ctl.hold = hold
	ctl.jump = _quick.jump or (hold and not _hold_was)
	ctl.down = _any([KEY_S, KEY_DOWN])
	_hold_was = hold
	var press := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4
	if not press:
		_armed = true
	ctl.firing = (press or _quick.firing) and _armed
	ctl.using = _quick.using or Input.is_physical_key_pressed(KEY_E) or Input.is_joy_button_pressed(0, PAD.using)
	_quick = {jump = false, using = false, firing = false}
	ctl.swap = _wheel
	_wheel = 0
	ctl.aim = _pad_aim() if pad else _mouse_aim()

## Where the mouse is pointing. Close to something worth hitting, it finds the target, moving or not.
func _mouse_aim() -> Vector3:
	var m := mouse
	var near := SNAP
	var found := {}
	for q: Dictionary in targets():
		if not _cam.is_position_behind(q.at):
			var c := _cam.unproject_position(q.at)
			var d := c.distance_to(m) - _cam.unproject_position(q.at + Vector3(0, q.r, 0)).distance_to(c)  # big things are easier to point at
			if d < near:
				near = d
				found = q
	lock = not found.is_empty()
	if lock:
		lock_at = found.at
		return _lead(found)
	var o := _cam.project_ray_origin(m)
	var n := _cam.project_ray_normal(m)
	return o + n * ((santa.lane + 0.4 - o.z) / minf(-0.01, n.z))

## The right stick points; left alone, it picks whatever is in front of him.
func _pad_aim() -> Vector3:
	var s := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	var from := hands.hand()
	var best := {}
	var low := INF
	for q: Dictionary in targets():
		var d := Vector2(q.at.x - from.x, q.at.y - from.y)
		var off: float = absf(d.angle_to(s)) if s.length() > 0.35 else (0.0 if d.x * santa.facing > 0.0 else 9.0)
		var score := d.length() + off * 14.0
		if d.length() < 11.0 and off < 0.35 and score < low:
			low = score
			best = q
	lock = not best.is_empty()
	if lock:
		lock_at = best.at
		return _lead(best)
	return from + (Vector3(s.x, s.y, 0).normalized() * 7.0 if s.length() > 0.35 else Vector3(santa.facing * 6.0, -0.4, 0))

func _lead(q: Dictionary) -> Vector3:
	var far := Vector2(q.at.x - santa.at.x, q.at.y - santa.at.y - 1.3).length()
	var fly := clampf(far / (10.0 if hands.held != "" else 17.0), 0.14, 0.75)
	if q.has("soon"):  # it knows where it is going
		return q.soon.call(fly)
	return q.at + (q.get("v", Vector3.ZERO) as Vector3) * fly

## Everything a throw could hit from here.
func targets() -> Array:
	var out := []
	for tr in (traps_in if inside else traps_out):
		out.append_array(tr.aims())
	if inside:
		for k in house.kids:
			var up := 0.85 if k.mood in ["sleepwalk", "munch"] else 0.4
			out.append({id = k, at = k.global_position + Vector3(0, up, 0.1), r = 0.5, v = Vector3(k.face * 1.7 if k.mood == "sleepwalk" else 0.0, 0, 0), hit = _kid_hit.bind(k)})
		for c in house.clocks:
			out.append({id = c, at = c.global_position + Vector3(0, 0.1, 0.2), r = 0.4, v = Vector3.ZERO, hit = _clock_hit.bind(c)})
	return out

func _kid_hit(what: String, k: Kid) -> void:
	if _hugs.has(k) and k.mood in ["sleepwalk", "munch"]:
		if what == "teddy":
			hands.use_up("teddy", Vector2(k.global_position.x, k.position.y))
			tuck_in(k)
		elif what == "snow":
			if k.mood != "munch":
				fx.say("mmm... snow cone...", Vector3(0, 1.5, 0.4), "dream", 2.0, k)
			k.set_mood("munch")
			_hugs[k].wait = 3.2
	elif k.mood == "asleep":
		fx.say(Houses.SNOWED.pick_random(), Vector3(0, 1.1, 0.4), "dream", 1.9, k)

func _clock_hit(_what: String, c: Node3D) -> void:
	Sfx.play("cuckoo", -4)
	fx.word("CUCKOO!", c.global_position + Vector3(0, 0.8, 0.6), Color("8fe3ff"), 0.6)

func _go(s: String) -> void:
	state = s
	clock = 0.0
	_cued.clear()
	ask = {}
	fast = 1.0

## True once, when the current scene's clock passes t.
func _cue(t: float) -> bool:
	if clock >= t and not _cued.has(t):
		_cued[t] = true
		return true
	return false

## Holds a scene at t until the player has pressed jump enough times, or clearly is not going to.
func _until(t: float, presses: int, text: String, limit: float, each: Callable) -> bool:
	var id := "ask%.2f" % t
	if clock < t or _cued.has(id):
		return false
	if ask.is_empty():
		ask = {text = text, left = presses, all = presses, t = 0.0}
	clock = t
	ask.t += _dt / maxf(0.01, fast)
	if ctl.jump:
		ask.left -= 1
		each.call(ask.all - ask.left)
	if ask.left <= 0 or ask.t > limit:
		_cued[id] = true
		ask = {}
	return not ask.is_empty()

func step(dt: float) -> void:
	_t += dt
	_dt = dt
	if _freeze > 0.0:
		_freeze -= dt
		return
	clock += dt
	if state in ["street", "deliver", "escape"]:
		run_time += dt
	match state:
		"street":
			_play(dt)
			_lane()
			if santa.mode == "play" and absf(santa.at.x - CHIMNEY) < 0.6 and santa.vel.y <= 0.0 and santa.at.y < house.chimney_top() + 0.1 and santa.at.y > house.chimney_top() - 0.8:
				_go("down")
		"down":
			_scene_down(dt)
		"deliver":
			_play(dt)
			_stairs(dt)
		"escape":
			_play(dt)
			_stairs(dt)
			_escape(dt)
		"up":
			_scene_up(dt)
		"caught":
			_scene_caught()
	house.step(dt, santa.position, angry)
	fx.step(dt)

func _play(dt: float) -> void:
	var c := hands.step(dt, ctl)
	santa.aim_up = 1.0 if hands.aiming else 0.0
	santa.step(dt, c)
	for tr in (traps_in if inside else traps_out):
		tr.step(dt)
	_pet_wait -= dt
	_streak -= dt
	for q: Dictionary in _candies.duplicate():
		if q.indoors == inside and absf(santa.at.x - q.at.x) < 0.65 and absf(santa.at.y + 0.7 - q.at.y) < 0.95:
			_candies.erase(q)
			candy += 1
			_streak_n = _streak_n + 1 if _streak > 0.0 else 0
			_streak = 0.8
			Sfx.play("pop", -9, 0.0, minf(2.2, 0.9 + _streak_n * 0.09))
			fx.puff((q.node as Node3D).position, Color("ffe7a8"), 6, 1.8, 0.22, 0.4, 0.0)
			(q.node as Node3D).queue_free()
			if candy % DOZEN == 0 and cookies < _full:
				_cookie("a cookie for ten canes!")
	if santa.bucket_left == 0 and "bucket" in santa.worn():
		santa.take_off("bucket")
		Sfx.play("clang", -8)
		fx.puff(_santa_mid(1.6), Color("fffaf0"), 10, 2.0, 0.4)
	_talk -= dt
	if inside and _talk < 0.0:
		_talk = randf_range(4.0, 7.0)
		var k: Kid = house.kids.pick_random()
		if k.mood == "asleep":
			fx.say(Houses.SLEEP_TALK.pick_random(), Vector3(0, 1.1, 0.4), "dream", 2.6, k)
			Sfx.play("sleeptalk%d" % randi_range(1, 3), -10, 0.1)
		else:
			Sfx.play("yawn", -8)
	if santa.mode == "glass":
		_glass(dt)
	if not _quip.is_empty() and santa.mode in ["play", "slip"]:
		_quip.t -= dt
		if _quip.t <= 0.0:
			fx.say(_quip.text, Vector3(0, 1.95, 0.4), "say", 1.7, santa)
			Sfx.play("mumble%d" % randi_range(1, 2), -8, 0.1)
			_quip = {}
	if cookies <= 0 and not santa.mode in ["hurt", "glass", "flat"]:
		_go("caught")

func _lane() -> void:
	var over := santa.at.x > HOUSE_X - 3.6 and santa.at.x < HOUSE_X + house.width + 3.6
	var k := smoothstep(4.2, 7.4, santa.at.y) if over else 0.0
	santa.lane = lerpf(Street.LANE, 0.0, k)

## Going up the front flight, turning left at the landing carries on up. Coming down, it carries on down.
func _stairs(dt: float) -> void:
	var q: Dictionary = house.def.stairs
	var x := santa.at.x - HOUSE_X
	if santa.grounded:
		var on: String = santa.ground.get("kind", "")
		if on == "landing":
			_flight = {low = "land_up", high = "land_down"}.get(_flight, _flight)
		elif santa.at.y > (q.mid + 0.6 if on == "stairs_far" else Houses.FLOOR - 0.2):
			_flight = "high"
		elif santa.at.y < 0.9:
			_flight = "low"
	_far.off = not _flight in ["land_up", "high"]
	var want := 0.0
	if _flight == "high":
		want = FAR * smoothstep(q.top - 1.7, q.top - 0.2, x) if santa.at.y > Houses.FLOOR - 0.1 or x < q.turn else 0.0
	elif _flight == "land_up" and santa.vel.x < 0.0:
		want = FAR
	santa.lane = move_toward(santa.lane, want, dt * 7.0)

func _santa_mid(up := 0.8) -> Vector3:
	return Vector3(santa.at.x, santa.at.y + up, santa.lane + 0.5)

func _on_landed(f: Dictionary, speed: float) -> void:
	Sfx.play("land", clampf(-16.0 + speed * 0.7, -16.0, -3.0))
	if speed > 7.0:
		fx.puff(Vector3(santa.at.x, santa.at.y + 0.1, santa.lane + 0.2), Color(1, 1, 1, 0.8) if not inside else Color(0.95, 0.88, 0.75, 0.5), int(speed), speed * 0.22, 0.4, 0.5)
	if f.get("kind", "") == "train" and santa.mode == "play":
		fx.word("ALL ABOARD!", _santa_mid(2.0), Color("ffd24a"), 0.8)
		Sfx.play("train_whistle", -7)

func _on_bounced(f: Dictionary) -> void:
	match f.kind:
		"penguin":
			_penguin_v = -9.0
			Sfx.play("boing_big")
			Sfx.play("rise", -8)
			fx.word("BOING!", Vector3(PENGUIN, 2.6, 3.0))
			_shake = 0.2
		"snowman":
			Sfx.play("boing", -4)
			(f.trap as Trap.Thief).sat_on()
		"cat":
			Sfx.play("meow", 0)
			Sfx.play("boing", -6)
			fx.word("MROW!", house.cat.global_position + Vector3(0, 1.2, 0.5), Color("ffe08a"), 0.8)
		_:
			Sfx.play("boing", -5, 0.12)

# ---------------------------------------------------------------- his hat
func stole() -> void:
	Sfx.music("street", 1.14)
	_snapshot(5, "hat", 0.6)

func hat_back() -> void:
	Sfx.music("street")
	Sfx.play("present", 0)
	fx.stars(_santa_mid(1.8), 6, 3.6)
	quip("ahh. warm ears.", 0.25)
	hud.headline("Now, the chimney")

# ---------------------------------------------------------------- accidents
## A trap got him.
func hurt(tr: Trap, v: Vector2, sound: String, calm := false, how := "") -> void:
	if not santa.hittable():
		return
	santa.mode = "play"
	hands.fumble()
	cookies -= 1
	cause = tr.kind
	hits[tr.kind] = hits.get(tr.kind, 0) + 1
	if how == "" and tr.kind in ["glove", "present"] and cookies > 0 and (_glass_n == 0 or randf() < 0.3):
		how = "glass"
	match how:
		"glass":
			_glass_n += 1
			_glass_t = 0.0
			_glass_from = santa.position
			santa.stick()
			Sfx.play("whoosh", 2)
		"flat":
			santa.flatten()
			gag(tr, 9, 0.75)
		_:
			santa.knock(v)
			if calm:
				santa._spin_v = 0.0
			gag(tr, {"vacuum": 8, "bucket": 7, "glove": 6, "present": 6, "train": 5}.get(tr.kind, 4), 0.12 if tr.kind in ["vacuum", "bucket"] else 0.28, false)
	if _quip.is_empty() and randf() < 0.75:
		quip((Houses.QUIPS.get(tr.kind, Houses.GRUMBLES) as Array).pick_random(), 0.15)
	_freeze = 0.08
	_shake = 0.5
	if how != "glass" and not (how == "" and tr.kind in ["glove", "present"] and cookies > 0 and _glass_n == 0):
		fx.word(tr.word, _santa_mid(2.75))
	fx.stars(_santa_mid(0.9))
	Sfx.play(sound, 2)
	Sfx.play(["ouch", "waah", "oof"].pick_random(), -2)
	Sfx.play("cookie_lost", -5)
	hud.cookie_lost()
	if hits.values().reduce(func(a, b): return a + b, 0) == 2:
		santa.wear("plaster")
	if randf() < 0.5:
		Sfx.play("meow", -9)
		fx.say(["mrow.", "lol.", "purrr.", "again."].pick_random(), Vector3(0, 0.85, 0.4), "cat", 1.3, house.cat)

## Knocks him over without costing him anything but his dignity.
func bump(v: Vector2, word: String, sound: String) -> void:
	santa.mode = "play"
	santa.knock(v)
	santa.safe = 1.3
	_freeze = 0.05
	_shake = 0.25
	fx.word(word, _santa_mid(2.6))
	Sfx.play(sound, 0)
	Sfx.play("oof", -4)

## Something funny happened: show its word, and maybe photograph it for the newspaper.
func gag(tr: Trap, score: int, delay := 0.25, loud := true) -> void:
	if loud:
		if not tr.kind in ["bauble"]:
			hits[tr.kind] = hits.get(tr.kind, 0) + 1
			fx.word(tr.word, _santa_mid(2.6), Color("a6d86a") if tr.kind == "cushion" else Color.TRANSPARENT)
			if tr.kind == "marbles" and randf() < 0.5:
				quip("I hate marbles.", 0.6)
	_snapshot(score, tr.kind, delay)

func quip(text: String, delay: float) -> void:
	_quip = {text = text, t = delay}

func kid_says(text: String) -> void:
	var best: Kid = null
	for k in house.kids:
		if k.mood == "asleep" and (best == null or k.global_position.distance_to(santa.position) < best.global_position.distance_to(santa.position)):
			best = k
	if best:
		fx.say(text, Vector3(0, 1.1, 0.4), "dream", 1.8, best)

## Santa hits the camera, slides down the glass and drops back into the room.
func _glass(dt: float) -> void:
	var was := _glass_t
	_glass_t += dt
	if was < 0.17 and _glass_t >= 0.17:
		Sfx.play("splat_big", 5)
		_shake = 0.75
		hud.smudge()
		fx.word("SPLAT!", _cam.global_position - _cam.global_transform.basis * Vector3(1.75, -0.62, 4.0), Color("ffd24a"), 1.1)
		_snapshot(10, cause, 0.1, true)
	if was < 0.55 and _glass_t >= 0.55:
		Sfx.play("squeak", 0)
	if _glass_t > 1.6:
		var y := (Houses.FLOOR if santa.at.y > Houses.FLOOR - 0.3 else maxf(0.0, santa.at.y)) + 1.7
		if santa.at.y < Houses.FLOOR - 0.3 and santa.at.x < HOUSE_X + house.def.stairs.top + 0.6:
			y = minf(y, Houses.FLOOR - 0.4 - Santa.TALL)  # stay under the downstairs ceiling
		santa.unstick(y)
		Sfx.play("fall", -8)

func _glass_looks() -> void:
	var b := _cam.global_transform.basis
	var g := _glass_t
	var drop := smoothstep(0.5, 1.25, g) * 0.3 + pow(maxf(0.0, g - 1.22), 2.0) * 22.0
	var face := _cam.global_position - b.z * 3.1 - b.y * (0.92 + drop) + b.x * 0.1
	var k := pow(clampf(g / 0.17, 0.0, 1.0), 1.6)
	santa.position = _glass_from.lerp(face, k)
	santa.rotation = Vector3(b.get_euler().x, 0, (1.0 - k) * 5.0 + sin(g * 3.0) * 0.05 * k)

func _snapshot(score: int, id: String, delay: float, on_glass := false) -> void:
	if score <= _photo_score or DisplayServer.get_name() == "headless":
		return
	_photo_score = score
	worst = id
	_photo_due = {t = delay, glass = on_glass}

## Renders one extra picture of the scene, without the screen layer, for the front page.
func _take_photo(on_glass: bool) -> void:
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
	var cam := _photo_vp.get_child(0) as Camera3D
	if on_glass:
		cam.global_transform = _cam.global_transform
	else:
		cam.position = Vector3(santa.position.x, santa.position.y + 0.95, santa.position.z + 4.7)
		cam.rotation_degrees.x = -3.0
	_photo_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_photo = _photo_vp.get_texture().get_image()

# ---------------------------------------------------------------- the job
func kid(who: String) -> Kid:
	for k in house.kids:
		if k.who == who:
			return k
	return null

## The right present, in the right place.
func gift_in(s: Dictionary, what: String, thrown := false) -> void:
	s.done = true
	s.busy = false
	delivered += 1
	hands.sack.erase(what)
	if thrown:
		hands.tossed += 1
		fx.word("SPECIAL DELIVERY!", Vector3(s.at.x, s.at.y + 2.1, 0.5), Color("ffd24a"), 0.7)
	var g := Mats.model(Hands.MODELS[what])
	(s.node as Node3D).add_child(g)
	s.model = g
	s.age = 0.0
	(s.wish as Wish).tick()
	(s.light as OmniLight3D).queue_free()
	var p: Vector3 = (s.node as Node3D).position
	fx.puff(p + Vector3(0, 0.6, 0.3), Color("ffe08a"), 24, 4.0, 0.35, 0.9, 1.0)
	fx.stars(p + Vector3(0, 0.6, 0.4), 6, 3.6)
	fx.say(Houses.RIGHT[what], Vector3(0, 1.1, 0.4), "dream", 2.6, kid(s.who))
	hud.present_done(s)
	if delivered == total:
		_start_escape(s)
	else:
		Sfx.play("present")
		Sfx.play("hoho", -6)

func _cookie(line: String) -> void:
	cookies = mini(_full, cookies + 1)
	hud.cookie_back()
	Sfx.play("cookie")
	quip(line, 0.1)

func eat_snack() -> void:
	_snack.hide()
	cookies = mini(_full, cookies + 1)
	hud.cookie_back()
	Sfx.play("cookie")
	Sfx.play("yum")
	fx.word("NOM!", _santa_mid(1.9), Color("ffd9a0"), 0.8)
	fx.bits(_santa_mid(1.2), [Color("c98a45"), Color("7a4a26")], 8, 2.4, 0.04)

func pet_puppy() -> void:
	_pet_wait = 14.0
	Sfx.play("squeak", -4)
	fx.say("...woof...", Vector3(0, 0.75, 0.4), "dream", 1.8, house.puppy)
	quip("who's a good boy?", 0.5)
	fx.puff(house.puppy.global_position + Vector3(0, 0.6, 0.4), Color("ff9ab0"), 6, 1.4, 0.2, 0.9, -0.8)

## A teddy to hold beats a Santa to hold.
func tuck_in(k: Kid) -> void:
	k.hug_teddy()
	k.lie = "back"
	k.set_mood("asleep")
	_hugs.erase(k)
	fx.say("teddyyy...", Vector3(0, 1.1, 0.4), "dream", 2.4, k)
	Sfx.play("yawn", -4)
	fx.puff(k.global_position + Vector3(0, 0.6, 0.3), Color("ffb8c8"), 8, 1.6, 0.25, 0.9, -0.6)

## How far it is to run from here back to the fireplace.
func _way_out(p: Vector2) -> float:
	var q: Dictionary = house.def.stairs
	var x := p.x - HOUSE_X
	return absf(q.top - x) + 2.0 * (q.turn - q.top) + q.turn - 1.6 if p.y > 2.0 else absf(x - 1.6)

func _start_escape(from: Dictionary) -> void:
	angry = true
	escape_left = 5.0 + _way_out(from.at) / 3.4
	escape_all = escape_left
	_go("escape")
	Sfx.play("all_done")
	Sfx.play("alarm", -2)
	Sfx.music("escape")
	hud.headline("Everyone is waking up. Run!")
	_shake = 0.3
	for i in house.kids.size():
		var k := house.kids[i]
		var d: Dictionary = house.def.kids[i]
		if k.who != from.who:
			fx.say(Houses.ESCAPE_TALK[i % 3], Vector3(0, 1.4, 0.4), "say", 2.2, k)
		if not (d.walk as Array).is_empty():
			_hugs[k] = {wait = 1.4 + i * 0.5, from = HOUSE_X + d.walk[0], to = HOUSE_X + d.walk[1], floor = Houses.FLOOR if d.y > 2.0 else 0.0}

func _escape(dt: float) -> void:
	if santa.mode != "glass":
		escape_left -= dt
	Sfx.music("escape", 1.0 if escape_left > 6.0 else 1.12)
	_alarm -= dt
	if escape_left < 6.0 and not _cued.has("cuckoo"):
		_cued["cuckoo"] = true
		for q in house.clocks:
			_clock_hit("", q)
	if _alarm < 0.0 and escape_left < 6.0:
		_alarm = 0.5 if escape_left < 3.0 else 1.0
		Sfx.play("tick", 0, 0.0)
	for k: Kid in _hugs.keys():
		var h: Dictionary = _hugs[k]
		h.wait -= dt
		if k.mood == "hug":
			k.position.x = santa.at.x - HOUSE_X - k.face * 0.42
			if santa.mode != "held":
				k.lie = "front"
				k.set_mood("asleep")
				h.wait = 5.0
			continue
		if h.wait > 0.0:
			continue
		if k.mood != "sleepwalk":
			k.set_mood("sleepwalk")
		k.position.y = move_toward(k.position.y, h.floor, dt * 3.0)
		k.position.z = move_toward(k.position.z, 0.0, dt * 1.4)
		var x := k.global_position.x
		var same := absf(santa.at.y - h.floor) < 2.0
		var goal: float = clampf(santa.at.x, h.from, h.to) if same else (h.from if k.face < 0.0 else h.to)
		if absf(goal - x) < 0.1 and not same:
			k.face = -k.face
		elif absf(goal - x) > 0.05:
			k.face = signf(goal - x)
			k.position.x += k.face * 1.7 * dt
		if absf(k.global_position.x - santa.at.x) < 0.55 and santa.at.y < h.floor + 0.75 and santa.at.y > h.floor - 0.3 and k.position.z > -0.3 and santa.mode == "play" and santa.safe <= 0.0:
			hands.fumble()
			santa.hold(1.25)
			k.face = 1.0 if santa.at.x > k.global_position.x else -1.0
			k.set_mood("hug")
			hits["hug"] = hits.get("hug", 0) + 1
			fx.word("HUG!", _santa_mid(2.7), Color("ff9ab0"))
			Sfx.play("cheer", -4)
			Sfx.play("squeeze", -4)
	if escape_left <= 0.0:
		cause = "time"
		_go("caught")
	elif santa.mode == "play" and santa.grounded and santa.at.y < 0.3 and absf(santa.at.x - CHIMNEY) < 0.55:
		_go("up")

# ---------------------------------------------------------------- scenes
## Stuck in the chimney, seen by the kids, and saved by a spell. The player does the wriggling and the ho-ho-hoing.
func _scene_down(dt: float) -> void:
	var top := house.chimney_top()
	if _cue(0.0):
		santa.mode = "scene"
		santa.pose = "squeeze"
		santa.vel = Vector2.ZERO
		Sfx.play("squeeze")
		Sfx.music("")
		Sfx.bed(0.12, 0.0, 0.0)
	santa.at.x = lerpf(santa.at.x, CHIMNEY, minf(1.0, dt * 14.0))
	if clock > 0.5 and _until(1.3, 2 if again else 4, "Wriggle", 7.0, _wriggle):
		santa.at.y += sin(_t * 26.0) * 0.004
	if clock < 1.5:
		santa.lane = lerpf(santa.lane, -0.1, minf(1.0, dt * 14.0))
		var stuck: float = 0.95 + (0.07 * float(ask.all - ask.left) if not ask.is_empty() else 0.0)
		santa.at.y = top - stuck * clampf(clock / 0.5, 0.0, 1.0) + sin(_t * 24.0) * 0.02
		if _cue(0.6) and not again:
			hud.show_plan(house.def)
		if _cue(0.9):
			Sfx.play("mumble1", -3)
			fx.say("too... many... cookies...", Vector3(0.2, 2.35, 0.6), "say", 1.8, santa)
	elif clock < 2.2:
		if _cue(1.5):
			hud.hide_plan()
			Sfx.play("pop")
			Sfx.play("fall", -3)
		santa.at.y = maxf(0.15, top - 0.95 - (top - 1.0) * pow((clock - 1.5) / 0.7, 2.0))
		santa.lane = -2.0
	house.set_open(clampf((clock - 1.45) / 0.8, 0.0, 1.0))
	if _cue(1.46):
		Sfx.play("creak", -4)
	if _cue(1.9):
		for i in 11:
			fx.puff(Vector3(HOUSE_X + i * 2.0, 0.3, 1.8), Color.WHITE, 9, 3.0, 1.1, 1.0, 2.0)
		Sfx.play("poof", 2)
	if _cue(2.2):
		inside = true
		santa.space = space_in
		santa.pose = ""
		Sfx.bed(0.04, 0.5, 0.0)
		Sfx.play("land", 0)
		Sfx.play("poof")
		fx.puff(Vector3(CHIMNEY, 0.7, -1.3), Color(0.12, 0.1, 0.1, 0.9), 30, 4.5, 1.0, 1.1, 0.5)
		santa.squash(-0.4)
		_shake = 0.3
		santa.at.y = 0.0
	if clock > 2.2 and clock < 2.7:
		var k := (clock - 2.2) / 0.5
		santa.lane = lerpf(-2.0, 0.0, k)
		santa.at.x = CHIMNEY + k * 0.55
		santa.at.y = sin(k * PI) * 0.6
	elif clock >= 2.7:
		santa.at.y = 0.0
		santa.lane = 0.0
		santa.at.x = CHIMNEY + 0.55
	# Everything slows down while he remembers the words.
	var saying := _until(3.62, 3, "Ho", 6.0, _ho)
	fast = 0.3 if saying else 1.0
	for i in house.kids.size():
		var k := house.kids[i]
		var d: Dictionary = house.def.kids[i]
		if d.rush == 0.0:
			continue
		if _cue(2.8 + i * 0.07):
			k.set_mood("awake")
			if i == 0:
				Sfx.play("gasp")
				fx.say("SANTA!!!", Vector3(0, 1.5, 0.4), "say", 1.2, k)
		if clock > 3.2 and clock < 3.7:
			k.set_mood("run")
			k.position.x = move_toward(k.position.x, d.rush, dt * (4.4 if not saying else 0.35))
		if _cue(3.95 + i * 0.12):
			k.lie = d.lie
			k.position.x = d.rush
			k.set_mood("asleep")
			Sfx.play("land", -4)
	if _cue(3.25):
		Sfx.play("cheer", -5)
	if _cue(3.7):
		santa.pose = "cast"
		santa.squash(0.25)
		Sfx.play("hoho_big")
		Sfx.play("magic")
		_spell.show()
		fx.stars(_santa_mid(1.4), 10, 6.0)
	if clock > 3.7 and clock < 4.9:
		_spell.position = Vector3(santa.at.x, 1.0, 1.1)
		(_spell.material_override as ShaderMaterial).set_shader_parameter("grow", (clock - 3.7) / 1.2)
	if _cue(4.35):
		Sfx.play("yawn", -4)
	if _cue(4.7):
		Sfx.play("snore", -10)
		santa.pose = ""
		santa.mode = "play"
		santa.vel = Vector2.ZERO
		santa.grounded = true
		_spell.hide()
		Sfx.music("house")
		Sfx.bed(0.05, 0.5, 0.4)
		hud.headline("Three letters. Three presents.")
		_go("deliver")

func _wriggle(n: int) -> void:
	santa.squash(0.3 if n % 2 else -0.3)
	Sfx.play("squeeze", -2, 0.1, 0.9 + n * 0.08)
	fx.puff(Vector3(CHIMNEY + randf_range(-0.4, 0.4), house.chimney_top() + 0.1, 0.4), Color(0.2, 0.18, 0.2, 0.8), 8, 2.4, 0.5, 0.7)
	_shake = 0.12

func _ho(n: int) -> void:
	Sfx.play("ho", 2, 0.0, 0.92 + n * 0.07)
	santa.squash(0.22)
	santa.pose = "cast"
	fx.word("HO!", _santa_mid(1.9) + Vector3((n - 2) * 1.15, 0.25 * n, 0), Color("fff3da"), 0.75 + n * 0.2)
	_shake = 0.1 + n * 0.05

func _scene_up(dt: float) -> void:
	var top := house.chimney_top()
	if clock > 2.4 and ctl.jump:
		fast = 3.0
	if _cue(0.0):
		santa.mode = "scene"
		santa.pose = "squeeze"
		santa.vel = Vector2.ZERO
		hands.aiming = false
		Sfx.play("squeeze")
	santa.at.x = lerpf(santa.at.x, CHIMNEY, minf(1.0, dt * 12.0))
	if clock < 0.35:
		santa.lane = lerpf(0.0, -2.0, clock / 0.35)
	elif clock < 1.1:
		if _cue(0.35):
			Sfx.play("rise")
			fx.puff(Vector3(CHIMNEY, 0.7, -1.3), Color(0.12, 0.1, 0.1, 0.9), 24, 4.0, 0.9, 0.9)
		santa.at.y = (top - 1.0) * pow((clock - 0.35) / 0.75, 1.6)
	house.set_open(1.0 - clampf((clock - 0.4) / 0.8, 0.0, 1.0))
	if _cue(1.1):
		inside = false
		santa.space = space_out
		santa.lane = 0.0
		santa.pose = ""
		santa.vel = Vector2(0, 15.0)
		santa.squash(0.45)
		santa._spin_v = 11.0
		Sfx.play("pop", 4)
		Sfx.play("hoho_big")
		Sfx.bed(0.3, 0.0, 0.0)
		Sfx.music("street", 1.08)
		fx.puff(Vector3(CHIMNEY, top + 0.2, 0.4), Color(0.2, 0.18, 0.2, 0.9), 30, 6.0, 0.9, 1.0)
		fx.stars(Vector3(CHIMNEY, top + 0.8, 0.8), 12, 7.0)
		fx.word("POP!", Vector3(CHIMNEY, top + 1.6, 1.0))
		_sleigh.position = Vector3(CHIMNEY - 16.0, top + 3.6, 0.0)
	if clock > 1.1:
		var c := clock - 1.1
		var catch_at := 0.95
		var y := top + 15.0 * c - 0.5 * 27.0 * c * c
		if c < catch_at:
			santa.at.y = y
			santa._spin += 13.2 * dt
			_sleigh.position = Vector3(lerpf(CHIMNEY - 16.0, CHIMNEY + 0.2, pow(c / catch_at, 0.8)), lerpf(top + 5.0, top + 0.9, c / catch_at), 0.0)
			_sleigh.rotation.z = -0.2
		else:
			if _cue(1.1 + catch_at):
				santa.pose = "ride"
				santa._spin = 0.0
				santa.squash(-0.35)
				Sfx.play("sleigh")
				Sfx.play("win", -2)
				_shake = 0.2
			var g := c - catch_at
			_sleigh.position += Vector3(2.0 + g * 7.0, 0.4 + g * 2.6, 0) * dt
			_sleigh.rotation.z = lerpf(_sleigh.rotation.z, 0.24, dt * 3.0)
			santa.at = Vector2(_sleigh.position.x - 0.05, _sleigh.position.y + 0.62)
			santa.lane = _sleigh.position.z + 0.05
			if fmod(g, 0.06) < dt:
				fx.puff(_sleigh.position + Vector3(-1.3, 0.4, 0.2), [Color("ffe08a"), Color("fff3da"), Color("ffc58a")].pick_random(), 5, 1.2, 0.3, 1.2, 0.8)
	santa.position = Vector3(santa.at.x, santa.at.y, santa.lane)
	if _cue(2.9):
		_snapshot(1, "none", 0.0)
	if _cue(4.3):
		_finish(true)

func _scene_caught() -> void:
	if _cue(0.0):
		santa.mode = "scene"
		santa.pose = "cast"
		santa.vel = Vector2.ZERO
		hands.fumble()
		Sfx.music("")
		Sfx.play("caught")
		hud.headline("Caught!")
		for k in house.kids:
			k.set_mood("awake")
		Sfx.play("cheer")
	if _cue(1.1):
		# Everyone together for the photo.
		hud.flash()
		santa.at = Vector2(HOUSE_X + 5.35, 0.0)
		santa.lane = 0.1
		santa.pose = "tied"
		santa.safe = 0.0
		if santa.bucket_left > 0:
			santa.take_off("bucket")
		santa.wear("lights_wrap")
		street.front.hide()
		var spots := [Vector3(4.3, 0, 0.3), Vector3(6.45, 0, 0.3), Vector3(4.75, 0, 0.95)]
		for i in house.kids.size():
			var k := house.kids[i]
			k.position = spots[i]
			k.face = 1.0 if i != 1 else -1.0
			k.set_mood("smug")
		house.cat.position = Vector3(6.0, 0, 0.95)
		for tr in traps_in:
			if tr.kind == "train":
				tr.hide()
		for e in hands.loose:
			(e.node as Node3D).visible = absf(e.at.x - santa.at.x) > 4.0
	if _cue(1.9):
		Sfx.play("shutter", 3)
		Sfx.play("giggle", -4)
	if _cue(2.0):
		_finish(false)
	santa.position = Vector3(santa.at.x, santa.at.y, santa.lane)

func _finish(won: bool) -> void:
	packed = COOKIES if won else mini(packed + 1, COOKIES + 2)
	var r := {won = won, cause = cause, cookies = cookies, candy = candy, candy_total = candy_total, delivered = delivered, total = total, time = run_time, hits = hits, worn = santa.worn(), left = escape_left, full = _full, photo = _photo, worst = worst,
		fixed = fixed_n, thrown = hands.thrown, wrong = hands.wrong, tossed = hands.tossed}
	finished.emit(r)
	hud.show_result(r)
	_go("over")

# ---------------------------------------------------------------- looks
func looks(dt: float) -> void:
	santa.animate(dt)
	hands.looks(dt)
	_glass_light.visible = santa.mode == "glass"
	if santa.mode == "glass":
		_glass_looks()
	if not _photo_due.is_empty():
		_photo_due.t -= dt
		if _photo_due.t <= 0.0:
			_take_photo(_photo_due.glass)
			_photo_due = {}
	_indoor = move_toward(_indoor, 1.0 if inside or (state == "down" and clock > 1.7) else 0.0, dt * 1.6)
	street.mood(_indoor)
	(_cam.attributes as CameraAttributesPractical).dof_blur_far_enabled = _forward and _indoor < 1.0  # nothing in here is far away
	_penguin_v += (-_penguin_squash * 210.0 - _penguin_v * 7.0) * dt
	_penguin_squash = clampf(_penguin_squash + _penguin_v * dt, -0.5, 0.4)
	_penguin.scale = Vector3(1.0 - _penguin_squash * 0.6, 1.0 + _penguin_squash + sin(_t * 2.0) * 0.012, 1.0 - _penguin_squash * 0.6)
	for c: Dictionary in _candies:
		(c.node as Node3D).rotation.y = sin(_t * 1.6 + c.at.x) * 0.5
	_show_spots(dt)
	for i in _deer.size():
		var fly := state == "up" or state == "over"
		_deer[i].position.y = absf(sin(_t * 9.0 + i)) * 0.16 if fly else 0.0
		(_deer[i].find_child("Head", true, false) as Node3D).rotation = Vector3(sin(_t * 1.3 + i * 2.0) * 0.14, sin(_t * 0.7 + i) * 0.3, 0)
	if street.snow:
		street.snow.position = Vector3(_cam_at.x, _cam_at.y + 8.0, 1.0)
		street.snow.visible = not inside  # snow stays outdoors
	for tr in (traps_in if inside else traps_out):
		tr.looks(dt)
	_place_camera(dt, false)
	hud.sync(dt)
	_murmur(dt)

func _murmur(dt: float) -> void:
	_hush -= dt
	if _hush > 0.0 or not state in ["street", "deliver"]:
		return
	_hush = randf_range(6.0, 11.0)
	var q: Array = (FAR_OFF.home if inside else FAR_OFF.out).filter(func(s): return s[0] != _heard).pick_random()
	_heard = q[0]
	Sfx.play(q[0], q[1], 0.05)

## The circles glow when he has something for them, and show where it would go.
func _show_spots(dt: float) -> void:
	var gift := hands.is_gift(hands.held)
	for g: Node3D in _ghosts.values():
		g.hide()
	for s: Dictionary in _spots:
		var near: bool = gift and not s.done and absf(s.at.x - santa.at.x) < 3.4 and absf(s.at.y - santa.at.y) < 1.6
		s.lit = move_toward(s.lit, 0.0 if s.done else (1.0 if near else (0.55 if gift else 0.35)), dt * 3.0)
		((s.mark as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("lit", s.lit)
		(s.mark as Node3D).visible = s.lit > 0.01
		if near and not s.busy:
			var g := _ghost(hands.held)
			g.show()
			g.position = (s.node as Node3D).position + Vector3(0, 0.05 + 0.03 * sin(_t * 3.0), 0)
		if s.done and s.age < 1.0:
			s.age = minf(1.0, s.age + dt * 1.6)
			var a: float = s.age
			(s.model as Node3D).position.y = absf(cos(a * PI * 2.5)) * (1.0 - a) * 0.5
			(s.model as Node3D).scale = Vector3(1, 1.0 + 0.24 * sin(a * 20.0) * (1.0 - a), 1)

## A see-through outline of a present, where it would stand.
func _ghost(what: String) -> Node3D:
	if not _ghosts.has(what):
		var g := Mats.model(Hands.MODELS[what])
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_always, shadows_disabled;\nvoid fragment() { float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6); ALBEDO = vec3(1.0, 0.86, 0.6); ALPHA = 0.10 + 0.55 * f; }"
		var m := ShaderMaterial.new()
		m.shader = sh
		for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.top_level = true
		add_child(g)
		_ghosts[what] = g
	return _ghosts[what]

## Where the player should go next, and what to call it.
func goal() -> Dictionary:
	if state == "street":
		if not santa.hat_on:
			var h := thief.hat_at()
			return {at = Vector3(h.x, h.y + 1.0, Street.LANE), text = "Your hat"}
		return {at = Vector3(PENGUIN, 2.2, 1.6), text = "The roof"} if santa.at.y < 5.0 else {at = Vector3(CHIMNEY, house.chimney_top() + 0.4, 0), text = "Chimney"}
	if state == "escape":
		return {at = Vector3(CHIMNEY, 1.4, 0.1), text = "Fireplace"}
	var best := {}
	var near := INF
	for s: Dictionary in _spots:
		var d: float = absf(s.at.x - santa.at.x) + absf(s.at.y - santa.at.y) * 5.0
		if not s.done and d < near:
			near = d
			best = {at = (s.node as Node3D).position + Vector3(0, 1.0, 0), text = s.who}
	return best

func _place_camera(dt: float, snap: bool) -> void:
	var look := santa.facing * 2.2 if absf(santa.vel.x) > 1.0 else 0.0
	if hands.aiming:
		look = clampf((hands.aim.x - santa.at.x) * 0.3, -2.6, 2.6)
	_look = lerpf(_look, look, 1.0 - exp(-2.2 * dt))
	var p := Vector3(santa.at.x + _look, maxf(3.7, santa.at.y + 2.9), 16.4)
	var speed := 5.0
	if inside:
		p.z = 14.9
		var half := p.z * tan(deg_to_rad(_cam.fov * 0.5)) * get_viewport().get_visible_rect().size.aspect() - 0.7
		p.x = clampf(p.x, HOUSE_X + half, HOUSE_X + house.width - half)
		p.y = clampf(santa.at.y * 0.69 + 4.1, 4.1, 7.6)
	match state:
		"down":
			if clock < 1.45:
				p = Vector3(CHIMNEY + 1.6, house.chimney_top() + 0.4, 11.5)
			else:
				p = Vector3(HOUSE_X + 5.2, lerpf(house.chimney_top(), 3.4, smoothstep(1.45, 2.2, clock)), 15.0 if clock < 2.8 else 12.0)
			speed = 6.0
		"up":
			if clock > 0.3:
				p = Vector3(CHIMNEY + 1.0 + maxf(0.0, clock - 2.1) * 1.6, maxf(santa.at.y, 3.0) + 0.6, 15.0)
				speed = 7.0
		"over":
			p = _cam_at
		"caught":
			p = Vector3(santa.at.x, santa.at.y + 1.4, 8.5) if clock < 1.1 else Vector3(HOUSE_X + 5.35, 1.25, 6.2)
			speed = 7.0 if clock < 1.1 else 40.0
	if snap:
		_cam_at = p
	_cam_at = _cam_at.lerp(p, 1.0 - exp(-speed * dt))
	_shake = maxf(0.0, _shake - dt * 1.4)
	var j := Vector3(sin(_t * 71.0), cos(_t * 63.0), 0) * _shake * _shake * 0.9
	_cam.position = _cam_at + (j if Settings.shake else Vector3.ZERO)
	_cam.rotation_degrees = Vector3(-3.0, 0, 0)
