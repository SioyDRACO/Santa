class_name Shots
extends Node
## Where the camera goes, and the short scenes between the playing.

const RIDGE := Vector3(4.75, 7.44, 1.05)
const HOLE := Vector3(2.75, 9.0, -1.35)
var game: Evening
var cam: Camera3D
var scene := ""
var s := 0.0  # seconds into it
var env: Environment
var _dt := 0.0
var _from := {}
var _to := {}
var _now := {}
var _k := 1.0
var _time := 1.0
var _live := false  # the camera follows Santa about
var _drama := 0.0
var _hurry := false
var _lens := CameraAttributesPractical.new()
var _far := 19.0
var _t := 0.0
var _was := Vector2.ZERO
var _heat := 0.0
var _next := 0

func setup(g: Evening) -> void:
	game = g
	cam = g.cam
	if DisplayServer.get_name() != "headless":
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
		RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
		RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_MEDIUM, true)
		RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE)
		var vp := get_viewport()  # measured with tests/speed.gd: this looks the same and runs half as fast again
		vp.positional_shadow_atlas_size = 2048
		vp.msaa_3d = Viewport.MSAA_2X
		vp.mesh_lod_threshold = 2.5
	_lens.dof_blur_far_enabled = true
	_lens.dof_blur_far_transition = 7.0
	_lens.dof_blur_amount = 0.09
	cam.attributes = _lens
	_air()
	cut(_street_view())

func _air() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1b2338")
	var img := Image.create(256, 128, false, Image.FORMAT_RGBF)  # only for reflections: a dark room with a few warm lamps
	for y in 128:
		for x in 256:
			var c := Color("26304a").lerp(Color("4a3a34"), y / 127.0) * 0.5
			for q: Array in [[60, 40, 16.0, Color(2.6, 1.7, 0.9)], [150, 30, 22.0, Color(1.7, 1.3, 0.9)], [215, 48, 12.0, Color(0.7, 0.9, 1.5)], [105, 70, 9.0, Color(2.0, 1.1, 0.5)]]:
				c += (q[3] as Color) * exp(-(pow(x - q[0], 2) + pow((y - q[1]) * 1.3, 2)) / (q[2] * q[2]))
			img.set_pixel(x, y, c)
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = ImageTexture.create_from_image(img)
	sky.sky_material = pm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8d9cc4")
	env.ambient_light_energy = 0.42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.tonemap_exposure = 1.12
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("1b2744")
	env.fog_depth_begin = 20.0
	env.fog_depth_end = 46.0
	env.fog_density = 0.9
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var w := WorldEnvironment.new()
	w.environment = env
	game.add_child(w)

# ---------------------------------------------------------------- the camera
static func look(pos: Vector3, at: Vector3, fov := 30.0) -> Dictionary:
	return {"pos": pos, "q": Basis.looking_at(at - pos).get_rotation_quaternion(), "fov": fov}

func _street_view() -> Dictionary:
	return look(Vector3(6.0 + 0.12 * sin(_t * 0.23), 3.7 + 0.06 * sin(_t * 0.31), 25.2), Vector3(6.0, 4.55, 5.0), 33.0)

func _play_view() -> Dictionary:
	var n := game.nick
	var close_ := maxf(_drama, 0.42 * n.full if n.aching else 0.0)
	if n.state == "hug":
		close_ = 0.8
	var pos := Vector3(6.0 + (n.at.x - 6.0) * 0.17, 9.62, 13.35 + (n.at.y - 1.0) * 0.10)
	var q := Basis.from_euler(Vector3(deg_to_rad(-35.0), -(n.at.x - 6.0) * 0.004, 0)).get_rotation_quaternion()
	var to := Basis.looking_at(Vector3(n.at.x, 0.9, n.at.y) - pos).get_rotation_quaternion()
	return {"pos": pos, "q": q.slerp(to, close_ * 0.75), "fov": lerpf(30.0, 20.0, close_)}

func cut(v: Dictionary) -> void:
	_live = false
	_from = v
	_to = v
	_now = v
	_k = 1.0

