class_name Hud
extends CanvasLayer
## What the player sees over the game. Each piece appears when it is useful and fades once it is not.

signal again(quick: bool)
signal home

const EDGE := 40.0
static var real := false  # running as the game itself, so it may hold on to the mouse
var menu: Menu
var over := false
var _lv: Level
var _page := ""
var _air: ShaderMaterial
var _aside := Control.new()  # everything that steps aside for menus and photographs
var _ink: Ink
var _plate: Plate
var _candle: Candle
var _list: NiceList
var _plan: Plan
var _white: ColorRect
var _smudge := 0.0
var _flash := 0.0
var _dull := false

func setup(lv: Level) -> void:
	_lv = lv
	layer = 5
	_dull = DisplayServer.get_name() == "headless"
	if _dull:
		return
	var air := ColorRect.new()
	_air = ShaderMaterial.new()
	_air.shader = preload("res://scripts/ui/air.gdshader")
	air.material = _air
	add_child(Kit.full(air))
	add_child(Kit.full(_aside))
	_list = NiceList.new().setup_list(lv)
	_plate = Plate.new().setup_plate(lv)
	_candle = Candle.new().setup_candle(lv)
	_ink = Ink.new()
	_ink.hud = self
	_ink.lv = lv
	for c: Control in [_list, _plate, _candle]:
		_aside.add_child(c)
	_aside.add_child(Kit.full(_ink))
	_ink.make_icons()
	_white = ColorRect.new()
	_white.color = Color(1, 0.98, 0.94, 0)
	add_child(Kit.full(_white))

# ---------------------------------------------------------------- what the level tells it
func cookie_lost() -> void:
	if _plate:
		_plate.lost()

func cookie_back() -> void:
	if _plate:
		_plate.back()

func present_done(_s: Dictionary) -> void:
	if _list:
		_list.queue_redraw()

func headline(text: String) -> void:
	if _ink:
		_ink.head = text
		_ink.head_t = 0.0

func show_plan(def: Dictionary) -> void:
	if _dull:
		return
	_plan = Plan.new().setup(def)
	_aside.add_child(_plan)
	var v := _aside.size
	_plan.scale = Vector2.ONE * 0.86
	_plan.position = Vector2(v.x + 60.0, v.y * 0.5 - 300.0)
	_plan.rotation = 0.24
	var tw := _plan.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_plan, "position:x", v.x - 800.0, 0.55)
	tw.tween_property(_plan, "rotation", 0.035, 0.6)
	Sfx.play("paper", 0)

func hide_plan() -> void:
	if _plan == null:
		return
	var tw := _plan.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_plan, "position:y", -760.0, 0.4)
	tw.tween_property(_plan, "rotation", -0.2, 0.4)
	tw.chain().tween_callback(_plan.queue_free)
	_plan = null

func flash() -> void:
	_flash = 1.0

func smudge() -> void:
	_smudge = 1.0

func sync(dt: float) -> void:
	if _dull:
		return
	Kit.pad = _lv.pad
	var v := _aside.size
	_smudge = maxf(0.0, _smudge - dt * 0.42)
	_flash = maxf(0.0, _flash - dt * 2.4)
	_white.color.a = _flash
	_air.set_shader_parameter("indoor", _lv._indoor)
	_air.set_shader_parameter("smudge", smoothstep(0.0, 0.5, _smudge))
	_air.set_shader_parameter("aspect", v.x / v.y)
	var play := _lv.state in ["street", "deliver", "escape"] and not over
	_aside.modulate.a = move_toward(_aside.modulate.a, 0.0 if over else 1.0, dt * 5.0)
	var clear := play and _lv.santa.mode != "glass"  # when he hits the screen, everything makes room for his face
	_list.sync(dt, clear and _lv.inside)
	_plate.sync(dt, play, v)
	_candle.sync(dt, play and _lv.state == "escape", v)
	_ink.sync(dt, clear)
	if real:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu else Input.MOUSE_MODE_CONFINED_HIDDEN

# ---------------------------------------------------------------- pausing
func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START):
		pause()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and real and _lv and _lv.state != "over":
		pause()

func _exit_tree() -> void:
	if real:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func pause(page := "") -> void:
	if menu or over or _dull or _lv.state == "over":
		return
	get_tree().paused = true
	Sfx.muffle(true)
	if real:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu = Menu.new().setup("Paused", _pause_rows())
	menu.back.connect(_back)
	add_child(menu)
	if page == "options":
		_options()

func _pause_rows() -> Array:
	return [
		{text = "Carry on", act = resume},
		{text = "Options", act = _options},
		{text = "Start again", act = func(): _leave(again.emit.bind(_lv.state != "street"))},
		{text = "Back to the fireside", act = func(): _leave(home.emit)},
	]

func _options() -> void:
	_page = "options"
	menu.turn_to("Options", Menu.options(_back))

func _back() -> void:
	if _page == "options":
		_page = ""
		menu.turn_to("Paused", _pause_rows(), 1)
	else:
		resume()

func resume() -> void:
	if menu == null:
		return
	menu.close()
	menu = null
	Sfx.muffle(false)
	get_tree().paused = false

