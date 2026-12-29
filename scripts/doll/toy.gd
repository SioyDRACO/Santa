class_name Toy
extends RefCounted
## The wooden models, and what each piece of them is made of. "paint__red" in Blender is red paint here.

## How much grain shows, bump, wear on the edges, extra gloss, soft edge light, repeats per metre.
const KINDS := {
	"paint": [0.10, 0.14, 0.5, 0.0, 0.0, 0.9], "bare": [1.0, 0.45, 0.25, 0.0, 0.0, 1.5], "cloth": [0.5, 0.42, 0.0, 0.0, 0.45, 2.0],
	"face": [0.42, 0.12, 0.1, 0.0, 0.0, 1.3],
	"metal": [0.05, 0.15, 0.0, 0.0, 0.0, 2.0], "glow": [0.0, 0.0, 0.0, 0.0, 0.0, 1.0],
}
static var paper := "teal"  # which wallpaper the next house gets
static var _made := {}
static var _scenes := {}

static func stuff(kind: String, color: Color, rough := 0.45, power := 0.0, what := "") -> Material:
	var key := "%s|%s|%.2f|%.2f" % [kind, color.to_html(), rough, power]
	if kind == "print" or kind == "glass":
		return _flat(kind)
	if kind == "art":
		return _art(what)
	if not _made.has(key):
		var k: Array = KINDS.get(kind, KINDS.paint)
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/doll/toy.gdshader")
		m.set_shader_parameter("tint", color)
		m.set_shader_parameter("worn", Color("e6bd86").lerp(color.lightened(0.45), 0.55))
		var tex := "toycloth" if kind == "cloth" else "toygrain"
		m.set_shader_parameter("grain", load("res://assets/textures/%s.png" % tex))
		m.set_shader_parameter("grain_n", load("res://assets/textures/%s_n.png" % tex))
		for i in 6:
			m.set_shader_parameter(["streaks", "bump", "wear", "coat", "fuzz", "repeats"][i], k[i])
		m.set_shader_parameter("rough", rough)
		m.set_shader_parameter("metal", 1.0 if kind == "metal" else 0.0)
		m.set_shader_parameter("glowing", power)
		_made[key] = m
	return _made[key]

static func _art(what: String) -> Material:
	if not _made.has("art" + what):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/art_%s.png" % what)
		m.roughness = 0.8
		_made["art" + what] = m
	return _made["art" + what]

static func _flat(kind: String) -> Material:
	var key := kind + (paper if kind == "print" else "")
	if not _made.has(key):
		var m := StandardMaterial3D.new()
		if kind == "print":
			m.albedo_texture = load("res://assets/textures/wall_%s.png" % paper)
			m.uv1_scale = Vector3.ONE * 1.55
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			m.roughness = 0.95
		else:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.62, 0.8, 1.0, 0.13)
			m.roughness = 0.04
			m.metallic_specular = 0.9
		_made[key] = m
	return _made[key]

## A dressed copy. tints: {"material name": Color}.
static func model(id: String, tints := {}) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load("res://assets/toys/%s.glb" % id)
	var n: Node3D = _scenes[id].instantiate()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src:
				var name := src.resource_name
				mi.set_surface_override_material(i, stuff(name.get_slice("__", 0), tints.get(name, src.albedo_color), src.roughness, src.emission_energy_multiplier if src.emission_enabled else 0.0, name.get_slice("__", 1)))
	return n

## Its moving pieces, by name.
static func parts(n: Node) -> Dictionary:
	var out := {}
	for q: Node3D in n.find_children("*", "Node3D", true, false):
		out[String(q.name)] = q
	return out

## Puts everything in a model on one side of the wall: 1 is indoors, 2 is outdoors.
static func side(n: Node, layer: int) -> void:
	for mi: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		mi.layers = layer

## Gives one piece its own copy of its paint, so that it can change on its own.
static func own(n: Node, only := "") -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	var all: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		all.append(n)
	for mi: MeshInstance3D in all:
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m and (only == "" or (src and src.resource_name.contains(only))):
				m = m.duplicate()
				mi.set_surface_override_material(i, m)
				out.append(m)
	return out
