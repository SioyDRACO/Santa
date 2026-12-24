class_name SignArt
extends Plan
## One trap's cardboard sign, drawn by the kid who built it.

const PX := Vector2(512, 384)
const WORDS := {"train": "Choo choo", "bucket": "STRING!", "toaster": "Angry toast", "syrup": "Sticky", "glove": "Punchy", "marbles": "Slippy", "cushion": "Toot", "vacuum": "Bad kitty", "present": "NOT a trap"}
var kind := ""

static func texture(host: Node, id: String) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(PX)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var a := SignArt.new()
	a.kind = id
	a.size = PX
	vp.add_child(a)
	host.add_child(vp)
	return vp.get_texture()

func _draw() -> void:
	_rng.seed = hash(kind)
	draw_set_transform(Vector2(256, 190), _rng.randf_range(-0.02, 0.02))
	draw_texture_rect(PAPER, Rect2(-226, -166, 452, 332), true)
	for x in [-190.0, 130.0]:  # tape
		draw_rect(Rect2(x, -182, 66, 30), Color(0.93, 0.84, 0.62, 0.85))
	draw_set_transform(Vector2(256, 150), 0.0, Vector2.ONE * 1.6)
	call("_" + kind)
	var t: String = WORDS[kind]
	var f := Kit.hand(700)
	var px := int(minf(100.0, 9000.0 / f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x))
	_write(t, Vector2(256.0 - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.51, 292.0 - px * 0.55), px, 0)