func glide(v: Dictionary, time: float) -> void:
	_live = false
	_from = _now
	_to = v
	_k = 0.0
	_time = time

func follow(time: float) -> void:
	_from = _now
	_k = 0.0 if time > 0.0 else 1.0
	_time = maxf(0.01, time)
	_live = true
	if time <= 0.0:
		_now = _play_view()

func drama(power: float) -> void:
	_drama = maxf(_drama, power)

func _mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	return {"pos": (a.pos as Vector3).lerp(b.pos, k), "q": (a.q as Quaternion).slerp(b.q, k), "fov": lerpf(a.fov, b.fov, k)}

func update(dt: float, paused: bool) -> void:
	_t += dt
	_drama = maxf(0.0, _drama - dt * (1.1 if _drama > 0.35 else 0.55))
	if not paused:
		if _live:
			_to = _play_view()
		if _k < 1.0:
			_k = minf(1.0, _k + dt / _time)
			_now = _mix(_from, _to, _k * _k * (3.0 - 2.0 * _k))
		elif _live:
			_now = _mix(_now, _to, 1.0 - exp(-dt * 5.5))
		else:
			_now = _to
	var j := game._trauma * game._trauma
	cam.position = _now.pos
	cam.quaternion = _now.q
	cam.fov = _now.fov
	if j > 0.001 and not paused:
		cam.position += cam.basis * Vector3(sin(_t * 71.0), sin(_t * 83.0 + 2.0), 0) * 0.16 * j
		cam.rotate_object_local(Vector3(0, 0, 1), 0.018 * j * sin(_t * 59.0))
	_far = lerpf(_far, 7.2 if paused else (19.0 if scene in ["", "enter", "arrive", "leave", "morning"] and _live else 40.0), 1.0 - exp(-dt * (9.0 if paused else 5.0)))
	_lens.dof_blur_far_distance = _far
	_lens.dof_blur_far_transition = minf(12.0, _far * 0.42)
	var h := game.house
	env.ambient_light_energy = lerpf(lerpf(0.42, 0.15, h.dark), 0.62, h.dawn)
	env.ambient_light_color = Color("8d9cc4").lerp(Color("ffdcb8"), h.dawn * 0.7)

# ---------------------------------------------------------------- scenes
func play(id: String) -> void:
	scene = id
	s = 0.0
	_hurry = false
	game.mode = "scene"
	game.goal = {}
	game.hints.word = ""
	step(0.0)

## Something was pressed while nothing could be done: either it is what the scene was waiting for, or somebody is in a hurry.
func pressed() -> void:
	match scene:
		"title":
			if s > 0.4:
				play("enter")
		"caught":
			if s > 1.5:
				play("again")
		"end":
			if s > 2.2:
				_next = game.number + 1
				play("on")
		_:
			_hurry = true

func hurry() -> bool:
	return _hurry and scene in ["facade", "enter", "leave", "morning", "close", "arrive", "again", "scream"]

func hit(at: float) -> bool:
	return s >= at and s - _dt < at or (at == 0.0 and s == 0.0)

func step(dt: float) -> void:
	if scene == "":
		return
	_dt = dt
	s += dt
	call("_" + scene)

func _stand(p: Vector3, face: float) -> void:
	var n := game.nick
	n.at = Vector2(p.x, p.z)
	n.up = p.y
	n.face = face

static func _hop(a: Vector3, b: Vector3, k: float, high: float) -> Vector3:
	k = clampf(k, 0.0, 1.0)
	return a.lerp(b, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)

func _sort_outside(on_roof: bool) -> void:
	var n := game.nick
	n.go("scene")
	n.vel = Vector2.ZERO
	n.tilt = Vector3.ZERO
	n.visible = on_roof
	Toy.side(n, 2 if on_roof else 1)

