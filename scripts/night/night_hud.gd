class_name NightHud
extends CanvasLayer
## What is written over the sleepwalker test: comic words, short hints, warnings, and how it went.

const FACTS := {"Silent night": "%s, and nobody even rolled over.", "Got away with it": "%s, on the last night of peace this house will ever have."}
const COUNT := ["No presents", "One present", "Two presents", "Three presents", "Four presents", "Five presents"]
var night: Night
var ink: Ink
var menu: Menu
var paused := false
var stay := false  # tests carry on when another window is in front
var _real := false  # leave the mouse alone while tests run
var _aside := Control.new()
var _air: ShaderMaterial
var _white: ColorRect
var _dark: ColorRect
var _card: Control
var _busy := false

func setup(n: Night) -> void:
	night = n
	layer = 5
	_real = get_tree().current_scene == n
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	var air := ColorRect.new()
	_air = ShaderMaterial.new()
	_air.shader = preload("res://scripts/ui/air.gdshader")
	air.material = _air
	add_child(Kit.full(air))
	add_child(Kit.full(_aside))
	ink = Ink.new()
	ink.night = n
	_aside.add_child(Kit.full(ink))
	_white = ColorRect.new()
	_white.color = Color(1, 0.98, 0.94, 0)
	add_child(Kit.full(_white))
	_dark = ColorRect.new()
	_dark.color = Color(Kit.DUSK, 1)
	_dark.z_index = 20
	add_child(Kit.full(_dark))
	create_tween().tween_property(_dark, "color:a", 0.0, 0.8)
	_mouse(false)

func _mouse(show_: bool) -> void:
	if _real:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if show_ else Input.MOUSE_MODE_HIDDEN

func sync(dt: float) -> void:
	if ink == null:
		return
	var v := get_viewport().get_visible_rect().size
	_air.set_shader_parameter("indoor", 0.0 if night.state == "scream" else 1.0)
	_air.set_shader_parameter("aspect", v.x / v.y)
	ink.sync(dt)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _real and not stay and night and night.state in ["work", "chase"]:
		pause()

# ---------------------------------------------------------------- pause
func pause() -> void:
	if paused or menu or _busy or night.state == "over":
		return
	paused = true
	get_tree().paused = true
	Sfx.muffle(true)
	_mouse(true)
	menu = Menu.new().setup("Paused", _pause_rows())
	menu.back.connect(resume)
	add_child(menu)

func _pause_rows() -> Array:
	return [
		{text = "Carry on", act = resume},
		{text = "Start over", act = func(): _again(1)},
		{text = "Options", act = func():
			menu.turn_to("Options", Menu.options(func(): menu.turn_to("Paused", _pause_rows(), 2)))},
		{text = "Stop", act = _stop, gap = true},
	]

func resume() -> void:
	if not paused:
		return
	paused = false
	get_tree().paused = false
	Sfx.muffle(false)
	_mouse(false)
	menu.close()
	menu = null

func _stop() -> void:
	Settings.save()
	get_tree().quit()