func _leave(then: Callable) -> void:
	Sfx.muffle(false)
	Settings.save()
	then.call()

# ---------------------------------------------------------------- how it went
func show_result(r: Dictionary) -> void:
	over = true
	if _dull:
		return
	var v := _aside.size
	var card: Control
	var facts := []
	var clock := "%d:%02d" % [int(r.time) / 60, int(r.time) % 60]
	if r.won:
		facts = [["Time", clock], ["Cookies left", "%d of %d" % [r.cookies, r.full]], ["Traps switched off", str(r.fixed)], ["Candy canes", "%d of %d" % [r.candy, r.candy_total]]]
		if r.tossed > 0:
			facts.insert(3, ["Presents thrown in", str(r.tossed)])
		menu = Menu.new().setup("Delivered", [{text = "Play again", act = func(): again.emit(false)}, {text = "Back to the fireside", act = home.emit}], facts)
		menu.note = "Three presents, three kids who asked for them." if r.wrong == 0 else "Three presents, on the %s guess." % (["second", "third", "fourth", "fifth"][r.wrong - 1] if r.wrong < 5 else "umpteenth")
		card = Cards.Paper.new().setup(r.photo, r.worst, v.y * 0.9)
	else:
		_aside.hide()
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		_aside.show()
		var tex: Texture2D = null
		if img:
			var s := img.get_size()
			var side := mini(int(s.y * 0.86), s.x)
			img = img.get_region(Rect2i((s.x - side) / 2, int(s.y * 0.07), side, side))
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
		flash()
		facts = [["Presents delivered", "%d of %d" % [r.delivered, r.total]], ["Time", clock]]
		menu = Menu.new().setup("Caught", [{text = "Try again", act = func(): again.emit(true)}, {text = "Back to the fireside", act = home.emit}], facts)
		menu.note = Houses.MISCHIEF.get(r.cause, "So close") + "." + ("\nYou get an extra cookie for the next try." if r.full < Level.COOKIES + 2 else "")
		card = Cards.Snap.new().setup(tex, "We got him!!!", v.y * 0.78)
	menu.reach = 0.72
	add_child(menu)
	add_child(card)
	card.position = Vector2(v.x * 0.715, v.y * 0.5) - card.pivot_offset
	var end := card.scale
	var tw := card.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if r.won:  # it spins in, the way front pages do in old films
		card.scale = end * 0.03
		card.rotation = -TAU * 1.5
		tw.tween_property(card, "scale", end, 0.8)
		tw.tween_property(card, "rotation", 0.035, 0.9)
		tw.chain().tween_callback(func(): Sfx.play("paper", 2))
		Sfx.play("whoosh", -2)
	else:
		card.position.y += v.y
		card.rotation = 0.5
		tw.tween_property(card, "position:y", card.position.y - v.y, 0.6).set_delay(0.15)
		tw.tween_property(card, "rotation", 0.05, 0.75).set_delay(0.15)
		Sfx.play("paper", -2)

# ---------------------------------------------------------------- objects
## Three names, and what each letter asked for, once he has seen it.
class NiceList extends Plan:
	const PAGE := Vector2(250, 262)
	var lv: Level
	var seen := {}
	var _in := 0.0
	func setup_list(level: Level) -> NiceList:
		lv = level
		size = PAGE
		scale = Vector2.ONE * 0.9
		modulate = Color(0.95, 0.91, 0.84)
		pivot_offset = Vector2(PAGE.x * 0.5, 0)
		mouse_filter = MOUSE_FILTER_IGNORE
		return self
	func sync(dt: float, on: bool) -> void:
		_in = move_toward(_in, 1.0 if on else 0.0, dt * 2.2)
		var k := _in * _in * (3.0 - 2.0 * _in)
		visible = _in > 0.0
		position = Vector2(EDGE - 4.0, lerpf(-PAGE.y - 40.0, 30.0, k))
		rotation = -0.035 + (1.0 - k) * 0.12
		if not on:
			return
		for s: Dictionary in lv._spots:
			var p: Vector3 = (s.page as Node3D).global_position
			if not seen.has(s.who) and absf(p.x - lv.santa.at.x) < 3.3 and absf(p.y - lv.santa.at.y - 1.6) < 2.0:
				seen[s.who] = true
				Sfx.play("scratch", -10, 0.1)
				queue_redraw()
	func _draw() -> void:
		_rng.seed = 5
		draw_style_box(Kit.box(Color("f3ead6"), 3, Color.TRANSPARENT, 0, 0.5), Rect2(Vector2.ZERO, PAGE))
		draw_texture_rect(PAPER, Rect2(Vector2.ZERO, PAGE), true, Color(1.0, 0.96, 0.88, 0.8))
		var f := Kit.hand(700)
		draw_string(f, Vector2(22, 50), "Nice list", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Kit.BERRY)
		draw_line(Vector2(22, 62), Vector2(176, 60), Color(Kit.BERRY, 0.5), 2.0, true)
		for i in lv._spots.size():
			var s: Dictionary = lv._spots[i]
			var y := 104.0 + i * 58.0
			draw_string(f, Vector2(26, y), s.who, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(Kit.INK, 0.45 if s.done else 1.0))
			if seen.has(s.who) or s.done:
				draw_set_transform(Vector2(166, y - 10.0), 0.0, Vector2.ONE * 0.36)
				call("_" + s.want)
				draw_set_transform(Vector2.ZERO)
			else:
				draw_string(f, Vector2(154, y), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(Kit.INK, 0.4))
			if s.done:
				_line([Vector2(202, y - 14), Vector2(212, y - 2), Vector2(232, y - 32)], CRAYONS[2], 6.0)
				_line([Vector2(22, y - 10), Vector2(26 + Kit.wide(f, s.who, 40) + 6, y - 14)], Color(Kit.INK, 0.8), 3.5)
		draw_circle(Vector2(PAGE.x * 0.5 + 1.5, 13), 8.0, Color(Kit.DUSK, 0.35), true, -1, true)
		draw_circle(Vector2(PAGE.x * 0.5, 10), 8.0, Kit.BERRY, true, -1, true)
		draw_circle(Vector2(PAGE.x * 0.5 - 2.5, 7.5), 2.4, Color(1, 0.8, 0.78, 0.8), true, -1, true)