func _title() -> void:
	var n := game.nick
	if hit(0.0):
		game.street.opening(0.0)
		_sort_outside(true)
		cut(_street_view())
		Sfx.music("menu")
		Sfx.bed(0.5, 0.0, 0.0)
		game.hints.hole = 0.0
		game.hints.hole_at = Vector2(0.5, 0.45)
	_to = _street_view()
	game.hints.hole = smoothstep(0.1, 1.3, s)
	_stand(RIDGE, 0.25 + 0.35 * sin(s * 0.7))
	n.waving = smoothstep(0.0, 0.3, sin(s * 0.9 - 1.2)) if s > 1.0 else 0.0
	if s > 1.2:
		game.hints.word = "Go in"
		game.hints.key = "any"
		game.hints.spot = Vector3(6.0, 0.05, 11.0)

## Down the chimney, more or less, while the front of the house swings open.
func _enter() -> void:
	var n := game.nick
	var st := game.street
	if hit(0.0):
		game.hints.word = ""
		game.hints.hole = 1.0
		_sort_outside(true)
		n.waving = 0.0
		n.thump(0.4)
		game.hear("hup", 0)
		game.hear("whoosh", -6)
	if s < 0.5:
		_stand(_hop(RIDGE, HOLE + Vector3(0, 0.1, 0), s / 0.5, 1.5), 0.2)
		n.tilt.x = sin(s / 0.5 * PI) * -0.3
	elif s < 1.35:
		if hit(0.5):
			game.hear("squelch", 2)
			game.hear("oof", -2)
			game.words.burst(HOLE + Vector3(0, 0.2, 0.7), "snow", 18, 3.0, 0.09)
			n.thump(0.6)
			st.nudge(0.05)
		if hit(0.85) or hit(1.1):
			n.thump(0.35)
			game.hear("squeak", -4)
		_stand(HOLE + Vector3(0, -0.62, 0), 0.25 * sin(s * 24.0))
		n.tilt = Vector3(0, 0, 0.09 * sin(s * 31.0))
	elif s < 1.65:
		if hit(1.35):
			game.hear("pop", 3)
			game.hear("fall", -6)
			game.words.soot(HOLE + Vector3(0, 0.4, 0), 16)
		_stand(HOLE - Vector3(0, 0.62 + 40.0 * pow(s - 1.35, 2), 0), 0.0)
	if hit(1.65):
		n.hide()
		n.tilt = Vector3.ZERO
		Toy.side(n, 1)
		game.hear("creak", 2)
		Sfx.music("house")
		Sfx.bed(0.12, 0.5, 0.3)
		_stand(Vector3(game.house.hearth.x, 0, -1.7), 0.0)
		follow(2.3)
	if s > 1.5:
		st.opening(clampf((s - 1.5) / 2.2, 0.0, 1.0))
	_drop_in(3.15)

func _drop_in(at: float) -> void:
	var n := game.nick
	var h := game.house
	if hit(at):
		n.show()
		Toy.side(n, 1)
		n.at = Vector2(h.hearth.x, -1.75)
		game.words.soot(Vector3(h.hearth.x, 0.7, -2.0), 30)
		game.hear("poof", 3)
		game.hear("oof", 0)
		game.shake(0.5)
		n.launch(Vector2(0.25, 2.6), 3.6, Vector3(TAU * 1.0, 0, 0), 0)
		n.t = 0.0
	if s > at and n.state != "scene":
		n.step(_dt, Vector2.ZERO, false)
		if n.state == "free":
			n.go("scene")
			n.vel = Vector2.ZERO
			n.tilt = Vector3.ZERO
			scene = ""
			game.begin()

## Straight into the room, after being caught or from the pause sign.
func _arrive() -> void:
	if hit(0.0):
		_sort_outside(false)
		game.street.reset_yard()
		game.street.opening(1.0)
		game.house.lit = 0.0
		_stand(Vector3(game.house.hearth.x, 0, -1.7), 0.0)
		follow(0.0)
		game.hints.hole_at = Vector2(0.5, 0.5)
	game.hints.hole = smoothstep(0.0, 0.45, s)
	_drop_in(0.35)