# ---------------------------------------------------------------- how it went
func finish(r: Dictionary) -> void:
	if ink == null:
		return
	var all: bool = r.placed == r.total
	var why := ""
	if Night.WHY.get(r.why, "") != "":
		why = Night.WHY[r.why]
		if why.contains("%s"):
			why = why % r.who
	var head := "Caught"
	var note := why
	var next := 1
	var go := "Try again"
	if r.kind == "clean":
		head = "Silent night"
		note = "%s, and nobody even rolled over." % COUNT[r.placed]
	elif r.kind == "fled" and all:
		head = "Got away with it"
		note = why + "\nBut every present is where it should be."
	elif r.kind == "fled":
		head = "Got away"
		note = why + "\n%s never made it out of the pile." % COUNT[r.total - r.placed]
		next = r.level
		go = "Same night again"
	if r.kind != "caught" and all:
		next = r.level + 1
		go = "Night %d" % next
		Night.best = maxi(Night.best, r.level)
	var facts := [["Presents", "%d of %d" % [r.placed, r.total]], ["Hits taken for the kids", str(r.saved)], ["Screams let out", str(r.screams)]]
	if Night.best > 0:
		facts.append(["Best run", "%d night%s" % [Night.best, "" if Night.best == 1 else "s"]])
	var tex: Texture2D = null
	if r.kind == "caught":
		_aside.hide()
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		_aside.show()
		if img:
			var s := img.get_size()
			var side := mini(int(s.y * 0.86), s.x)
			img = img.get_region(Rect2i((s.x - side) / 2, int(s.y * 0.07), side, side))
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
		_white.color.a = 1.0
		create_tween().tween_property(_white, "color:a", 0.0, 0.5)
		Sfx.play("shutter", 2)
	_mouse(true)
	menu = Menu.new().setup(head, [{text = go, act = func(): _again(next)}, {text = "Stop", act = _stop}], facts)
	menu.note = note
	menu.reach = 0.72
	add_child(menu)
	var v := _aside.size
	if r.kind == "caught":
		_card = Cards.Snap.new().setup(tex, "We got him!!!", v.y * 0.78)
	else:
		_card = Cards.Paper.new().setup(r.photo, _story(r), v.y * 0.9)
	add_child(_card)
	_card.position = Vector2(v.x * 0.715, v.y * 0.5) - _card.pivot_offset
	var end := _card.scale
	var tw := _card.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if r.kind == "caught":
		_card.position.y += v.y
		_card.rotation = 0.5
		tw.tween_property(_card, "position:y", _card.position.y - v.y, 0.6).set_delay(0.15)
		tw.tween_property(_card, "rotation", 0.05, 0.75).set_delay(0.15)
		Sfx.play("paper", -2)
	else:
		_card.scale = end * 0.03
		_card.rotation = -TAU * 1.5
		tw.tween_property(_card, "scale", end, 0.8)
		tw.tween_property(_card, "rotation", 0.035, 0.9)
		tw.chain().tween_callback(func(): Sfx.play("paper", 2))
		Sfx.play("whoosh", -2)
	move_child(_dark, -1)

## Which front page fits the photo.
func _story(r: Dictionary) -> String:
	return {"glove": "glove", "toast": "toaster", "train": "train", "marbles": "marbles"}.get(r.get("worst", ""), "none")

func _again(n: int) -> void:
	if _busy:
		return
	_busy = true
	if paused:
		resume()
	elif menu:
		menu.close()
		menu = null
	var tw := create_tween()
	tw.tween_property(_dark, "color:a", 1.0, 0.22)
	await tw.finished
	if _card:
		_card.queue_free()
		_card = null
	_mouse(false)
	night.begin(n)
	await get_tree().process_frame
	await get_tree().process_frame
	_busy = false
	create_tween().tween_property(_dark, "color:a", 0.0, 0.4)

