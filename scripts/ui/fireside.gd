class_name Fireside
extends Node3D
## The main menu: Santa dozing by the fire, and three stockings on the mantel to choose from.

signal play

const MID := 0.95  # where the fireplace stands
const ITEMS := [["Play", "Three presents, one house,\nand some very clever children."], ["Options", "Sound and screen."], ["Quit", "Let him sleep."]]
const LOOK := Vector3(0.0, 1.93, 9.2)
const SOCK := 1.3
var at := 0
var busy := false
var _socks: Array[Dictionary] = []
var _cam: Camera3D
var _santa: Santa
var _fire: OmniLight3D
var _env: Environment
var _page: Page
var _menu: Menu
var _t := 0.0
var _mouse := Vector2.ZERO
var _leave := 0.0
var _snore := 2.0

func _ready() -> void:
	_light()
	_room()
	_things()
	_cam = Camera3D.new()
	_cam.fov = 29.0
	_cam.position = LOOK
	add_child(_cam)
	_cam.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	_page = Page.new()
	_page.home = self
	layer.add_child(Kit.full(_page))
	Sfx.music("menu")
	Sfx.bed(0.05, 0.6, 0.35)

func _light() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("0b0706")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("8a6a78")
	_env.ambient_light_energy = 0.16
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 1.1
	_env.tonemap_white = 6.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.55
	_env.glow_bloom = 0.02
	_env.glow_hdr_threshold = 1.2
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 0.94
	_env.ssao_enabled = true
	_env.ssao_radius = 0.8
	_env.ssao_intensity = 2.2
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_fire = _lamp(Vector3(MID, 0.62, 1.15), Color("ff9a55"), 4.4, 9.0)
	_fire.shadow_enabled = true
	_fire.shadow_blur = 2.0
	_fire.omni_attenuation = 1.15
	_lamp(Vector3(MID, 0.7, 0.1), Color("ff8236"), 1.6, 1.9)  # the inside of the hearth
	var key := SpotLight3D.new()  # a lamp somewhere behind us
	key.position = Vector3(-2.6, 4.6, 7.0)
	key.light_color = Color("ffc88e")
	key.light_energy = 5.0
	key.spot_range = 14.0
	key.spot_angle = 26.0
	key.spot_angle_attenuation = 1.6
	key.shadow_enabled = true
	key.shadow_blur = 2.5
	add_child(key)
	key.look_at(Vector3(MID + 0.1, 1.4, 0.4))
	var moon := SpotLight3D.new()  # a window we cannot see
	moon.position = Vector3(-7.6, 5.0, 5.2)
	moon.light_color = Color("7fa0ff")
	moon.light_energy = 16.0
	moon.spot_range = 16.0
	moon.spot_angle = 13.0
	moon.light_projector = _panes()
	add_child(moon)
	moon.look_at(Vector3(-2.9, 2.2, -0.4))