func _scream() -> void:
	var n := game.nick
	var st := game.street
	var h := game.house
	var win := h.window_at
	if hit(0.0):
		n.go("scene")
		n.vel = Vector2.ZERO
		n.tilt = Vector3.ZERO
		n.up = 0.0
		_was = n.at
		_heat = n.full
		game.hear("creak", 0)
		game.goal = {}
	if s < 0.34:
		n.at = _was.lerp(win + Vector2(0, -0.12), smoothstep(0.0, 0.28, s))
		n.face = PI
	_casement(clampf(s / 0.3, 0.0, 1.0))
	if hit(0.34):
		st.show_yard(game.screams)
		st._dim(0.0)
		Toy.side(n, 4)
		cut(look(st.yard(Vector3(1.0, 2.75, 9.4)), st.yard(Vector3(0.1, 1.75, 1.0)), 34.0))
		Sfx.bed(0.7, 0.0, 0.0)
		Sfx.music("")
		game.hear("gust", -10)
	if s >= 0.34 and s < 3.9:
		var lean := smoothstep(0.4, 0.72, s)
		_stand(st.yard(Vector3(0, 0.55, -0.42 + 0.18 * lean)), 0.0)
		n.tilt = Vector3(0.62 * lean - 0.25 * smoothstep(0.62, 0.85, s) * (1.0 - smoothstep(0.92, 0.98, s)), 0, 0)
	if hit(0.62):
		game.hear("gasp", 1, 0.0, 0.7)
		glide(look(st.yard(Vector3(0.9, 2.6, 7.2)), st.yard(Vector3(0.05, 1.95, 0.8)), 32.0), 0.33)
	if hit(0.95):
		n.yelling = 1.3
		game.hear("scream", 6, 0.02)
		game.shake(1.0)
		cut(look(st.yard(Vector3(1.1, 2.7, 9.6)), st.yard(Vector3(0.1, 1.95, 1.2)), 34.0))
		glide(look(st.yard(Vector3(1.2, 2.9, 10.6)), st.yard(Vector3(0.1, 1.95, 1.2)), 34.0), 2.6)
		game.words.shout("word_aaargh", st.yard(Vector3(0.1, 3.25, 1.5)), 1.35, 1.5)
		game.words.ring(st.yard(Vector3(0, 2.0, 1.0)), 14, 0.2, 5.0, "snow")
	if s > 0.95:
		n.full = lerpf(_heat, 0.0, clampf((s - 0.95) / 1.2, 0.0, 1.0))
		if s < 2.2:
			game.shake(0.45)
		st.react(s - 0.95, _dt)
	if hit(1.62) and st.gag % 5 in [2, 4]:  # what he is looking at
		game.words.hush()
		cut(look(st.yard(Vector3(-2.1, 3.0, -0.4 + 1.6)), st.yard(Vector3(0.8, 3.2, 16.0)), 36.0) if st.gag % 5 == 2 else look(st.yard(Vector3(-1.6, 2.4, 1.4)), st.yard(Vector3(-0.8, 5.6, 20.0)), 34.0))
	if hit(3.9):
		game.screams += 1
		st.reset_yard()
		st._dim(1.0)
		Toy.side(n, 1)
		n.relief()
		n.yelling = 0.0
		n.tilt = Vector3.ZERO
		_stand(Vector3(win.x, 0, win.y + 0.1), 0.0)
		n.thump(0.3)
		n.go("free")
		scene = ""
		game.mode = "play"
		game.grace = 1.6
		game.words.shout("word_phew", Vector3(win.x, 2.5, win.y + 0.4), 0.85, 0.9)
		game.hear("yum", -8, 0.0, 0.7)
		Sfx.music("escape" if game.chase else "house")
		Sfx.bed(0.12, 0.5, 0.3)
		follow(0.0)

func _casement(k: float) -> void:
	var w := game.house.window
	(w.CaseR as Node3D).rotation.y = 1.9 * k
	(w.CaseL as Node3D).rotation.y = -1.9 * k