## His cookies, on a real plate. A hit costs one, and it goes everywhere.
class Plate extends TextureRect:
	const SEATS := [Vector3(-0.31, 0, -0.27), Vector3(0.33, 0, -0.22), Vector3(-0.3, 0, 0.33), Vector3(0.34, 0, 0.32), Vector3(-0.02, 0.1, 0.02), Vector3(0.08, 0.2, -0.04)]
	const SHOW := Vector2(248, 158)
	var lv: Level
	var _still: Still
	var _cookies: Array[Node3D] = []
	var _crumbs: Array[Dictionary] = []
	var _shake := 0.0
	var _drop := -1
	var _drop_t := 1.0
	var _in := 0.0
	func setup_plate(level: Level) -> Plate:
		lv = level
		mouse_filter = MOUSE_FILTER_IGNORE
		expand_mode = EXPAND_IGNORE_SIZE
		size = SHOW
		_still = Still.new().setup(Vector2i(SHOW * 2.0), 20.0).look(Vector3(0, 2.7, 5.2), Vector3(0, 0.1, 0))
		add_child(_still)
		_still.root.add_child(Mats.model("plate"))
		for i in SEATS.size():
			var c := Mats.model("cookie")
			c.scale = Vector3.ONE * 0.62
			c.position = SEATS[i] + Vector3(0, 0.17, 0)
			c.rotation = Vector3(-PI * 0.5 + 0.05 * sin(i * 2.0), 0, i * 1.9)
			c.visible = i < lv.cookies
			_still.root.add_child(c)
			_cookies.append(c)
		texture = _still.get_texture()
		return self
	func lost() -> void:
		var c := _cookies[clampi(lv.cookies, 0, 5)]
		c.hide()
		_shake = 1.0
		_still.wake(1.4)
		for i in 9:
			var b := MeshInstance3D.new()
			var m := SphereMesh.new()
			m.radius = randf_range(0.03, 0.09)
			m.height = m.radius * 1.5
			m.radial_segments = 8
			m.rings = 5
			b.mesh = m
			b.material_override = Mats.plain([Color("b97a3c"), Color("cf9450"), Color("4a2a18")][i % 3], 0.9)
			b.position = c.position + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
			_still.root.add_child(b)
			_crumbs.append({node = b, v = Vector3(randf_range(-1.6, 1.6), randf_range(1.6, 3.4), randf_range(-0.6, 0.9)), t = 1.2})
	func back() -> void:
		_drop = clampi(lv.cookies - 1, 0, 5)
		_drop_t = 0.0
		_cookies[_drop].show()
		_still.wake(1.4)
	func sync(dt: float, on: bool, v: Vector2) -> void:
		_in = move_toward(_in, 1.0 if on else 0.0, dt * 2.0)
		var k := _in * _in * (3.0 - 2.0 * _in)
		visible = _in > 0.0
		position = Vector2(EDGE - 22.0, v.y - (SHOW.y + 14.0) * k)
		_shake = maxf(0.0, _shake - dt * 1.3)
		rotation = sin(_shake * 34.0) * _shake * _shake * 0.1
		pivot_offset = Vector2(SHOW.x * 0.5, SHOW.y)
		if _drop >= 0:
			_drop_t += dt
			var y := 1.5 * pow(maxf(0.0, 1.0 - _drop_t * 3.0), 2.0) + 0.16 * absf(sin((_drop_t - 0.33) * 9.0)) * exp(-(_drop_t - 0.33) * 6.0) * float(_drop_t > 0.33)
			_cookies[_drop].position.y = SEATS[_drop].y + 0.17 + y
			if _drop_t > 1.2:
				_drop = -1
		for e: Dictionary in _crumbs.duplicate():
			e.t -= dt
			e.v.y -= 11.0 * dt
			(e.node as Node3D).position += e.v * dt
			if e.t <= 0.0:
				(e.node as Node3D).queue_free()
				_crumbs.erase(e)

