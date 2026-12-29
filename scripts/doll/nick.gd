class_name Nick
extends Doll
## Santa: a nutcracker with a full beard, a tight schedule and a very low pain threshold.

const PACE := 4.7
const DIVE := 9.0
var hat_on := true
var coat_on := true
var load_: Node3D  # the present on his head
var load_id := ""
var aching := false
var full := 0.0  # how close he is to screaming
var hold := 14.0
var spin := Vector3.ZERO
var vy := 0.0
var bounces := 0
var clingers: Array = []
var shakes := 0.0
var rump: Node3D  # the mousetrap, while it is still attached
var on_train: Snag
var dizzy := 0.0
var yelling := 0.0
var waving := 0.0
var hot := 0.0  # standing in the fire
var _coat := {}
var _vest := {}
var _blush: Array[ShaderMaterial] = []
var _blink := 2.0
var _step := 0
var _puff := 0.0
var _after := ""
var _head_back := 0.0
var _hat_up := 0.0
var _hat_v := 0.0

func setup(g: Evening) -> void:
	game = g
	house = g.house
	r = 0.40
	dress("santa")
	_blush = Toy.own(p.Head, "face__santa")
	var spare := Toy.model("santa_vest")
	var v := Toy.parts(spare)
	for n: String in ["Body", "ArmR", "ArmL", "ForeR", "ForeL", "LegR", "LegL"]:
		_coat[n] = _skin_of(p[n])
		_vest[n] = _skin_of(v[n])
	spare.free()
	rump = Toy.model("mousetrap")
	(p.Body as Node3D).add_child(rump)
	rump.scale = Vector3.ONE * 0.52
	rump.position = Vector3(0, 0.12, -0.52)
	rump.rotation = Vector3(-PI / 2 - 0.25, 0, 0)
	(Toy.parts(rump).Bar as Node3D).rotation.x = PI * 0.8
	(Toy.parts(rump).Cookie as Node3D).hide()
	rump.hide()
	hold = g.home.hold

func _skin_of(m: MeshInstance3D) -> Array:
	var out := [m.mesh]
	for i in m.mesh.get_surface_count():
		out.append(m.get_surface_override_material(i))
	return out

func _wear(set_: Dictionary) -> void:
	for n: String in set_:
		var m: MeshInstance3D = p[n]
		m.mesh = set_[n][0]
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, set_[n][i + 1])

func bare() -> bool:
	return not hat_on and not coat_on

## Takes off the next thing. Says what it was.
func strip() -> String:
	thump(0.4)
	if hat_on:
		hat_on = false
		(p.Hat as Node3D).hide()
		return "hat"
	coat_on = false
	_wear(_vest)
	return "coat"

func dress_again(what: String) -> void:
	if what == "hat":
		hat_on = true
		(p.Hat as Node3D).show()
		_hat_up = 0.8
	else:
		coat_on = true
		_wear(_coat)
	thump(0.3)

func busy() -> bool:
	return not state in ["free", "hug"]

func low() -> bool:
	return state in ["dive", "air"]

