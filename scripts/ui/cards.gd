class_name Cards
extends RefCounted
## The two endings on paper: a front page when he gets away, a snapshot when he does not.

const INK := Color("2b2224")

class Paper extends Control:
	const FULL := Vector2(900, 1130)
	const PAGE := preload("res://assets/textures/newsprint.png")
	var _photo: Texture2D
	var _id := ""
	func setup(img: Image, id: String, tall: float) -> Paper:
		_id = id
		size = FULL
		pivot_offset = FULL * 0.5
		scale = Vector2.ONE * tall / FULL.y
		mouse_filter = MOUSE_FILTER_IGNORE
		if img:
			var g := img.duplicate() as Image
			g.convert(Image.FORMAT_L8)
			g.adjust_bcs(1.12, 1.2, 1.0)
			g.generate_mipmaps()
			_photo = ImageTexture.create_from_image(g)
		return self
	## One line, as large as fits.
	func _fit(f: Font, text: String, base: float, most: float, px: int) -> void:
		while px > 20 and Kit.wide(f, text, px) > most:
			px -= 2
		draw_string(f, Vector2(0, base), text, HORIZONTAL_ALIGNMENT_CENTER, FULL.x, px, INK)
	func _draw() -> void:
		draw_style_box(Kit.box(Color("e9dfc8"), 2, Color.TRANSPARENT, 0, 0.55), Rect2(Vector2.ZERO, FULL))
		draw_texture_rect(PAGE, Rect2(Vector2.ZERO, FULL), true, Color(0.97, 0.94, 0.87, 0.9))
		var small := Kit.serif(520, 12, 0)
		_fit(Kit.serif(700, 120, 0, 0), "The North Pole Times", 98, 800, 86)
		draw_line(Vector2(48, 120), Vector2(852, 120), INK, 4.0)
		draw_line(Vector2(48, 127), Vector2(852, 127), INK, 1.5)
		draw_string(small, Vector2(50, 153), "Morning edition", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, INK)
		draw_string(small, Vector2(0, 153), "Friday, December 25", HORIZONTAL_ALIGNMENT_CENTER, FULL.x, 21, INK)
		draw_string(small, Vector2(50, 153), "Price: one cookie", HORIZONTAL_ALIGNMENT_RIGHT, 800, 21, INK)
		draw_line(Vector2(48, 167), Vector2(852, 167), INK, 1.5)
		var lead: Array = Houses.HEADLINES[_id]
		_fit(Kit.serif(840, 100, 0, 1), lead[0], 256, 800, 92)
		_fit(Kit.serif(430, 30, 30, 0), lead[1], 302, 780, 31)
		var r := Rect2(50, 328, 800, 430)
		draw_rect(r, Color("8d8272"))
		if _photo:
			var s := _photo.get_size()
			var h := s.x * r.size.y / r.size.x
			draw_texture_rect_region(_photo, r, Rect2(0, (s.y - h) * 0.5, s.x, h), Color("efe3cb"))
		draw_rect(r, INK, false, 1.5)
		var body := Kit.serif(430, 14, 0)
		draw_multiline_string(body, Vector2(50, 796), lead[2], HORIZONTAL_ALIGNMENT_FILL, 476, 27, -1, INK, 3, TextServer.JUSTIFICATION_WORD_BOUND | TextServer.JUSTIFICATION_SKIP_LAST_LINE)
		var y := 796.0 + body.get_multiline_string_size(lead[2], HORIZONTAL_ALIGNMENT_FILL, 476, 27).y
		draw_line(Vector2(50, y - 8), Vector2(526, y - 8), INK, 1.5)
		var other: Array = Houses.OTHER_NEWS[_id.length() % Houses.OTHER_NEWS.size()]
		draw_string(Kit.serif(760, 24, 0, 1), Vector2(50, y + 24), other[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK)
		draw_multiline_string(small, Vector2(50, y + 54), other[1], HORIZONTAL_ALIGNMENT_LEFT, 476, 22, 3, INK)
		draw_line(Vector2(550, 776), Vector2(550, 1084), INK, 1.5)
		draw_string(Kit.serif(760, 24, 0, 1), Vector2(574, 800), "Small ads", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK)
		y = 832.0
		for ad: String in Houses.SMALL_ADS:
			draw_multiline_string(small, Vector2(574, y), ad, HORIZONTAL_ALIGNMENT_LEFT, 276, 21, -1, INK)
			y += small.get_multiline_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, 276, 21).y + 16.0

class Snap extends Control:
	const FULL := Vector2(560, 680)
	var _tex: Texture2D
	var _text := ""
	func setup(tex: Texture2D, text: String, tall: float) -> Snap:
		_tex = tex
		_text = text
		size = FULL
		pivot_offset = FULL * 0.5
		scale = Vector2.ONE * tall / FULL.y
		mouse_filter = MOUSE_FILTER_IGNORE
		return self
	func _draw() -> void:
		draw_style_box(Kit.box(Color("f6f1e6"), 5, Color.TRANSPARENT, 0, 0.6), Rect2(Vector2.ZERO, FULL))
		if _tex:
			draw_texture_rect(_tex, Rect2(30, 30, 500, 500), false, Color(1.0, 0.97, 0.92))
		draw_rect(Rect2(30, 30, 500, 500), Color(0.2, 0.12, 0.08, 0.35), false, 1.5)
		var f := Kit.hand(700)
		var px := 62
		while px > 24 and Kit.wide(f, _text, px) > 490:
			px -= 2
		draw_set_transform(Vector2(280, 604), -0.02)
		draw_string(f, Vector2(-Kit.wide(f, _text, px) * 0.5, px * 0.3), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("3a3f63"))