## Waves goodbye, steps backwards and does not look where.
func _leave() -> void:
	var n := game.nick
	var h := game.house
	var x := h.hearth.x
	if hit(0.0):
		n.go("scene")
		n.vel = Vector2.ZERO
		_was = n.at
		game.hear("hoho", 2)
		glide(look(Vector3(x + (0.9 if not h.flip else -0.9), 2.9, 5.0), Vector3(x, 1.28, -2.0), 33.0), 0.8)
	n.waving = smoothstep(0.25, 0.4, s) * (1.0 - smoothstep(1.35, 1.45, s))
	if s < 0.95:
		n.at = _was.lerp(Vector2(x, -1.5), smoothstep(0.0, 0.35, s))
		n.face = lerp_angle(n.face, 0.0, 1.0 - exp(-_dt * 12.0))
	elif s < 2.0:
		_stand(Vector3(x, 0.05 * absf(sin(s * 13.0)) if s < 1.25 else 0.0, lerpf(-1.5, -1.9, smoothstep(0.95, 1.25, s))), 0.0)
		n.hot = smoothstep(1.45, 1.6, s)
	if hit(1.1):
		game.hear("fizz", 1)
	if s > 1.15 and s < 2.0 and fmod(s, 0.05) < _dt:
		game.words.smoulder(Vector3(x + randf_range(0.42, 0.72) * (1.0 if randf() < 0.5 else -1.0), randf_range(0.4, 0.8), -2.0))
	if hit(1.5):
		n.thump(-0.5)
		game.hear("gasp", 1, 0.0, 0.8)
	var fire := Vector3(x, 0.16, -2.74)
	if s >= 2.0:
		var k := clampf((s - 2.0) / 0.16, 0.0, 1.0)
		n.scale = Vector3(lerpf(1.0, 0.86, k), 1.0, lerpf(1.0, 0.7, k))
		if s < 2.16:
			_stand(_hop(Vector3(x, 0, -1.9), fire, k, 0.3), 0.0)
		else:
			_stand(fire + Vector3(0, 60.0 * pow(s - 2.16, 2), 0), 0.0)
			n.visible = n.up < 0.7
	if hit(2.16):
		h.fuel = 2.3
		game.hear("rise", 0)
		game.hear("whoa", 0, 0.0, 1.15)
		game.shake(0.6)
		game.words.soot(fire + Vector3(0, 0.3, 0.5), 18)
		h.jolt_all(0.3)
	if s > 2.16:
		h.fuel = move_toward(h.fuel, 1.0, _dt * 2.6)
	if hit(2.75):
		n.hot = 0.0
		n.scale = Vector3.ONE
		h.fuel = 1.0
		play("morning")

## What it was all for.
func _morning() -> void:
	var h := game.house
	var tree := h.tree_at
	var side := -1.0 if h.flip else 1.0
	if hit(0.0):
		game.nick.hide()
		Sfx.music("menu")
		game.hear("church", -10)
		for i in game.kids.size():
			var k := game.kids[i]
			var a := (-0.95 + 1.5 * i / maxf(1.0, game.kids.size() - 1.0)) * side if game.kids.size() > 1 else -0.35 * side
			k.at = h.push(tree + Vector2(sin(a), cos(a)) * (2.35 + 0.25 * (i % 2)), k.r)
			k.up = 0.0
			k.tilt = Vector3.ZERO
			k.vel = Vector2.ZERO
			k.face = 0.35 * sin(i * 2.0)
			k.path = PackedVector2Array()
			k.go("doze" if k.elder else "cheer")
			k.stride = i * 1.3
			if not k.elder:
				k.eyes("awake")
		glide(look(Vector3(tree.x - 2.6 * side, 4.1, tree.y + 9.6), Vector3(tree.x - 0.55 * side, 1.15, tree.y + 0.9), 30.0), 1.0)
	h.dawn = smoothstep(0.0, 0.8, s)
	h.dark = minf(h.dark, 1.0 - h.dawn)
	game.street.day(h.dawn)
	if hit(0.45):
		game.hear("cheer", 2)
	if hit(1.5):
		game.hear("giggle", 0)
	var n := 0  # everybody holds one up
	for k in game.kids:
		while n < game.gifts.size() and game.gifts[n].id == "teddy":
			n += 1
		if k.elder or n >= game.gifts.size():
			continue
		var g := game.gifts[n]
		n += 1
		if s > 0.2:
			g.where = "held"
			g.node.show()
			g.node.global_transform = k.model.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, k.crown() - 0.03, 0.02))
	if s > 0.4 and fmod(s, 0.42) < _dt:
		var k: Kiddo = game.kids[randi() % game.kids.size()]
		game.words.heart(k.global_position + Vector3(randf_range(-0.3, 0.3), 1.9, 0.3))
	if hit(3.3):
		play("close")

