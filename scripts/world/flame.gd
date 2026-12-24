class_name Flame
extends RefCounted
## Cards of fire, for hearths and candles. Each stands on its bottom edge.

static func card(w: float, h: float, seed_: float, strength := 1.6, tongues := 2.6) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	q.center_offset = Vector3(0, h * 0.5, 0)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/world/flame.gdshader")
	m.set_shader_parameter("seed", seed_)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("tongues", tongues)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func candle(h := 0.2, seed_ := 0.0) -> MeshInstance3D:
	var c := card(h * 0.5, h, seed_, 2.6)
	(c.material_override as ShaderMaterial).set_shader_parameter("lone", 1.0)
	return c

## A whole fire: three cards deep, so it has some body.
static func hearth(on: Node3D, at: Vector3, w: float, h: float) -> void:
	for i in 3:
		var c := card(w * [1.0, 0.86, 0.66][i], h * [1.0, 0.8, 0.55][i], i * 1.7 + 0.4, [1.15, 1.4, 1.7][i], [2.3, 2.8, 3.2][i])
		c.position = at + Vector3([0.0, -0.06, 0.05][i] * w, 0, i * 0.14)
		on.add_child(c)

## How bright the fire is right now, around 1.
static func flicker(t: float) -> float:
	return 0.88 + 0.1 * sin(t * 9.7) * sin(t * 3.1 + 1.3) + 0.07 * sin(t * 17.9 + 0.7) + 0.05 * sin(t * 1.3)