# ---------------------------------------------------------------- what happens to him
func step(dt: float, move: Vector2, dive: bool) -> void:
	t += dt
	if move.length() > 1.0:
		move = move.normalized()
	match state:
		"free":
			var top := PACE * (0.93 if load_ else 1.0) * (1.08 if aching else 1.0)
			if dizzy > 0.0:
				dizzy -= dt
				move = move.rotated(sin(t * 7.0) * 0.9) * 0.6
			var k := 16.0 if move != Vector2.ZERO else 20.0
			vel = vel.lerp(move * top, 1.0 - exp(-dt * k))
			_walk(dt)
			if move != Vector2.ZERO:
				look_along(move, 1.0 - exp(-dt * 16.0))
			if dive and dizzy <= 0.0:
				_leap(move)
		"dive":
			vel = ahead() * DIVE * (1.0 - smoothstep(0.16, 0.62, t))
			_walk(dt, t < 0.34)
			up = maxf(0.0, 0.34 * sin(clampf(t / 0.32, 0.0, 1.0) * PI))
			if house.bump != Vector2.ZERO and vel.length() > 4.0 and t > 0.05:
				game.knock(at, house.hit_soft)
				vel = Vector2.ZERO
				t = maxf(t, 0.5)
				thump(0.35)
			if t > 0.62:
				go("rise")
				vel = Vector2.ZERO
		"rise":
			up = 0.0
			if t > 0.2:
				go("free")
		"air":
			vy -= 17.0 * dt
			up += vy * dt
			at += vel * dt
			tilt += spin * dt
			at = house.push(at, r, up > 0.7)
			if house.bump != Vector2.ZERO and vel.length() > 1.5:
				vel = vel.bounce(house.bump) * 0.45
				game.knock(at, house.hit_soft)
				thump(0.4)
			if up <= 0.0:
				up = 0.0
				thump(0.5)
				if bounces > 0 and absf(vy) > 3.0:
					bounces -= 1
					vy = absf(vy) * 0.42
					vel *= 0.6
					spin *= 0.6
					game.hear("bonk", -4)
				else:
					game.landed()
					go("dazed")
		"dazed":
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-dt * 9.0))
			_walk(dt)
			tilt = tilt.lerp(Vector3.ZERO, 1.0 - exp(-dt * 13.0))
			if t > 0.62:
				tilt = Vector3.ZERO
				go("free")
				if _after == "ache":
					_after = ""
					ache()
		"slip":  # his feet have plans of their own
			if t < 0.75:
				vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-dt * 5.0))
			elif t - dt < 0.75:
				vel = ahead() * 8.2
				game.hear("slip", 2)
			_walk(dt)
			if t > 0.8 and house.bump != Vector2.ZERO:
				game.knock(at, house.hit_soft)
				launch(house.bump * 2.6, 4.2, Vector3(-7.0, 0, 0), 1)
			elif t > 1.55:
				launch(vel * 0.4, 4.0, Vector3(-9.0, 0, 0), 1)
		"ride":
			at = on_train.seat()
			face = on_train.heading()
			up = 0.66
			vel = Vector2.ZERO
			if t > 1.9 and house.clear_at(at + on_train.outward() * 1.2, r):
				var o := on_train.outward()
				on_train = null
				launch(o * 4.4, 5.2, Vector3(0, 9.0, 5.0), 1)
				game.hear("train_whistle", -4)
		"hug":
			vel = vel.lerp(move * 1.5, 1.0 - exp(-dt * 8.0))
			_walk(dt)
			if dive:
				shakes += 1.0
				thump(0.3)
				game.hear("mmf", -6, 0.2)
		"yell":  # too late
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-dt * 12.0))
			_walk(dt)
			if t > 1.25:
				go("free")
		"waltz", "scene":
			pass
	if aching and not state in ["scene"] and game.mode == "play":
		full = minf(1.0, full + dt / hold)

func _walk(dt: float, over := false) -> void:
	at = house.push(at + vel * dt, r, over)
	if house.bump != Vector2.ZERO and state == "free":
		vel -= house.bump * minf(0.0, vel.dot(house.bump))
	if up < 0.5 and house.kick(at, r, vel):
		game.hear("clunk", -10, 0.2)

func _leap(move: Vector2) -> void:
	if move != Vector2.ZERO:
		look_along(move)
	go("dive")
	thump(-0.2)
	game.hear("hup", -3, 0.1)
	game.hear("whoosh", -8)

func launch(v: Vector2, high: float, turn: Vector3, hops := 1) -> void:
	go("air")
	vel = v
	vy = high
	spin = turn
	bounces = hops
	up = maxf(up, 0.05)
	_hat_v = high * 0.75

## Something hurt. He gets to feel it once he has landed.
func hurt() -> void:
	_after = "ache"

func ache() -> void:
	if aching:
		full = minf(0.92, full + 0.2)
		return
	aching = true
	full = 0.0
	game.hear("mmf", 2)
	game.hurting()

func relief() -> void:
	aching = false
	full = 0.0
	rump.hide()