## The candle that burns down while everyone wakes up.
class Candle extends TextureRect:
	const SHOW := Vector2(150, 300)
	var lv: Level
	var _still: Still
	var _wax: Node3D
	var _flame: MeshInstance3D
	var _light: OmniLight3D
	var _in := 0.0
	var _t := 0.0
	func setup_candle(level: Level) -> Candle:
		lv = level
		mouse_filter = MOUSE_FILTER_IGNORE
		expand_mode = EXPAND_IGNORE_SIZE
		size = SHOW
		pivot_offset = Vector2(SHOW.x * 0.5, 0)
		_still = Still.new().setup(Vector2i(SHOW * 2.0), 18.0).look(Vector3(0.0, 1.05, 4.0), Vector3(0.0, 0.52, 0))
		add_child(_still)
		_still.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var gone := ShaderMaterial.new()
		gone.shader = Shader.new()
		gone.shader.code = "shader_type spatial;\nvoid fragment() { discard; }"
		for part in 2:  # the holder keeps its shape while the wax shrinks
			var n := Mats.model("candle")
			_still.root.add_child(n)
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					if (mi.mesh.surface_get_material(i).resource_name == "brass") != (part == 0):
						mi.set_surface_override_material(i, gone)
			if part == 1:
				_wax = n
		_flame = Flame.candle(0.3, 2.0)
		_still.root.add_child(_flame)
		_light = OmniLight3D.new()
		_light.light_color = Color("ffb35c")
		_light.omni_range = 1.6
		_still.root.add_child(_light)
		texture = _still.get_texture()
		return self
	func sync(dt: float, on: bool, v: Vector2) -> void:
		_t += dt
		var was := _in
		_in = move_toward(_in, 1.0 if on else 0.0, dt * 2.0)
		visible = _in > 0.0
		if (was > 0.0) != (_in > 0.0):
			_still.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _in > 0.0 else SubViewport.UPDATE_DISABLED
		if _in <= 0.0:
			return
		var k := _in * _in * (3.0 - 2.0 * _in)
		position = Vector2(v.x - SHOW.x - EDGE + 10.0, lerpf(-SHOW.y, 14.0, k))
		var left := clampf(lv.escape_left / lv.escape_all, 0.0, 1.0)
		var tall := lerpf(0.22, 2.05, left)
		_wax.scale.y = tall
		_wax.position.y = 0.03 * (1.0 - tall)
		var top := 0.03 + 0.355 * tall
		_flame.position = Vector3(0, top, 0.02)
		_flame.scale = Vector3.ONE * (1.0 if lv.escape_left > 4.0 else 0.72 + 0.28 * sin(_t * 21.0))
		_light.position = Vector3(0.0, top + 0.12, 0.16)
		_light.light_energy = 1.1 * Flame.flicker(_t)