func _lamp(p: Vector3, c: Color, e: float, far: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = e
	l.omni_range = far
	l.light_specular = 0.4
	add_child(l)
	return l

## The shape moonlight has after coming through a sash window.
func _panes() -> Texture2D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var p := Vector2(x - 64, y - 64) / 64.0
			var d := maxf(absf(p.x) - 0.5, absf(p.y) - 0.66)
			d = maxf(d, 0.035 - absf(p.x))
			d = maxf(d, 0.03 - absf(p.y))
			img.set_pixel(x, y, Color.WHITE * smoothstep(0.025, -0.025, d))
	return ImageTexture.create_from_image(img)

func _room() -> void:
	var rail := Mats.textured("wood", Color("7a4a2c"), 0.5)
	var panel := Mats.textured("wood", Color("5d3521"), 0.5)
	House.slab(self, Vector3(-8, 0, -0.7), Vector3(8, 6, -0.5), Mats.textured("paper_living", Color("b9b3b4"), 0.95))
	House.slab(self, Vector3(-8, -0.1, -0.7), Vector3(8, 0, 9), Mats.textured("planks", Color("9a6238"), 0.42))
	House.slab(self, Vector3(-8, 0, -0.5), Vector3(8, 1.1, -0.44), panel)
	House.slab(self, Vector3(-8, 1.1, -0.5), Vector3(8, 1.2, -0.36), rail)
	House.slab(self, Vector3(-8, 0, -0.46), Vector3(8, 0.2, -0.38), rail)
	for i in 18:
		House.slab(self, Vector3(-7.6 + i * 0.86, 0.2, -0.45), Vector3(-7.5 + i * 0.86, 1.1, -0.4), rail)
	House.put(self, "hearth", Vector3(MID, 0, 0))
	Flame.hearth(self, Vector3(MID, 0.34, -0.12), 1.9, 1.12)
	House.put(self, "rug", Vector3(-0.5, 0.0, 3.1), 0, 1.7)

func _things() -> void:
	# On the mantel
	for x in [-1.12, 1.12]:
		House.put(self, "garland", Vector3(MID + x, 2.14, 0.6), 0, 1.12)
	for q: Array in [[-1.86, 1.15], [-1.52, 0.8], [1.62, 1.0], [1.95, 0.72]]:
		var c := House.put(self, "candle", Vector3(MID + q[0], 2.17, 0.4), q[0] * 90.0, 0.95)
		c.scale.y = 0.95 * q[1]
		var f := Flame.candle(0.2, q[0] * 3.0)
		f.position = Vector3(MID + q[0], 2.17 + 0.385 * 0.95 * q[1], 0.41)
		add_child(f)
	_lamp(Vector3(MID - 1.7, 2.85, 0.4), Color("ffb060"), 0.7, 2.2)
	_lamp(Vector3(MID + 1.78, 2.8, 0.4), Color("ffb060"), 0.6, 2.0)
	House.put(self, "nutcracker", Vector3(MID + 1.0, 2.16, 0.36), -14, 0.66)
	House.put(self, "cuckoo", Vector3(MID, 3.0, 0.3), 0, 1.0)
	# By the fire
	House.put(self, "armchair", Vector3(-2.75, 0, 0.95), 34, 1.16)
	House.put(self, "logs", Vector3(MID + 2.3, 0, 0.75), -10, 0.95)
	House.put(self, "puppy", Vector3(-0.75, 0.02, 2.0), 24, 0.86)
	House.put(self, "tree", Vector3(4.15, 0, 1.0), 30, 1.42)
	House.put(self, "gift_a", Vector3(3.3, 0, 2.5), 20, 0.95)
	House.put(self, "gift_c", Vector3(2.55, 0, 2.2), -24, 0.8)
	_lamp(Vector3(3.7, 2.0, 2.3), Color("ffb870"), 0.7, 3.4)
	_lamp(Vector3(-1.55, 1.75, 3.1), Color("ffbd85"), 1.5, 2.9)  # so we can see him sleep
	# Close to us
	House.put(self, "gift_b", Vector3(2.75, -0.1, 4.9), -20, 1.1)
	_santa = Santa.new()
	add_child(_santa)
	_santa.mode = "scene"
	_santa.pose = "doze"
	var seat := Node3D.new()
	seat.position = Vector3(-2.58, 0.34, 1.34)
	seat.rotation.y = deg_to_rad(38)
	add_child(seat)
	_santa.reparent(seat, false)
	(_santa._parts.Sack as Node3D).scale = Vector3.ONE * 0.001
	for i in 3:
		var n := House.put(self, "stocking", Vector3(MID + (i - 1) * 1.32 - 0.08, 2.02, 0.76), 0, SOCK)
		var tag := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.405, 0.166)
		tag.mesh = q
		var m := Mats.lit_paper(Kit.picture(self, Tag.new().setup(ITEMS[i][0]), Vector2(512, 210)))
		m.emission_energy_multiplier = 0.1
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		tag.material_override = m
		tag.position = Vector3(0.0, -0.115, 0.215)
		n.add_child(tag)
		var l := _lamp(Vector3(MID + (i - 1) * 1.3, 1.6, 1.75), Color("ffc27a"), 0.0, 1.7)
		_socks.append({node = n, light = l, tag = m, on = 0.0, sway = 0.0, push = 0.0, rect = Rect2()})
	var dust := CPUParticles3D.new()
	dust.mesh = Fx.dot_mesh()
	dust.amount = 70
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(4.0, 1.8, 1.2)
	dust.position = Vector3(0, 1.9, 2.2)
	dust.gravity = Vector3(0, 0.03, 0)
	dust.spread = 180.0
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.1
	dust.scale_amount_min = 0.008
	dust.scale_amount_max = 0.022
	dust.color = Color(1.0, 0.8, 0.5, 0.5)
	add_child(dust)
	var spit := CPUParticles3D.new()  # the odd spark up the chimney
	spit.mesh = Fx.dot_mesh()
	spit.amount = 7
	spit.lifetime = 1.3
	spit.position = Vector3(MID, 0.45, 0.05)
	spit.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spit.emission_box_extents = Vector3(0.6, 0.05, 0.1)
	spit.direction = Vector3.UP
	spit.spread = 14.0
	spit.gravity = Vector3(0, 0.5, 0)
	spit.initial_velocity_min = 0.4
	spit.initial_velocity_max = 0.9
	spit.scale_amount_min = 0.012
	spit.scale_amount_max = 0.024
	spit.color = Color(3.0, 1.3, 0.35, 1.0)
	add_child(spit)