func carry(n: Node3D, id: String) -> void:
	load_ = n
	load_id = id
	thump(0.3)

func drop() -> Node3D:
	var n := load_
	load_ = null
	load_id = ""
	return n

## A lantern on his belt, for when the power goes.
func light_up() -> void:
	var n := Toy.model("lantern")
	(p.Body as Node3D).add_child(n)
	n.position = Vector3(0.46, 0.02, 0.22)
	n.scale = Vector3.ONE * 0.8
	var l := OmniLight3D.new()
	l.light_color = Color("ffc271")
	l.light_energy = 3.2
	l.omni_range = 7.0
	l.shadow_enabled = true
	l.light_cull_mask = 1
	l.shadow_caster_mask = 1
	l.position = Vector3(0.2, 2.1, 1.5)
	(p.Body as Node3D).add_child(l)
	Toy.side(self, 1)

func headache() -> void:  # the punch turned his head right round
	_head_back = 1.0

# ---------------------------------------------------------------- what it looks like
func looks(dt: float) -> void:
	yelling = maxf(0.0, yelling - dt)
	var speed := vel.length()
	var go_ := clampf(speed / 3.2, 0.0, 1.0)
	var was := stride
	stride += speed * dt * (3.3 if not aching else 4.2) + (dt * 46.0 if state == "slip" and t < 0.8 else 0.0)
	var s := sin(stride)
	var c := cos(stride)
	if state == "free" and floori(was / PI) != floori(stride / PI) and speed > 0.8:
		game.hear("step", -13, 0.12)
		game.words.dust(Vector3(at.x, 0.03, at.y) - Vector3(vel.x, 0, vel.y).normalized() * 0.25, 1, 0.09)
	var arms_r := Vector3(-0.1 - s * 0.7 * go_, 0, 0.42)
	var arms_l := Vector3(-0.1 + s * 0.7 * go_, 0, -0.42)
	var fore_r := Vector3(-0.35 - 0.3 * go_, 0, 0)
	var fore_l := fore_r
	var body := Vector3(0.10 * go_, 0.10 * s * go_, 0.095 * c * go_)
	var head := Vector3(-0.06 * go_, -0.08 * s * go_, -0.06 * c * go_)
	var leg := 0.75 * go_
	var brow := 0.0
	var wide := 1.0
	var jaw := 0.0
	var tilt_to := Vector3.ZERO
	var lift := absf(s) * 0.05 * go_
	match state:
		"dive":
			tilt_to = Vector3(PI / 2 * 0.95 * smoothstep(0.0, 0.14, t), 0, 0)
			arms_r = Vector3(-2.9, 0, 0.25)
			arms_l = Vector3(-2.9, 0, -0.25)
			fore_r = Vector3.ZERO
			fore_l = Vector3.ZERO
			head = Vector3(-0.75, 0, 0)
			brow = 0.4
			lift = 0.42 * smoothstep(0.0, 0.14, t)
			leg = 0.0
		"rise":
			tilt_to = Vector3(PI / 2 * (1.0 - smoothstep(0.0, 0.2, t)), 0, 0)
			lift = 0.42 * (1.0 - smoothstep(0.0, 0.2, t))
		"air", "ride":
			var w := sin(game.clock * 26.0) * 0.3
			arms_r = Vector3(-0.4 + w, 0, 2.0 + w)
			arms_l = Vector3(-0.4 - w, 0, -2.0 + w)
			fore_r = Vector3.ZERO
			fore_l = Vector3.ZERO
			wide = 1.45
			brow = 0.55
			jaw = 0.55
		"slip":
			var w := sin(game.clock * 31.0)
			arms_r = Vector3(w * 1.6, 0, 1.6)
			arms_l = Vector3(-w * 1.6, 0, -1.6)
			leg = 1.25 if t < 0.8 else 0.2
			body = Vector3(-0.32, 0, w * 0.12)
			wide = 1.45
			brow = 0.55
			jaw = 0.4
			if t > 0.8:
				tilt_to = Vector3(-0.35, 0, 0)
		"dazed":
			wide = 1.4
			brow = 0.5
			body = Vector3(0, 0, sin(t * 22.0) * 0.12 * (1.0 - t))
		"hug":
			var w := sin(game.clock * 13.0)
			arms_r = Vector3(-0.4, 0, 1.7 + w * 0.25)
			arms_l = Vector3(-0.4, 0, -1.7 + w * 0.25)
			body = Vector3(-0.12, w * 0.1, w * 0.09)
			wide = 1.35
			brow = 0.6
		"waltz":
			arms_r = Vector3(-1.5, 0, 0.35)
			arms_l = Vector3(-1.5, 0, -0.35)
			fore_r = Vector3.ZERO
			fore_l = Vector3.ZERO
			wide = 1.4
			brow = 0.5
			body = Vector3(0, 0, sin(t * 6.5) * 0.12)
	if load_ and not state in ["dive", "air"]:
		var w := 0.05 * sin(stride * 2.0) * go_
		arms_r = Vector3(-2.75 + w, 0, 0.42)
		arms_l = Vector3(-2.75 - w, 0, -0.42)
		fore_r = Vector3(-0.15, 0, -0.45)
		fore_l = Vector3(-0.15, 0, 0.45)
		head = Vector3(0.0, 0, 0.04 * s * go_)
	if aching and state in ["free", "rise", "scene"] and yelling <= 0.0:
		var q := sin(game.clock * 38.0) * 0.04 * full
		if not load_:
			arms_r = Vector3(-2.05 + q, 0, -0.35)
			arms_l = Vector3(-2.05 - q, 0, 0.35)
			fore_r = Vector3(-0.75, 0, -0.85)
			fore_l = Vector3(-0.75, 0, 0.85)
		head += Vector3(0.05 - 0.2 * full, q, q)
		body += Vector3(0.12, 0, q)
		wide = 1.25 + 0.35 * full
		brow = 0.6
		leg *= 1.35
		lift *= 2.0
	if waving > 0.0:
		arms_r = Vector3(-0.2, 0, 2.55 + 0.35 * sin(game.clock * 14.0)) * waving
		fore_r = Vector3(0, 0, 0.3 * sin(game.clock * 14.0))
		head = Vector3(-0.1, 0, 0.12 * waving)
		jaw = 0.35 * waving
	if hot > 0.0:
		var q := sin(game.clock * 44.0) * 0.07 * hot
		wide = 1.0 + 0.75 * hot
		brow = 1.0 * hot
		jaw = 0.85 * hot
		head = Vector3(-0.12 * hot, q, 0)
		arms_r = Vector3(-0.3, 0, 0.5 + 1.5 * hot + q * 3.0)
		arms_l = Vector3(-0.3, 0, -0.5 - 1.5 * hot + q * 3.0)
		lift = 0.10 * hot * absf(sin(game.clock * 15.0))
		body = Vector3(0, q, q)
		leg = 0.5 * hot
		s = sin(game.clock * 30.0)
	if yelling > 0.0:
		jaw = 1.0
		wide = 0.35
		brow = -0.5
		head = Vector3(-0.35, sin(game.clock * 60.0) * 0.03, sin(game.clock * 47.0) * 0.05)
		body = Vector3(-0.12, 0, 0)
		arms_r = Vector3(-0.2, 0, 1.9)
		arms_l = Vector3(-0.2, 0, -1.9)
	if _head_back > 0.0:
		if not state in ["air", "dazed"]:
			_head_back = maxf(0.0, _head_back - dt * 1.4)
		head.y = PI * ceilf(_head_back * 5.0) / 5.0
	pose("ArmR", arms_r)
	pose("ArmL", arms_l)
	pose("ForeR", fore_r)
	pose("ForeL", fore_l)
	pose("Body", body, Vector3(0, lift, 0))
	pose("Head", head)
	pose("LegR", Vector3(s * leg, 0, 0), Vector3(0, maxf(0.0, -c) * 0.10 * leg, 0))
	pose("LegL", Vector3(-s * leg, 0, 0), Vector3(0, maxf(0.0, c) * 0.10 * leg, 0))
	pose("Jaw", Vector3(-0.1, 0, 0) * jaw, Vector3(0, -0.23, 0.08) * jaw)
	pose("BrowR", Vector3(0, 0, -brow), Vector3(0, 0.03 * absf(brow), 0))
	pose("BrowL", Vector3(0, 0, brow), Vector3(0, 0.03 * absf(brow), 0))
	pose("HatTip", Vector3(-_sway.length() * 0.6, 0, -0.35 * c * go_))
	if state in ["dive", "rise"]:
		tilt = tilt.lerp(tilt_to, 1.0 - exp(-dt * 26.0))
	elif state == "slip":
		tilt = tilt.lerp(tilt_to, 1.0 - exp(-dt * 12.0))
	elif state in ["free", "hug", "ride", "waltz", "yell"]:
		tilt = tilt.lerp(Vector3.ZERO, 1.0 - exp(-dt * 16.0))
	_hat(dt)
	_face(dt, wide)
	settle(dt, 22.0)
	var swell := 1.0 + 0.10 * full * (1.0 if aching else 0.0)
	(p.Head as Node3D).scale = Vector3.ONE * lerpf((p.Head as Node3D).scale.x, swell, 1.0 - exp(-dt * 8.0))
	if load_:
		var up_ := Vector3(0, 1.70 + lift + 0.02 * absf(c) * go_, 0.02)
		if state in ["dive", "air"]:
			up_ = Vector3(0, 1.75, -0.1)
		load_.global_transform = model.global_transform * Transform3D(Basis.from_euler(Vector3(0, 0, 0.09 * s * go_)), up_)
	if aching and full > 0.25:
		_puff -= dt
		if _puff <= 0.0:
			_puff = lerpf(0.34, 0.06, full)
			for e: float in [-1.0, 1.0]:
				var ear := (p.Head as Node3D).global_transform * Vector3(e * 0.36, 0.27, 0)
				game.words.steam(ear, (model.global_transform.basis * Vector3(e, 0.5, 0)).normalized(), full)

