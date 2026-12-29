class_name Hints
extends Control
## The only things ever drawn on top of the picture: one key with one word, and the curtain between scenes.

const FACE := Color("f8eedb")
const SIDE := Color("b98a5c")
var game: Evening
var cam: Camera3D
var word := ""  # what the key would do
var key := "use"
var spot := Vector3.ZERO  # where in the house it floats
var legs := 0.0  # how strongly the walking keys are shown
var hole := 1.0  # 1 is an open curtain, 0 is shut
var hole_at := Vector2(0.5, 0.5)
var title := ""  # big lettering, for the last scene
var title_a := 0.0
var flash := 0.0
var _a := 0.0
var _shown := ""
var _shown_key := "use"
var _pop := 0.0
var _press := 0.0
var _t := 0.0
var _curtain: ColorRect
var _place := Vector2.ZERO

func _ready() -> void:
	Kit.full(self)
	_curtain = ColorRect.new()
	Kit.full(_curtain)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type canvas_item;
uniform vec2 at = vec2(0.5);
uniform float wide = 1.0;
uniform float aspect = 1.78;
void fragment() {
	vec2 d = (UV - at) * vec2(aspect, 1.0);
	float r = length(d);
	float edge = smoothstep(wide - 0.004, wide + 0.004, r);
	float rim = smoothstep(wide + 0.05, wide, r) * edge;
	COLOR = vec4(mix(vec3(0.055, 0.035, 0.035), vec3(0.42, 0.10, 0.09), rim * 0.8), edge);
}"""
	_curtain.material = m
	add_child(_curtain)

func pressed() -> void:
	_press = 1.0

func on_screen(at: Vector3) -> Vector2:
	return cam.unproject_position(at) if not cam.is_position_behind(at) else Vector2(-999, -999)

## Points the middle of the closing curtain at something.
func aim(at: Vector3) -> void:
	hole_at = on_screen(at) / size

func step(dt: float) -> void:
	_t += dt
	_press = maxf(0.0, _press - dt * 6.0)
	flash = maxf(0.0, flash - dt * 2.6)
	if word != "" and (word != _shown or key != _shown_key):
		_shown = word
		_shown_key = key
		_pop = 0.0
		_place = on_screen(spot)
	_a = move_toward(_a, 1.0 if word != "" else 0.0, dt * 9.0)
	_pop = minf(1.0, _pop + dt * 5.0)
	_place = _place.lerp(on_screen(spot), 1.0 - exp(-dt * 24.0)) if word != "" else _place
	_curtain.visible = hole < 0.999
	var m: ShaderMaterial = _curtain.material
	m.set_shader_parameter("at", hole_at)
	m.set_shader_parameter("aspect", size.x / maxf(1.0, size.y))
	m.set_shader_parameter("wide", hole * hole * 2.1)
	queue_redraw()

func _cap(at: Vector2, text: String, tall: float, a: float, down := 0.0, w := 0.0) -> float:
	var f := Kit.serif(700, 14, 0)
	var px := int(tall * 0.52)
	var tw := Kit.wide(f, text, px)
	w = maxf(w, maxf(tall, tw + tall * 0.66))
	var thick := tall * 0.17
	var lift := thick * (1.0 - down)
	var r := tall * 0.26
	draw_style_box(Kit.box(Color(0.06, 0.03, 0.03, 0.34 * a), r + 3), Rect2(at.x - 2, at.y + 4, w + 4, tall + 5))
	draw_style_box(Kit.box(Color(SIDE.darkened(0.12), a), r), Rect2(at.x, at.y + thick * 0.4, w, tall + thick * 0.6))
	draw_style_box(Kit.box(Color(FACE, a), r, Color(Color("fffaf0"), a), 2), Rect2(at.x, at.y - lift + thick * 0.6, w, tall))
	draw_string(f, Vector2(at.x + (w - tw) * 0.5, at.y - lift + thick * 0.6 + tall * 0.5 + px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Kit.INK, a))
	return w

func _name(k: String) -> String:
	return {"use": ["E", "A"], "dive": ["Space", "B"], "any": ["Space", "A"]}[k][1 if Kit.pad else 0]

func _draw() -> void:
	if _a > 0.01 and _shown != "":
		var q := _pop - 1.0
		var grow := 1.0 + 2.2 * q * q * q + 1.2 * q * q
		var tall := 50.0
		var f := Kit.serif(640, 36, 100)
		var id := _name(_shown_key)
		var w := maxf(tall, Kit.wide(Kit.serif(700, 14, 0), id, int(tall * 0.52)) + tall * 0.66)
		var full := w + 14.0 + Kit.wide(f, _shown, 36)
		var at := _place + Vector2(0, 3.0 * sin(_t * 3.4))
		at.x = clampf(at.x, full * 0.5 + 24.0, size.x - full * 0.5 - 24.0)
		at.y = clampf(at.y, 60.0, size.y - 70.0)
		draw_set_transform(at, 0.0, Vector2.ONE * maxf(0.01, grow))
		var down := _press if _shown_key != "dive" or _shown != "Shake!" else (0.5 + 0.5 * signf(sin(_t * 22.0)))
		_cap(Vector2(-full * 0.5, -tall * 0.5), id, tall, _a, down)
		Kit.write(self, f, Vector2(-full * 0.5 + w + 14.0, 12.0), _shown, 36, Color(Color("fff4de"), _a))
		draw_set_transform(Vector2.ZERO)
	if legs > 0.01:
		var tall := 42.0
		var at := on_screen(game.nick.global_position + Vector3(0, 0, 0.5)) + Vector2(0, 34)  # at his feet
		var step_ := tall + 7.0
		var tap := int(_t * 2.4) % 4
		if Kit.pad:
			_cap(at + Vector2(-tall * 0.5, 0), "L", tall, legs, 0.5 + 0.5 * sin(_t * 6.0))
		else:
			for q: Array in [["W", 0.0, 0.0, 0], ["A", -1.0, 1.0, 1], ["S", 0.0, 1.0, 2], ["D", 1.0, 1.0, 3]]:
				_cap(at + Vector2((q[1] - 0.5) * step_, q[2] * step_), q[0], tall, legs, 1.0 if q[3] == tap else 0.0)
	if title_a > 0.01:
		var f := Kit.serif(660, 144, 100, 1)
		Kit.write(self, f, Vector2(size.x * 0.5, size.y * 0.30), title, 104, Color(Color("ffe6b0"), title_a), 0)
	if flash > 0.01:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.98, 0.93, flash * 0.9))