func _close() -> void:
	var n := game.nick
	var st := game.street
	if hit(0.0):
		glide(_street_view(), 2.0)
		game.hear("creak", 0)
		Sfx.bed(0.5, 0.0, 0.0)
	st.opening(1.0 - clampf(s / 1.8, 0.0, 1.0))
	if s < 1.6:  # and back to the night in question
		game.house.dawn = 1.0 - smoothstep(0.0, 1.4, s)
		st.day(game.house.dawn)
	if hit(1.75):
		_sort_outside(true)
		game.hear("pop", 3)
		game.words.soot(HOLE + Vector3(0, 0.4, 0), 14)
	if s >= 1.75:
		_stand(_hop(HOLE - Vector3(0, 0.6, 0), RIDGE, (s - 1.75) / 0.5, 1.9), 0.2)
		n.tilt.x = -TAU * clampf((s - 1.75) / 0.5, 0.0, 1.0)
	if hit(2.25):
		n.thump(0.5)
		n.tilt = Vector3.ZERO
		game.hear("clatter", -2)
		game.hear("hoho", 0)
		game.words.burst(RIDGE, "snow", 14, 2.6, 0.08)
	n.waving = smoothstep(2.4, 2.6, s)
	if s > 2.7:
		if game.number + 1 == Homes.LIST.size():
			play("end")
			return
		game.hints.aim(RIDGE + Vector3(0, 1.1, 0))
		game.hints.hole = 1.0 - smoothstep(2.7, 3.25, s)
	if hit(3.3):
		_next = game.number + 1
		play("on")

## The next house along, or the same one again.
func _on() -> void:
	if s < 0.25 and game.hints.hole > 0.0:
		game.hints.hole = maxf(0.0, game.hints.hole - _dt * 5.0)
		return
	game.build(_next)
	play("facade")

func _facade() -> void:
	var n := game.nick
	if hit(0.0):
		game.street.opening(0.0)
		game.hints.title = ""
		game.hints.title_a = 0.0
		_sort_outside(true)
		cut(_street_view())
		game.street.nudge(0.14)
		Sfx.music("street")
		Sfx.bed(0.5, 0.0, 0.0)
		game.hints.hole_at = Vector2(0.5, 0.45)
		game.hear("sleigh", 0)
	game.hints.hole = smoothstep(0.0, 0.6, s)
	_to = _street_view()
	_stand(RIDGE + Vector3(0, maxf(0.0, 7.0 - 16.0 * pow(maxf(0.0, s - 0.35), 2) * 1.6), 0), 0.2)
	if hit(0.88):
		n.thump(0.6)
		game.hear("clatter", 0)
		game.words.burst(RIDGE, "snow", 20, 3.0, 0.09)
		game.street.nudge(0.05)
	if hit(2.1):
		play("enter")