# ---------------------------------------------------------------- ink
## Everything flat: prompts, the aim, what is in the sack, and what people say.
class Ink extends Control:
	var hud: Hud
	var lv: Level
	var head := ""
	var head_t := 99.0
	var _t := 0.0
	var _dt := 0.0
	var _play := 0.0
	var _offer := {}
	var _offer_k := 0.0
	var _ask := {}
	var _ask_k := 0.0
	var _hint: Array = []
	var _hint_k := 0.0
	var _stock_k := 0.0
	var _snow_k := 0.0
	var _point_k := 0.0
	var _goal := {}
	var _aim_k := 0.0
	var _icons := {}
	var _lift := {}
	func make_icons() -> void:
		for g: String in Hands.GIFTS:
			var s := Still.new().setup(Vector2i(224, 224), 15.5).look(Vector3(0.7, 1.35, 4.1), Vector3(0, 0.5, 0))
			add_child(s)
			var n := Mats.model(Hands.MODELS[g])
			n.rotation_degrees = {"guitar": Vector3(0, -18, -24), "dino": Vector3(0, 62, 0), "bike": Vector3(0, -14, 0)}[g]
			n.position = {"guitar": Vector3(-0.22, 0.0, 0), "dino": Vector3(0, 0.05, 0), "bike": Vector3(0, 0.08, 0)}[g]
			n.scale = Vector3.ONE * {"guitar": 0.92, "dino": 0.98, "bike": 0.94}[g]
			s.root.add_child(n)
			_icons[g] = s.get_texture()
			_lift[g] = 0.0
	func sync(dt: float, play: bool) -> void:
		_t += dt
		_dt = dt
		head_t += dt
		_play = move_toward(_play, 1.0 if play else 0.0, dt * 4.0)
		queue_redraw()
	func _to(p: Vector3) -> Vector2:
		return Vector2(-999, -999) if lv._cam.is_position_behind(p) else lv._cam.unproject_position(p)
	func _draw() -> void:
		var soft := preload("res://assets/textures/dot.png")  # quiet corners for the plate and the sack to sit in
		draw_texture_rect(soft, Rect2(-260, size.y - 270, 660, 520), false, Color(Kit.DUSK, 0.5 * _play))
		draw_texture_rect(soft, Rect2(size.x - 480, size.y - 300, 760, 560), false, Color(Kit.DUSK, 0.5 * _play * maxf(_stock_k, _snow_k * 0.7)))
		_warnings()
		_pointer()
		_talk()
		_prompt()
		_stock()
		_aim()
		_hints()
		_asking()
		_headline()
		if lv.state == "escape" and lv.escape_left < 6.0:
			var n := str(maxi(0, ceili(lv.escape_left)))
			var beat := 1.0 - fposmod(lv.escape_left, 1.0)
			Kit.write(self, Kit.serif(700, 72, 100, 1), Vector2(size.x - EDGE - 65.0, 370.0), n, int(56 + 10.0 * maxf(0.0, 1.0 - beat * 4.0)), Color(Kit.CREAM, _play), 0)

	## A small red dot with a mark in it, over anything about to go off.
	func _warnings() -> void:
		if not lv.state in ["street", "deliver", "escape"]:
			return
		for tr in (lv.traps_in if lv.inside else lv.traps_out):
			if tr.warn <= 0.02 or tr.off:
				continue
			var p := _to(Vector3(tr.at.x, tr.at.y + tr.warn_up, 0.4))
			if p.x < -30.0 or p.x > size.x + 30.0:
				continue
			p += Vector2(sin(_t * 47.0), cos(_t * 39.0)) * 3.0 * tr.warn
			var r := 17.0 * minf(1.0, tr.warn * 4.0) * (0.9 + 0.3 * tr.warn)
			draw_circle(p + Vector2(0, 3), r + 1.5, Color(Kit.DUSK, 0.35), true, -1, true)
			draw_circle(p, r, Kit.BERRY.lerp(Color("e2323f"), tr.warn), true, -1, true)
			draw_arc(p, r - 1.0, 0, TAU, 32, Color(Kit.CREAM, 0.9), 2.0, true)
			var f := Kit.serif(900, 24, 0)
			var px := int(r * 1.5)
			draw_string(f, p + Vector2(-Kit.wide(f, "!", px) * 0.5, px * 0.36), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Kit.CREAM)

	## Points at the next thing to do when it is off the side of the screen.
	func _pointer() -> void:
		var g := lv.goal() if lv.state in ["street", "deliver", "escape"] else {}
		var on := false
		if not g.is_empty():
			var q := _to(g.at)
			on = q.x < 20.0 or q.x > size.x - 20.0
			if on:
				_goal = g
				_goal.side = 1.0 if q.x > size.x * 0.5 else -1.0
				_goal.y = clampf(q.y, 330.0, size.y - 250.0)
		_point_k = move_toward(_point_k, 1.0 if on else 0.0, _dt * 3.0)
		if _point_k <= 0.0 or _goal.is_empty():
			return
		var side: float = _goal.side
		var x := (size.x - EDGE if side > 0.0 else EDGE) + side * sin(_t * 4.0) * 4.0
		var y: float = _goal.y
		var a := _point_k * _play
		for i in 2:
			draw_polyline([Vector2(x - side * 12.0, y - 15.0) + Vector2(0, 2 - i * 2), Vector2(x, y) + Vector2(0, 2 - i * 2), Vector2(x - side * 12.0, y + 15.0) + Vector2(0, 2 - i * 2)], Color(Kit.DUSK, 0.6 * a) if i == 0 else Color(Kit.GOLD, a), 6.0 - i * 2.0, true)
		Kit.write(self, Kit.serif(560, 24), Vector2(x - side * 28.0, y + 8.0), _goal.text, 25, Color(Kit.CREAM, a), int(side))

	func _pill(r: Rect2, a: float) -> void:
		draw_style_box(Kit.box(Color(Kit.DUSK, 0.62 * a), r.size.y * 0.5), r)

	## What the use key would do right here.
	func _prompt() -> void:
		var o := lv.hands.offer
		if not o.is_empty():
			_offer = o
		_offer_k = move_toward(_offer_k, 1.0 if not o.is_empty() and _play > 0.5 else 0.0, _dt * 8.0)
		if _offer_k <= 0.0 or _offer.is_empty():
			return
		var a := _offer_k
		var f := Kit.serif(560, 24)
		var held: bool = _offer.time > 0.0
		var text: String = _offer.text
		if held:
			text = "Hold to " + text.left(1).to_lower() + text.substr(1)
		var w := 34.0 + 14.0 + Kit.wide(f, text, 25)
		var p := _to(_offer.at)
		p.x = clampf(p.x, w * 0.5 + 30.0, size.x - w * 0.5 - 30.0)
		var hat := _to(Vector3(lv.santa.at.x, lv.santa.at.y + 2.35, lv.santa.lane))
		if absf(p.x - hat.x) < w * 0.5 + 60.0 and p.y > hat.y - 200.0:  # never across his face
			p.y = minf(p.y, hat.y)
		p.y = clampf(p.y, 90.0, size.y - 120.0) + (1.0 - a) * 8.0
		var x := p.x - w * 0.5
		_pill(Rect2(x - 14.0, p.y - 26.0, w + 34.0, 52.0), a)
		if held:
			draw_arc(Vector2(x + 17, p.y), 23.0, 0, TAU, 40, Color(Kit.CREAM, 0.2 * a), 3.5, true)
			if lv.hands.using > 0.0:
				draw_arc(Vector2(x + 17, p.y), 23.0, -PI * 0.5, -PI * 0.5 + TAU * minf(1.0, lv.hands.using), 40, Color(Kit.GOLD, a), 4.5, true)
		Kit.key(self, Vector2(x + (3.0 if held else 0.0), p.y), "use", a, 28.0 if held else 34.0, minf(1.0, lv.hands.using * 6.0) if held else 0.0)
		Kit.write(self, f, Vector2(x + 50.0, p.y + 8.5), text, 25, Color(Kit.CREAM, a), -1, 0.4)
		if lv.hands.is_gift(lv.hands.held) and lv.hands.gifts_left().size() > 1 and text.begins_with("Put"):
			var g := Kit.serif(480, 18)
			var w2 := 26.0 + 10.0 + Kit.wide(g, "Try another", 20)
			var y := p.y + 46.0
			_pill(Rect2(p.x - w2 * 0.5 - 12.0, y - 19.0, w2 + 28.0, 38.0), a * 0.8)
			Kit.key(self, Vector2(p.x - w2 * 0.5, y), "next", a, 25.0)
			Kit.write(self, g, Vector2(p.x - w2 * 0.5 + 37.0, y + 7.0), "Try another", 20, Color(Kit.CREAM, a * 0.9), -1, 0.4)

	## What he is carrying: presents, and how many snowballs are left.
	func _stock() -> void:
		var h := lv.hands
		var left := h.gifts_left()
		_stock_k = move_toward(_stock_k, 1.0 if lv.inside and not left.is_empty() and lv.state == "deliver" else 0.0, _dt * 3.0)
		_snow_k = move_toward(_snow_k, 1.0 if h.snow > 0 or h.dry > 0.0 else 0.0, _dt * 3.0)
		var a := _snow_k * _play
		var x := size.x - EDGE
		if a > 0.0:
			var y := size.y - EDGE - 2.0
			for i in Hands.POCKET:
				var p := Vector2(x - 11.0 - i * 26.0, y) + Vector2(sin(h.dry * 40.0) * h.dry * 5.0, 0)
				var full := i < h.snow
				draw_circle(p + Vector2(0, 2), 10.0, Color(Kit.DUSK, 0.45 * a), true, -1, true)
				if full:
					draw_circle(p, 9.5, Color(0.72, 0.79, 0.92, a), true, -1, true)
					draw_circle(p + Vector2(-1.4, -1.6), 7.6, Color(0.98, 0.99, 1.0, a), true, -1, true)
				else:
					draw_arc(p, 8.5, 0, TAU, 28, Color(Kit.CREAM, 0.5 * a), 1.6, true)
			Kit.key(self, Vector2(x - Hands.POCKET * 26.0 - 32.0, y), "throw", a, 32.0)
		a = _stock_k * _play
		if a <= 0.0:
			return
		var base := size.y - EDGE - 26.0 - 30.0
		x -= 40.0
		for i in range(left.size() - 1, -1, -1):
			var g: String = left[i]
			_lift[g] = move_toward(_lift[g], 1.0 if g == h.held else 0.0, _dt * 7.0)
			var k: float = _lift[g]
			var s := 88.0 + 24.0 * k
			var p := Vector2(x, base - 36.0 - 8.0 * k)
			if k > 0.0:
				draw_line(Vector2(x - 24.0 * k, base + 14.0), Vector2(x + 24.0 * k, base + 14.0), Color(Kit.GOLD, a * k), 3.0, true)
			draw_texture_rect(_icons[g], Rect2(p - Vector2(s, s) * 0.5 + Vector2(0, 4), Vector2(s, s)), false, Color(0, 0, 0, 0.35 * a))
			draw_texture_rect(_icons[g], Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, a * lerpf(0.72, 1.0, k)))
			x -= 88.0
		Kit.key(self, Vector2(x + 6.0, base - 34.0), "next", a, 32.0)

	## Where a throw would go: a ring at the mouse, and a dotted path while the button is down.
	func _aim() -> void:
		var h := lv.hands
		var can := _play > 0.5 and lv.santa.mode == "play" and (not lv.pad or h.aiming)
		_aim_k = move_toward(_aim_k, 1.0 if can else 0.0, _dt * 8.0)
		if _aim_k <= 0.0:
			return
		var ready := h.snow > 0 or h.held != ""
		var c := Kit.GOLD if lv.lock and ready else Kit.CREAM
		var p := _to(lv.lock_at if lv.lock and ready else h.aim) if lv.lock or lv.pad else lv.mouse
		if h.aiming and ready:
			var from := h.hand()
			var v := h.launch(from, h.aim, h.held != "")
			var far := Vector2(h.aim.x - from.x, h.aim.y - from.y).length()
			var last := from
			var gone := 0.0
			for i in 60:
				var t := 0.016 * (i + 1)
				var q := from + v * t - Vector3(0, 0.5 * Hands.G * t * t, 0)
				gone += q.distance_to(last)
				last = q
				if gone > 0.42:
					gone = 0.0
					var k := q.distance_to(from) / maxf(0.1, far)
					if k > 1.06:
						break
					draw_circle(_to(q) + Vector2(0, 1.5), 5.8 - 2.2 * k, Color(Kit.DUSK, 0.45 * _aim_k), true, -1, true)
					draw_circle(_to(q), 5.0 - 2.2 * k, Color(c, (0.95 - 0.35 * k) * _aim_k), true, -1, true)
		var r := 12.0 + (5.0 if lv.lock and ready else 0.0) - (3.0 if h.aiming else 0.0) + 5.0 * h.dry
		var a := _aim_k * (1.0 if ready else 0.45)
		draw_arc(p, r, 0, TAU, 36, Color(Kit.DUSK, 0.55 * a), 5.0, true)
		draw_arc(p, r, 0, TAU, 36, Color(c, a), 2.4, true)
		if ready:
			draw_circle(p, 3.6, Color(Kit.DUSK, 0.5 * a), true, -1, true)
			draw_circle(p, 2.4, Color(c, a), true, -1, true)

	func _hints() -> void:
		var now: Array = []
		var h := lv.hands
		if _play > 0.5:
			if lv.state == "street" and not lv.santa.hat_on and h.thrown == 0:
				now = [["throw", "Hold to aim, let go to throw"]]
			elif lv.state == "street" and not lv.again and lv.santa.at.x < 5.0:
				now = [["move", "Move"], ["jump", "Jump"]]
			elif lv.state == "deliver" and h.swaps == 0 and lv.clock > 1.6:
				now = [["next", "Look in the sack"]]
		if not now.is_empty() and _hint != now and _hint_k <= 0.0:
			_hint = now
		_hint_k = move_toward(_hint_k, 1.0 if now == _hint and not now.is_empty() else 0.0, _dt * 4.0)
		if _hint_k <= 0.0:
			return
		var f := Kit.serif(520, 24)
		var w := 0.0
		for q: Array in _hint:
			w += _key_wide(q[0]) + 12.0 + Kit.wide(f, q[1], 25) + 36.0
		w -= 36.0
		var x := size.x * 0.5 - w * 0.5
		var y := size.y - 74.0 + (1.0 - _hint_k) * 10.0
		_pill(Rect2(x - 22.0, y - 28.0, w + 44.0, 56.0), _hint_k)
		for q: Array in _hint:
			x += Kit.key(self, Vector2(x, y), q[0], _hint_k) + 12.0
			x += Kit.write(self, f, Vector2(x, y + 8.5), q[1], 25, Color(Kit.CREAM, _hint_k), -1, 0.4) + 36.0
	func _key_wide(what: String) -> float:
		if what == "throw" and not Kit.pad:
			return 34.0 * 0.72
		if what == "move" and not Kit.pad:
			return 73.0
		var id: String = (Kit.BUTTONS if Kit.pad else Kit.KEYS)[what]
		return maxf(34.0, Kit.wide(Kit.serif(620, 14, 0), id, 18) + 20.4)

	## A scene is waiting for him to do something.
	func _asking() -> void:
		if not lv.ask.is_empty():
			_ask = lv.ask.duplicate()
		_ask_k = move_toward(_ask_k, 0.0 if lv.ask.is_empty() else 1.0, _dt * 7.0)
		if _ask_k <= 0.0:
			return
		var f := Kit.serif(640, 48, 100, 1)
		var kw := 46.0 if Kit.pad else 92.0
		var w := kw + 20.0 + Kit.wide(f, _ask.text, 42)
		var x := size.x * 0.5 - w * 0.5
		var y := size.y * 0.8
		var beat := 0.5 + 0.5 * sin(_t * 13.0)
		Kit.key(self, Vector2(x, y), "jump", _ask_k, 46.0, beat)
		Kit.write(self, f, Vector2(x + kw + 20.0, y + 14.0), _ask.text, 42, Color(Kit.CREAM, _ask_k))
		for i in _ask.all:
			var p := Vector2(size.x * 0.5 + (i - (_ask.all - 1) * 0.5) * 24.0, y + 48.0)
			draw_circle(p, 6.0, Color(Kit.DUSK, 0.5 * _ask_k), true, -1, true)
			if i < _ask.all - _ask.left:
				draw_circle(p, 6.0, Color(Kit.GOLD, _ask_k), true, -1, true)
			else:
				draw_arc(p, 6.0, 0, TAU, 24, Color(Kit.CREAM, 0.7 * _ask_k), 1.8, true)

	func _headline() -> void:
		var a := smoothstep(0.0, 0.3, head_t) * smoothstep(2.9, 2.3, head_t)
		if a <= 0.0:
			return
		var y := 128.0 + (1.0 - smoothstep(0.0, 0.5, head_t)) * 10.0
		var w := Kit.write(self, Kit.serif(620, 72, 100, 1), Vector2(size.x * 0.5, y), head, 46, Color(Kit.CREAM, a), 0)
		var r := w * 0.5 * smoothstep(0.1, 0.8, head_t)
		draw_line(Vector2(size.x * 0.5 - r, y + 22.0), Vector2(size.x * 0.5 - 14.0, y + 22.0), Color(Kit.GOLD, 0.55 * a), 1.5, true)
		draw_line(Vector2(size.x * 0.5 + 14.0, y + 22.0), Vector2(size.x * 0.5 + r, y + 22.0), Color(Kit.GOLD, 0.55 * a), 1.5, true)
		Kit.spark(self, Vector2(size.x * 0.5, y + 22.0), 8.0, Color(Kit.GOLD, a))

	# Awake people talk on paper. Sleeping ones mumble in the dark.
	func _talk() -> void:
		for c: Dictionary in lv.fx.comics:
			var at: Vector3 = c.at
			if c.follow != null:
				if not is_instance_valid(c.follow):
					continue
				at += (c.follow as Node3D).global_position
			var p := _to(at)
			if p.x < -200.0 or p.x > size.x + 200.0:
				continue
			if c.kind == "word":
				_word(c, p)
			else:
				_bubble(c, p)
	func _bubble(c: Dictionary, p: Vector2) -> void:
		var a := smoothstep(0.0, 0.07, c.t) * smoothstep(c.life, c.life - 0.09, c.t)  # quick, so nobody sees an empty bubble
		var asleep: bool = c.kind == "dream"
		var f := Kit.hand(700)
		var px := 31 if c.kind != "cat" else 28
		var wrap := minf(330.0, Kit.wide(f, c.text, px) + 2.0)
		var s := f.get_multiline_string_size(c.text, HORIZONTAL_ALIGNMENT_CENTER, wrap, px)
		var pop := 0.86 + 0.14 * smoothstep(0.0, 0.14, c.t) * smoothstep(c.life, c.life - 0.12, c.t)
		var r := Rect2(p.x - s.x * 0.5 - 16.0, p.y - s.y - 34.0, s.x + 32.0, s.y + 14.0)
		r.position.x = clampf(r.position.x, 24.0, size.x - r.size.x - 24.0)
		r.position.y = maxf(24.0, r.position.y)
		var foot := Vector2(clampf(p.x, r.position.x + 18.0, r.end.x - 18.0), r.end.y)
		draw_set_transform(foot * (1.0 - pop), 0.0, Vector2.ONE * pop)
		if asleep:
			draw_style_box(Kit.box(Color(0.09, 0.075, 0.13, 0.7 * a), 20), r)
			draw_circle(foot + Vector2(4, 10), 5.0, Color(0.09, 0.075, 0.13, 0.7 * a), true, -1, true)
			draw_circle(foot + Vector2(0, 21), 3.0, Color(0.09, 0.075, 0.13, 0.7 * a), true, -1, true)
		else:
			draw_style_box(Kit.box(Color(Kit.CREAM, a), 14, Color.TRANSPARENT, 0, 0.35 * a), r)
			draw_colored_polygon([foot + Vector2(-9, -1), foot + Vector2(9, -1), foot + Vector2(-2, 14)], Color(Kit.CREAM, a))
		draw_multiline_string(f, Vector2(r.position.x + 16.0, r.position.y + 7.0 + f.get_ascent(px)), c.text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 32.0, px, -1, Color(Color("e6dcff") if asleep else Kit.INK, a))
		draw_set_transform(Vector2.ZERO)
	## Big, hand-cut letters that land one after another.
	func _word(c: Dictionary, p: Vector2) -> void:
		var f := Kit.serif(900, 100, 100, 1)
		var px := int(66.0 * c.size)
		var full := Kit.wide(f, c.text, px)
		p.x = clampf(p.x, full * 0.5 + 40.0, size.x - full * 0.5 - 40.0)
		p.y = clampf(p.y, 90.0, size.y - 60.0)
		var fade: float = smoothstep(c.life, c.life - 0.28, c.t)
		var color := (c.color as Color).lerp(Kit.CREAM, 0.25)
		var x := -full * 0.5
		var n: int = (c.text as String).length()
		for layer in 2:
			x = -full * 0.5
			for i in n:
				var ch: String = c.text[i]
				var w := Kit.wide(f, ch, px)
				var t: float = c.t * 7.0 - i * 0.35
				var k := 0.0 if t <= 0.0 else (1.0 + 0.45 * sin(minf(t, 1.0) * PI) if t < 1.0 else 1.0) * minf(1.0, t * 2.2)
				var turn: float = c.tilt * 0.6 + 0.09 * sin(i * 2.3 + c.seed)
				var at := Vector2(x + w * 0.5, sin(i * 1.7 + c.seed) * px * 0.05).rotated(c.tilt * 0.6)
				if k > 0.01:
					draw_set_transform(p + at, turn, Vector2.ONE * k)
					var o := Vector2(-w * 0.5, px * 0.34)
					if layer == 0:
						draw_string_outline(f, o + Vector2(0, px * 0.06), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(px * 0.26), Color(Color("2a1512"), 0.92 * fade))
					else:
						draw_string(f, o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(color, fade))
				x += w
		draw_set_transform(Vector2.ZERO)