func _hat(dt: float) -> void:
	var hat: Node3D = p.Hat
	_hat_v -= 13.0 * dt
	_hat_up += _hat_v * dt
	if _hat_up <= 0.0:
		_hat_up = 0.0
		_hat_v = 0.0
	var boil := 0.0
	if aching and full > 0.55:
		boil = (full - 0.55) * 0.22 * (1.0 + 0.6 * sin(game.clock * 41.0))
	if yelling > 0.0:
		boil = 0.5 + 0.12 * sin(game.clock * 50.0)
	hat.position = (_home.Hat as Vector3) + Vector3(0, _hat_up + boil, 0)
	hat.rotation.y = _hat_up * 4.0
	hat.scale.y = lerpf(hat.scale.y, 0.42 if load_ else 1.0, 1.0 - exp(-dt * 18.0))

func _face(dt: float, wide: float) -> void:
	_blink -= dt
	if _blink < 0.0:
		_blink = randf_range(1.6, 4.5)
	var shut := 0.12 if _blink < 0.1 and wide < 1.2 else wide
	var k := 1.0 - exp(-dt * 26.0)
	for e: Node3D in [p.EyeR, p.EyeL]:
		e.scale = e.scale.lerp(Vector3(minf(1.2, 0.8 + wide * 0.2) if wide > 0.5 else 1.0, shut, 1.0), k)
	for m in _blush:
		m.set_shader_parameter("rise", lerpf(-0.12, 0.62, full) if aching else (lerpf(-0.12, 0.45, hot) if hot > 0.0 else -1.0))
	(p.TacheR as Node3D).rotation.z = 0.10 * sin(game.clock * 30.0) * (full if aching else 0.0) - (0.35 if yelling > 0.0 else 0.0)
	(p.TacheL as Node3D).rotation.z = 0.10 * sin(game.clock * 27.0) * (full if aching else 0.0) + (0.35 if yelling > 0.0 else 0.0)