# ----------------------------------------------------------------
class Ink extends Control:
	const EDGE := 46.0
	var night: Night
	var _t := 0.0
	var _dt := 0.0
	var _play := 0.0
	var _offer := {}
	var _offer_k := 0.0
	var _hint: Array = []
	var _hint_k := 0.0
	var _seen_for := {}  # seconds each hint has been up
	var _walked := 0.0
	var _need_k := 0.0
	var _need := {}
	var _tell_k := 0.0
	var _tell_at := Vector3.ZERO
	var _filled := 0.0

	func sync(dt: float) -> void:
		_t += dt
		_dt = dt
		_play = move_toward(_play, 1.0 if night.state in ["work", "chase", "land", "burst"] else 0.0, dt * 5.0)
		if night.state in ["work", "chase"]:
			_walked += night.santa.v.length() * dt
		_filled = move_toward(_filled, float(night.placed), dt * 3.0)
		queue_redraw()

	func _to(p: Vector3) -> Vector2:
		return Vector2(-999, -999) if night._cam.is_position_behind(p) else night._cam.unproject_position(p)

	func _draw() -> void:
		if night.state != "over":
			_count()
			_warnings()
			_needed()
			_talk()
			_told()
			_prompt()
			_hints()
			_aim()
		_headline()

	func _pill(r: Rect2, a: float) -> void:
		draw_style_box(Kit.box(Color(Kit.DUSK, 0.66 * a), r.size.y * 0.5), r)

	## One small present for each that has to be put somewhere.
	func _count() -> void:
		var x := EDGE
		var y := EDGE + 6.0
		if night.level > 1:
			x += Kit.write(self, Kit.serif(560, 30, 100, 1), Vector2(x, y + 11.0), "Night %d" % night.level, 32, Color(Kit.CREAM, _play)) + 24.0
		for i in night.spots.size():
			var k := clampf(_filled - i, 0.0, 1.0)
			var r := Rect2(x, y - 13.0, 28, 26).grow(4.0 * sin(k * PI))
			draw_style_box(Kit.box(Color(Kit.DUSK, 0.45 * _play), 5), r.grow(2.0))
			draw_style_box(Kit.box(Color(Kit.BERRY, k * _play), 4, Color(Kit.CREAM, (0.75 - 0.75 * k) * _play), 2), r)
			var c := Color(Kit.GOLD if k > 0.5 else Kit.CREAM, (0.75 + 0.25 * k) * _play)
			draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), c, 3.0, true)
			draw_line(Vector2(r.position.x, r.position.y + r.size.y * 0.36), Vector2(r.end.x, r.position.y + r.size.y * 0.36), c, 3.0, true)
			for d in [-1.0, 1.0]:
				draw_arc(Vector2(r.get_center().x + d * 5.0, r.position.y - 3.0), 4.6, 0, TAU, 16, c, 2.4, true)
			x += 44.0

	func _bang(p: Vector2, k: float) -> void:
		p += Vector2(sin(_t * 47.0), cos(_t * 39.0)) * 3.0 * k
		var r := 19.0 * minf(1.0, k * 3.0) * (0.85 + 0.3 * k + 0.08 * sin(_t * 15.0))
		draw_circle(p + Vector2(0, 3), r + 1.5, Color(Kit.DUSK, 0.35), true, -1, true)
		draw_circle(p, r, Kit.BERRY.lerp(Color("e2323f"), k), true, -1, true)
		draw_arc(p, r - 1.0, 0, TAU, 32, Color(Kit.CREAM, 0.9), 2.0, true)
		var f := Kit.serif(900, 24, 0)
		var px := maxi(1, int(r * 1.5))
		draw_string(f, p + Vector2(-Kit.wide(f, "!", px) * 0.5, px * 0.36), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Kit.CREAM)

	func _warnings() -> void:
		if not night.state in ["work", "chase"]:
			return
		for k in night.kids:
			var d := k.danger()
			if d > 0.4 and night.state == "work":
				_bang(_to(k.position + Vector3(0, 1.95, 0)), smoothstep(0.4, 0.9, d))
		for s in night.snares:
			if s.heat > 0.02 and s.kind != "train":
				_bang(_to(s.over()), s.heat)

	## Where he has to be, right now.
	func _needed() -> void:
		var want := {}
		if night.state == "work" and night.santa.brewing:
			want = {at = Vector3(Parlour.WINDOW.x, 2.3, Parlour.BACK), text = "Scream outside!", hot = night.santa.brew}
		elif night.state == "chase":
			want = {at = Vector3(Parlour.HEARTH.x, 2.2, Parlour.BACK + 1.0), text = "Up the chimney!", hot = -1.0, full = night.climb}
		elif night.state == "work" and night.left() == 0:
			want = {at = Vector3(Parlour.HEARTH.x, 2.2, Parlour.BACK + 1.0), text = "", hot = -1.0}
		_need_k = move_toward(_need_k, 0.0 if want.is_empty() else 1.0, _dt * 5.0)
		if not want.is_empty():
			_need = want
		if _need_k <= 0.0 or _need.is_empty():
			return
		var a := _need_k * _play
		var p := _to(_need.at) + Vector2(0, -6.0 + 7.0 * sin(_t * 7.0))
		for i in 2:
			var c := Color(Kit.DUSK, 0.6 * a) if i == 0 else Color(Kit.GOLD, a)
			var o := Vector2(0, 2 - i * 2)
			draw_polyline([p + Vector2(-17, -13) + o, p + Vector2(0, 4) + o, p + Vector2(17, -13) + o], c, 8.0 - i * 2.5, true)
		if _need.text == "":
			return
		var f := Kit.serif(640, 36, 100, 1)
		var w := Kit.wide(f, _need.text, 33)
		var hot: float = _need.hot
		var c := Kit.CREAM.lerp(Color("ff6a4a"), maxf(0.0, hot) * (0.7 + 0.3 * sin(_t * 18.0)))
		var y := p.y - 34.0
		var x := p.x - w * 0.5 - (22.0 if hot >= 0.0 else 0.0)
		_pill(Rect2(x - 20.0, y - 32.0, w + 40.0 + (50.0 if hot >= 0.0 or _need.get("full", 0.0) > 0.0 else 0.0), 52.0), a)
		Kit.write(self, f, Vector2(x, y + 5.0), _need.text, 33, Color(c, a), -1, 0.4)
		var full: float = _need.get("full", 0.0)
		if full > 0.0:  # nearly up
			draw_arc(Vector2(x + w + 28.0, y - 6.0), 13.0, 0, TAU, 40, Color(Kit.CREAM, 0.2 * a), 5.0, true)
			draw_arc(Vector2(x + w + 28.0, y - 6.0), 13.0, -PI * 0.5, -PI * 0.5 + TAU * full, 40, Color(Kit.GOLD, a), 5.0, true)
		if hot >= 0.0:  # how long he can keep it in
			var q := Vector2(x + w + 28.0, y - 6.0)
			draw_circle(q, 15.0, Color(Kit.CREAM, 0.16 * a), true, -1, true)
			draw_arc(q, 13.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(1.0 - hot, 0.0, 1.0), 40, Color(c, a), 5.0, true)

	## One line beside the first sleepwalker, until he has worked out what to do about her.
	func _told() -> void:
		var on := night.telling()
		if on:
			_tell_at = night.kids[0].position + Vector3(0, 1.75, 0)
		_tell_k = move_toward(_tell_k, 1.0 if on else 0.0, _dt * 5.0)
		if _tell_k <= 0.0:
			return
		var f := Kit.serif(620, 36, 100, 1)
		var p := _to(_tell_at) + Vector2(0, -34.0 if night.kids[0].danger() < 0.4 else -72.0)
		var w := Kit.wide(f, "Get in her way!", 31)
		p.x = clampf(p.x, w * 0.5 + 40.0, size.x - w * 0.5 - 40.0)
		_pill(Rect2(p.x - w * 0.5 - 20.0, p.y - 31.0, w + 40.0, 48.0), _tell_k * _play)
		Kit.write(self, f, Vector2(p.x, p.y + 4.0), "Get in her way!", 31, Color(Kit.CREAM, _tell_k * _play), 0, 0.4)

	## What the use key would do right here.
	func _prompt() -> void:
		var o := night.offer if night.state in ["work", "chase"] else {}
		if not o.is_empty():
			_offer = o
		_offer_k = move_toward(_offer_k, 1.0 if not o.is_empty() else 0.0, _dt * 9.0)
		if _offer_k <= 0.0 or _offer.is_empty():
			return
		var a := _offer_k
		var f := Kit.serif(560, 24)
		var held: bool = _offer.hold > 0.0
		var text: String = _offer.text
		if held:
			text = "Hold to " + text.left(1).to_lower() + text.substr(1)
		var w := 48.0 + Kit.wide(f, text, 25)
		var p := _to(_offer.get("over", Vector3(_offer.p.x, _offer.up, _offer.p.y)))
		var hat := _to(night.santa.position + Vector3(0, 2.5, 0))
		if absf(p.x - hat.x) < w * 0.5 + 50.0 and p.y > hat.y - 26.0 and p.y < hat.y + 190.0:  # never across his face
			p.y = hat.y - 26.0
		p.x = clampf(p.x, w * 0.5 + 40.0, size.x - w * 0.5 - 40.0)
		p.y = clampf(p.y, 80.0, size.y - 110.0) + (1.0 - a) * 8.0
		var x := p.x - w * 0.5
		_pill(Rect2(x - 14.0, p.y - 26.0, w + 34.0, 52.0), a)
		if held:
			draw_arc(Vector2(x + 17, p.y), 23.0, 0, TAU, 40, Color(Kit.CREAM, 0.2 * a), 3.5, true)
			if night.using > 0.0:
				draw_arc(Vector2(x + 17, p.y), 23.0, -PI * 0.5, -PI * 0.5 + TAU * minf(1.0, night.using), 40, Color(Kit.GOLD, a), 4.5, true)
		Kit.key(self, Vector2(x + (3.0 if held else 0.0), p.y), "use", a, 28.0 if held else 34.0, minf(1.0, night.using * 6.0) if held else 0.0)
		Kit.write(self, f, Vector2(x + 50.0, p.y + 8.5), text, 25, Color(Kit.CREAM, a), -1, 0.4)

	func _keys(p: Vector2, what: String, a: float) -> float:
		if what != "walk":
			return Kit.key(self, p, what, a)
		var x := p.x
		for k in ["W", "A", "S", "D"]:
			x += Kit.key(self, Vector2(x, p.y), k, a) + 5.0
		return x - 5.0 - p.x

	func _hints() -> void:
		var now: Array = []
		var danger := 0.0
		for k in night.kids:
			danger = maxf(danger, k.danger())
		if night.state == "work" and _walked < 2.5 and night.level == 1:
			now = ["walk", "Walk", 151.0]
		elif night.state == "chase" and night.kids.any(func(k): return k.doing == "cling"):
			now = ["jump", "Shake them off", 72.0]
		elif night.state == "work" and not Night.seen.has("dive") and danger > 0.35 and not night.santa.brewing:
			now = ["jump", "Dive", 72.0]
		elif night.state == "work" and not Night.seen.has("throw") and night.level == 1 and night.spent > night._rise[1] + 2.0:
			now = ["throw", "Throw snow", 25.0]
		if not now.is_empty():  # said once is enough
			_seen_for[now[0] + now[1]] = _seen_for.get(now[0] + now[1], 0.0) + _dt
			if _seen_for[now[0] + now[1]] > 9.0:
				now = []
		if not now.is_empty() and _hint != now and _hint_k <= 0.0:
			_hint = now
		_hint_k = move_toward(_hint_k, 1.0 if now == _hint and not now.is_empty() else 0.0, _dt * 6.0)
		if _hint_k <= 0.0:
			return
		var f := Kit.serif(520, 24)
		var w: float = _hint[2] + 14.0 + Kit.wide(f, _hint[1], 27)
		var x := size.x * 0.5 - w * 0.5
		var y := size.y - 64.0 + (1.0 - _hint_k) * 10.0
		_pill(Rect2(x - 24.0, y - 30.0, w + 48.0, 60.0), _hint_k)
		x += _keys(Vector2(x, y), _hint[0], _hint_k) + 14.0
		Kit.write(self, f, Vector2(x, y + 9.0), _hint[1], 27, Color(Kit.CREAM, _hint_k), -1, 0.4)

	## A ring where the mouse is, which jumps onto anything worth hitting.
	func _aim() -> void:
		if not night.state in ["work", "chase"] or night.paused_():
			return
		var a: Dictionary = night.ctl.aim
		if a.is_empty():
			return
		var on := a.has("who")
		var p := _to(a.at) if on or night.held != "" else night._mouse
		var r := 17.0 if on else 11.0
		var c := Kit.GOLD if on else Kit.CREAM
		draw_arc(p, r, 0, TAU, 36, Color(Kit.DUSK, 0.55), 5.0, true)
		draw_arc(p, r, 0, TAU, 36, c, 2.4, true)
		draw_circle(p, 3.6, Color(Kit.DUSK, 0.5), true, -1, true)
		draw_circle(p, 2.4, c, true, -1, true)

	func _headline() -> void:
		var t := night.head_t
		var a := smoothstep(0.0, 0.3, t) * smoothstep(2.9, 2.3, t) * _play
		if a <= 0.0:
			return
		var y := size.y * 0.145 + (1.0 - smoothstep(0.0, 0.5, t)) * 10.0
		var f := Kit.serif(680, 100, 100, 1)
		var w := Kit.wide(f, night.headline, 62)
		draw_texture_rect(preload("res://assets/textures/dot.png"), Rect2(size.x * 0.5 - w * 0.85, y - 130.0, w * 1.7, 230.0), false, Color(Kit.DUSK, 0.62 * a))
		Kit.write(self, f, Vector2(size.x * 0.5, y), night.headline, 62, Color(Kit.CREAM, a), 0)
		var r := w * 0.42 * smoothstep(0.1, 0.8, t)
		draw_line(Vector2(size.x * 0.5 - r, y + 28.0), Vector2(size.x * 0.5 - 14.0, y + 28.0), Color(Kit.GOLD, 0.55 * a), 1.5, true)
		draw_line(Vector2(size.x * 0.5 + 14.0, y + 28.0), Vector2(size.x * 0.5 + r, y + 28.0), Color(Kit.GOLD, 0.55 * a), 1.5, true)
		Kit.spark(self, Vector2(size.x * 0.5, y + 28.0), 8.0, Color(Kit.GOLD, a))

	# Awake people talk on paper. Sleeping ones mumble in the dark.
	func _talk() -> void:
		for c: Dictionary in night.fx.comics:
			var at: Vector3 = c.at
			if c.follow != null:
				if not is_instance_valid(c.follow):
					continue
				at += (c.follow as Node3D).global_position
			var p := _to(at)
			if c.kind == "word":
				_word(c, p)
			else:
				_bubble(c, p)

	func _bubble(c: Dictionary, p: Vector2) -> void:
		var a := smoothstep(0.0, 0.07, c.t) * smoothstep(c.life, c.life - 0.09, c.t)
		var asleep: bool = c.kind == "dream"
		var f := Kit.hand(700)
		var px := 32
		var wrap := minf(330.0, Kit.wide(f, c.text, px) + 2.0)
		var s := f.get_multiline_string_size(c.text, HORIZONTAL_ALIGNMENT_CENTER, wrap, px)
		var pop := 0.86 + 0.14 * smoothstep(0.0, 0.14, c.t) * smoothstep(c.life, c.life - 0.12, c.t)
		var r := Rect2(p.x - s.x * 0.5 - 16.0, p.y - s.y - 34.0, s.x + 32.0, s.y + 14.0)
		r.position.x = clampf(r.position.x, 24.0, size.x - r.size.x - 24.0)
		r.position.y = maxf(24.0, r.position.y)
		var foot := Vector2(clampf(p.x, r.position.x + 18.0, r.end.x - 18.0), r.end.y)
		draw_set_transform(foot * (1.0 - pop), 0.0, Vector2.ONE * pop)
		if asleep:
			var dim := Color(0.09, 0.075, 0.13, 0.74 * a)
			draw_style_box(Kit.box(dim, 20), r)
			draw_circle(foot + Vector2(4, 10), 5.0, dim, true, -1, true)
			draw_circle(foot + Vector2(0, 21), 3.0, dim, true, -1, true)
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
		var n: int = (c.text as String).length()
		for layer in 2:
			var x := -full * 0.5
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