func _caught() -> void:
	var n := game.nick
	if hit(0.0):
		n.go("hug")
		game.hear("caught", 2)
		game.hear("cheer", 0)
		glide(look(Vector3(n.at.x * 0.7 + 1.8, 5.4, n.at.y + 9.6), Vector3(n.at.x, 1.35, n.at.y), 25.0), 0.7)
	var i := 0
	for k in game.kids:  # a photograph, for the album
		if k.elder:
			continue
		var a: float = [0.85, -0.85, 1.75, -1.75][i % 4]
		i += 1
		var to := n.at + Vector2(sin(a), cos(a)) * (0.62 if i < 3 else 0.95)
		if k.state != "cheer":
			k.go("cheer")
			k.eyes("awake")
			k.tilt = Vector3.ZERO
		k.up = maxf(0.0, k.up - _dt * 3.0)
		k.at = k.at.lerp(to, 1.0 - exp(-_dt * 7.0))
		k.look_along(Vector2(0.2, 1.0), 1.0 - exp(-_dt * 9.0))
	n.face = lerp_angle(n.face, 0.1, 1.0 - exp(-_dt * 8.0))
	n.up = 0.0
	n.vel = Vector2.ZERO
	n.tilt = Vector3.ZERO
	if hit(0.72):
		game.words.shout("word_caught", n.global_position + Vector3(0, 2.35, 0.2), 1.0, 60.0)
	if hit(1.15):
		game.hints.flash = 1.0
		game.hear("shutter", 2)
	if s > 1.7:
		game.hints.key = "use"
		game.hints.word = "Try again"
		game.hints.spot = n.global_position + Vector3(0, -0.45, 0.8)

func _again() -> void:
	if hit(0.0):
		game.hints.word = ""
		game.hints.aim(game.nick.global_position + Vector3(0, 1.2, 0))
		game.hear("whoosh", -6)
	game.hints.hole = 1.0 - smoothstep(0.0, 0.4, s)
	if s > 0.45:
		var kinder := [game.lull, game.lively, game.tries]
		game.build(game.number)
		game.lull = kinder[0]
		game.lively = kinder[1]
		game.tries = kinder[2]
		play("arrive")

## All five. He has earned it.
func _end() -> void:
	var st := game.street
	var n := game.nick
	if hit(0.0):
		Sfx.music("menu")
		game.hear("sleigh", 2)
	var k := clampf((s - 0.3) / 7.0, 0.0, 1.0)
	var at := Vector3(8.6, -0.1, 9.0).lerp(Vector3(5.4, 7.6, 4.0), smoothstep(0.0, 0.14, k)) if k < 0.14 else Vector3(5.4, 7.6, 4.0).lerp(Vector3(24.0, 17.5, -20.0), smoothstep(0.14, 1.0, k))
	st.sled.position = at
	st.sled.rotation = Vector3(0.12, deg_to_rad(118.0 if k > 0.12 else -62.0), 0.06 * sin(s * 2.0))
	for i in st.team.size():  # and they pull it, for once
		var ahead_ := Vector3(sin(st.sled.rotation.y), 0, cos(st.sled.rotation.y))
		var w := smoothstep(0.10, 0.20, k)
		var d := st.team[i]
		var to := at + ahead_ * (2.3 + 1.05 * i) + ahead_.cross(Vector3.UP) * (0.32 if i else -0.32) + Vector3(0, 0.10 + 0.12 * sin(s * 7.0 + i * 1.6), 0)
		d.position = (d.get_meta("home") as Vector3).lerp(to, w)
		d.rotation = Vector3(-0.16 * w * sin(s * 7.0 + i * 1.6), lerp_angle(deg_to_rad(d.get_meta("turn")), st.sled.rotation.y, w), 0)
	if s < 1.0:
		_stand(RIDGE, 0.4)
		n.waving = 1.0
	else:
		_stand(at + Vector3(0, 0.55, 0), 0.8)
		n.waving = 0.5 + 0.5 * sin(s * 2.0)
	if s > 1.0 and fmod(s, 0.05) < _dt:
		game.words.burst(at + Vector3(0, 0.2, 0), "star", 1, 1.0, 0.05, 2.0)
	game.hints.title = "Merry Christmas"
	game.hints.title_a = smoothstep(1.6, 2.6, s)
	if s > 2.4:
		game.hints.key = "use"
		game.hints.word = "More houses"
		game.hints.spot = Vector3(6.0, 0.05, 11.0)
	_to = _street_view()
