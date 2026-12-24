class_name Wish
extends Plan
## A kid's letter to Santa: a name, one crayon drawing, and very little help.

const PX := Vector2(420, 520)
var who := ""
var want := ""
var ticked := false
var _host: SubViewport

func setup_wish(name_: String, gift: String) -> Wish:
	who = name_
	want = gift
	size = PX
	mouse_filter = MOUSE_FILTER_IGNORE
	return self

## A picture of this letter, for hanging up in the house.
func texture(host: Node) -> Texture2D:
	_host = SubViewport.new()
	_host.size = Vector2i(PX)
	_host.transparent_bg = true
	_host.disable_3d = true
	_host.render_target_update_mode = SubViewport.UPDATE_ONCE
	_host.add_child(self)
	host.add_child(_host)
	return _host.get_texture()

func tick() -> void:
	ticked = true
	queue_redraw()
	if _host:
		_host.render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw() -> void:
	_rng.seed = hash(who + want)
	draw_texture_rect(PAPER, Rect2(Vector2.ZERO, PX), true)
	for i in 9:  # torn out of a school book
		draw_line(Vector2(0, 96 + i * 50), Vector2(PX.x, 96 + i * 50), Color(0.35, 0.5, 0.75, 0.22), 2.0)
	draw_line(Vector2(52, 0), Vector2(52, PX.y), Color(0.8, 0.3, 0.3, 0.25), 2.0)
	var ink := Color("3a3f63")
	var f := Kit.hand(700)
	draw_set_transform(Vector2(70, 14), -0.03)
	draw_string(f, Vector2(0, f.get_ascent(50)), "Dear Santa", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, ink)
	draw_set_transform(Vector2(214, 262), -0.03, Vector2.ONE * 2.0)
	call("_" + want)
	draw_set_transform(Vector2(66, 412), 0.02)
	draw_string(f, Vector2(0, f.get_ascent(46)), "love,", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, ink)
	draw_set_transform(Vector2(148, 392), -0.04)
	draw_string(f, Vector2(0, f.get_ascent(84)), who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 84, CRAYONS[{"Mia": 0, "Leo": 2, "Sam": 1}.get(who, 4)])
	if ticked:
		draw_set_transform(Vector2(214, 262), 0.0)
		_line([Vector2(-120, 10), Vector2(-40, 100), Vector2(140, -130)], CRAYONS[2], 26.0)
	draw_set_transform(Vector2.ZERO)
