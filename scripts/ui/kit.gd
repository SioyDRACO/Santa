class_name Kit
extends RefCounted
## Shared look: two typefaces, a handful of colours, and the small pieces every screen is made of.

const INK := Color("33231d")
const CREAM := Color("f7ecd6")
const GOLD := Color("f2c06a")
const BERRY := Color("a52a3a")
const PINE := Color("2d5a45")
const DUSK := Color("140d0b")
static var pad := false  # a gamepad was used last, so show its buttons
static var _fonts := {}

static func _tag(n: String) -> int:
	return TextServerManager.get_primary_interface().name_to_tag(n)

## Warm storybook lettering for titles, menus and captions. optical: small print or big display cuts.
static func serif(weight := 480, optical := 24, soft := 100, wonk := 0) -> Font:
	var key := "serif%d,%d,%d,%d" % [weight, optical, soft, wonk]
	if not _fonts.has(key):
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/Fraunces.ttf")
		f.variation_opentype = {_tag("wght"): weight, _tag("opsz"): optical, _tag("SOFT"): soft, _tag("WONK"): wonk}
		_fonts[key] = f
	return _fonts[key]

## Handwriting, for anything a person in the story wrote.
static func hand(weight := 600) -> Font:
	var key := "hand%d" % weight
	if not _fonts.has(key):
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/Caveat.ttf")
		f.variation_opentype = {_tag("wght"): weight}
		_fonts[key] = f
	return _fonts[key]

static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func wide(f: Font, text: String, px: int) -> float:
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

## Text with a soft shadow behind it, so it reads over anything. at is on the baseline; align is -1 left, 0 middle, 1 right.
static func write(c: CanvasItem, f: Font, at: Vector2, text: String, px: int, color := CREAM, align := -1, shade := 1.0) -> float:
	var w := wide(f, text, px)
	var p := at - Vector2(w * (align + 1) * 0.5, 0.0)
	var a := color.a * shade
	if a > 0.0:
		c.draw_string_outline(f, p + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6 + int(px * 0.3), Color(DUSK, a * 0.14))
		c.draw_string_outline(f, p + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3 + int(px * 0.12), Color(DUSK, a * 0.3))
		c.draw_string(f, p + Vector2(0, 1.0 + px * 0.03), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(DUSK, a * 0.75))
	c.draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	return w

static func box(color: Color, radius := 10.0, border := Color.TRANSPARENT, line := 0, shade := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(int(radius))
	s.corner_detail = 10
	s.border_color = border
	s.set_border_width_all(line)
	s.anti_aliasing_size = 0.8
	if shade > 0.0:
		s.shadow_color = Color(DUSK, shade)
		s.shadow_size = 12
		s.shadow_offset = Vector2(0, 5)
	return s

const KEYS := {"use": "E", "jump": "Space", "next": "Q", "move": "A D", "throw": "mouse", "pause": "Esc", "ok": "Enter"}
const BUTTONS := {"use": "X", "jump": "A", "next": "RB", "move": "LS", "throw": "RT", "pause": "Menu", "ok": "A"}

## The key or button for something, drawn with its left edge at a point. Returns its width.
static func key(c: CanvasItem, at: Vector2, what: String, a := 1.0, tall := 34.0, press := 0.0) -> float:
	var id: String = (BUTTONS if pad else KEYS).get(what, what)
	at.y += press * 2.0
	if id == "mouse":
		var w := tall * 0.72
		var r := Rect2(at.x, at.y - tall * 0.5, w, tall)
		c.draw_style_box(box(Color(DUSK, 0.62 * a), w * 0.5, Color(CREAM, 0.9 * a), 2, 0.25 * a), r)
		var pts := PackedVector2Array([r.position + Vector2(w * 0.5, 3.5), r.position + Vector2(w * 0.5, tall * 0.42), r.position + Vector2(3.5, tall * 0.42), r.position + Vector2(3.5, w * 0.5)])
		for i in 5:
			var q := PI + i * PI * 0.125
			pts.append(r.position + Vector2(w * 0.5 + cos(q) * (w * 0.5 - 3.5), w * 0.5 + sin(q) * (w * 0.5 - 3.5)))
		c.draw_colored_polygon(pts, Color(GOLD, a))
		return w
	if id == "A D":
		var w := key(c, at, "A", a, tall, press)
		return w + 5.0 + key(c, at + Vector2(w + 5.0, 0), "D", a, tall, press)
	var f := serif(620, 14, 0)
	var px := int(tall * 0.54)
	var tw := wide(f, id, px)
	var w := maxf(tall, tw + tall * 0.6)
	c.draw_style_box(box(Color(DUSK, 0.62 * a).lerp(Color(CREAM, a), press * 0.5), tall * (0.5 if pad and w <= tall else 0.24), Color(CREAM, 0.9 * a), 2, 0.25 * a), Rect2(at.x, at.y - tall * 0.5, w, tall))
	c.draw_string(f, at + Vector2((w - tw) * 0.5, px * 0.35), id, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(CREAM, a))
	return w

## A small four-pointed spark, the only ornament the menus use.
static func spark(c: CanvasItem, at: Vector2, r: float, color := GOLD) -> void:
	if r < 0.5:
		return
	var pts := PackedVector2Array()
	for i in 16:
		var q := i * TAU / 16.0
		pts.append(at + Vector2(cos(q), sin(q)) * (r if i % 4 == 0 else r * (0.36 if i % 2 else 0.27)))
	c.draw_colored_polygon(pts, color)

## Something drawn once by code and used as a picture.
static func picture(host: Node, c: Control, px: Vector2, see_through := true) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(px)
	vp.transparent_bg = see_through
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	c.size = px
	vp.add_child(c)
	host.add_child(vp)
	return vp.get_texture()