func _process(dt: float) -> void:
	_t += dt
	_fire.light_energy = 4.4 * Flame.flicker(_t)
	_fire.position.x = MID + 0.05 * sin(_t * 7.3)
	_santa.step(dt, {})
	_santa.animate(dt)
	_snore -= dt
	if _snore < 0.0 and not busy:
		_snore = 5.2
		Sfx.play("snore", -17, 0.02)
	for i in _socks.size():
		var s := _socks[i]
		var on := i == at and _menu == null
		s.on = move_toward(s.on, 1.0 if on else 0.0, dt * 5.0)
		s.push += (-s.sway * 42.0 - s.push * 3.2) * dt
		s.sway += s.push * dt
		var n: Node3D = s.node
		var k: float = s.on * s.on * (3.0 - 2.0 * s.on)
		n.rotation.z = s.sway + sin(_t * 1.3 + i * 1.9) * 0.012
		n.rotation.x = -0.05 * k
		n.position.z = 0.76 + 0.13 * k
		n.scale = Vector3.ONE * (SOCK + 0.07 * k)
		(s.light as OmniLight3D).light_energy = 0.7 * k
		(s.tag as StandardMaterial3D).albedo_color = Color(0.56, 0.5, 0.46).lerp(Color.WHITE, k)
		var r := Rect2(_cam.unproject_position(n.global_position + Vector3(-0.34, 0.05, 0.2)), Vector2.ZERO)
		r = r.expand(_cam.unproject_position(n.global_position + Vector3(0.6, -1.3, 0.2)))
		s.rect = r.grow(8.0)
	var v := get_viewport().get_visible_rect().size
	var m := ((get_viewport().get_mouse_position() / v) * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	_mouse = _mouse.lerp(m, 1.0 - exp(-2.5 * dt))
	_leave = move_toward(_leave, 1.0 if busy else 0.0, dt / 1.15)
	var go := _leave * _leave * _leave
	# Pull back on narrow screens, so all three stockings stay in view.
	var back := maxf(0.0, 1.6 / maxf(0.5, v.x / v.y) - 0.9) * 5.0
	var p := LOOK + Vector3(_mouse.x * 0.16 + sin(_t * 0.21) * 0.05, -_mouse.y * 0.08 + sin(_t * 0.17) * 0.04, back)
	_cam.position = p.lerp(Vector3(MID, 0.8, 2.2), go)
	_cam.rotation = Vector3(-0.004, 0, 0)

func _choose(i: int) -> void:
	if busy or _menu:
		return
	at = i
	match i:
		0:
			busy = true
			Sfx.play("sleigh", -6)
			Sfx.music("")
			play.emit()
		1:
			Sfx.play("click", -4)
			_menu = Menu.new().setup("Options", Menu.options(_shut))
			_menu.back.connect(_shut)
			_page.get_parent().add_child(_menu)
		2:
			get_tree().quit()

func _shut() -> void:
	if _menu:
		_menu.close()
		_menu = null

func _pick(i: int) -> void:
	if i == at:
		return
	at = i
	_socks[i].push += 1.5
	Sfx.play("tick", -20, 0.0, 1.3)

func _unhandled_input(e: InputEvent) -> void:
	if busy or _menu or _t < 0.3:
		return
	if e is InputEventMouseMotion:
		for i in _socks.size():
			if (_socks[i].rect as Rect2).has_point(e.position):
				_pick(i)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in _socks.size():
			if (_socks[i].rect as Rect2).has_point(e.position):
				_choose(i)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_A, KEY_LEFT: _pick(maxi(0, at - 1))
			KEY_D, KEY_RIGHT: _pick(mini(2, at + 1))
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E: _choose(at)
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT: _pick(maxi(0, at - 1))
			JOY_BUTTON_DPAD_RIGHT: _pick(mini(2, at + 1))
			JOY_BUTTON_A, JOY_BUTTON_START: _choose(at)

## The name, and one line about whichever stocking is lit.
class Page extends Control:
	var home: Fireside
	var _k := 0.0
	var _line := 1.0
	var _last := 0
	func _process(dt: float) -> void:
		_k = move_toward(_k, 0.0 if home.busy or home._menu else 1.0, dt * (2.6 if home.busy or home._menu else 0.9))
		if _last != home.at:
			_last = home.at
			_line = 0.0
		_line = move_toward(_line, 1.0, dt * 3.5)
		queue_redraw()
	func _draw() -> void:
		var a := smoothstep(0.25, 1.0, _k)
		var x := 108.0
		var f := Kit.serif(620, 144, 100, 1)
		Kit.write(self, f, Vector2(x - 5, 158), "Bad Day", 128, Color(Kit.CREAM, a))
		Kit.write(self, f, Vector2(x, 249), "to be Santa", 82, Color(Kit.CREAM, a))
		draw_line(Vector2(x + 3, 283), Vector2(x + 300 * a, 283), Color(Kit.GOLD, 0.55 * a), 1.5, true)
		var rows: PackedStringArray = ITEMS[_last][1].split("\n")
		for i in rows.size():
			Kit.write(self, Kit.serif(420, 18), Vector2(x + 3, 320 + i * 31), rows[i], 24, Color(Kit.CREAM, 0.86 * a * _line))

## A woven name tape, sewn on at both ends.
class Tag extends Control:
	var _text := ""
	func setup(t: String) -> Tag:
		_text = t
		return self
	func _draw() -> void:
		draw_style_box(Kit.box(Color("e9dcc0"), 12), Rect2(6, 6, 500, 198))
		draw_texture_rect(preload("res://assets/textures/canvas.png"), Rect2(10, 10, 492, 190), true, Color(0.93, 0.87, 0.75, 0.55))
		for q in [[26, Kit.BERRY], [184, Kit.BERRY]]:
			for i in 21:
				draw_line(Vector2(24 + i * 22.6, q[0]), Vector2(37 + i * 22.6, q[0]), q[1], 5.0, true)
		var f := Kit.serif(680, 72, 100, 1)
		draw_string(f, Vector2(0, 105 + f.get_ascent(104) * 0.36), _text, HORIZONTAL_ALIGNMENT_CENTER, 512, 104, Color("40201c"))
