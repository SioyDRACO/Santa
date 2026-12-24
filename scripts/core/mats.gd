class_name Mats
extends RefCounted
## Turns the plain colours that come out of Blender into wool, wood, tin, fur, paper and so on.
## A Blender material called "knit__red" keeps its colour and gets knitted; ALIAS covers the ones named after the thing itself.

## Texture repeats per metre, bump strength, soft edge light, creases laid over the top.
const KINDS := {
	"knit": [2.4, 1.0, 0.4, 0.0], "stripe": [2.6, 0.7, 0.35, 0.8], "felt": [2.0, 0.8, 0.4, 0.45], "velvet": [1.6, 0.6, 0.8, 0.8], "burlap": [2.3, 1.0, 0.25, 0.7], "canvas": [2.6, 0.7, 0.25, 0.7], "ribbon": [2.0, 0.5, 0.1, 0.0],
	"wood": [1.1, 0.9, 0.0, 0.0], "planks": [0.56, 1.0, 0.0, 0.0], "paintwood": [1.4, 0.8, 0.0, 0.0], "metal": [1.6, 0.6, 0.0, 0.0], "gloss": [1.1, 0.5, 0.0, 0.0], "leather": [3.4, 0.7, 0.1, 0.5], "stone": [1.1, 1.0, 0.0, 0.0],
	"cardboard": [3.2, 0.7, 0.0, 0.25], "crumb": [2.6, 1.0, 0.1, 0.0], "skin": [2.2, 0.5, 0.3, 0.0], "snow": [0.7, 1.0, 0.35, 0.0], "brick": [0.9, 1.0, 0.0, 0.0], "hazard": [2.0, 0.6, 0.0, 0.0],
	"wrap_red": [1.8, 1.0, 0.1, 0.0], "wrap_green": [1.8, 1.0, 0.1, 0.0], "wrap_blue": [1.8, 1.0, 0.1, 0.0], "wrap_kraft": [1.8, 1.0, 0.1, 0.0], "hair": [1.6, 0.9, 0.5, 0.0],
	"shingle": [0.42, 1.0, 0.0, 0.0], "siding": [0.4, 1.0, 0.0, 0.0], "tiles": [0.5, 0.6, 0.0, 0.0], "quilt": [0.9, 1.0, 0.25, 0.4], "plaid_red": [1.3, 0.0, 0.3, 0.6], "plaid_green": [1.3, 0.0, 0.3, 0.6],
	"candy": [2.2, 0.0, 0.0, 0.0], "hearts": [1.5, 0.0, 0.25, 0.7], "paper": [1.0, 0.0, 0.0, 0.0], "drawing": [1.0, 0.0, 0.0, 0.0],
	"paper_living": [0.36, 0.0, 0.0, 0.0], "paper_kitchen": [0.36, 0.0, 0.0, 0.0], "paper_bed": [0.36, 0.0, 0.0, 0.0], "paper_play": [0.36, 0.0, 0.0, 0.0], "paper_hall": [0.36, 0.0, 0.0, 0.0],
}
## Which real material each plainly named one is. A name ending in * covers everything that starts that way.
const ALIAS := {
	"metal": ["gold", "brass", "iron", "tin", "tin_in", "wire"], "leather": ["leather", "sole", "hoof", "vinyl_dark"], "skin": ["skin", "kid_skin", "nose", "kid_nose", "cheek", "freckle", "cat_nose"], "stone": ["stone", "coal"],
	"gloss": ["fridge", "oven", "hoob", "car_paint", "sleigh_red", "plate", "plate_b", "bowl", "rimred", "vinyl_*", "trap_*", "train_*", "bauble*", "mug*", "marble*", "gum*", "rg*", "bus", "ball_a", "berry", "bobble", "btn", "syrup_bottle", "loop*", "wax", "icing", "jam"],
	"paintwood": ["paintwood*", "crayon*", "carrot*"], "ribbon": ["ribbon_*", "felt__bow"], "crumb": ["felt__ginger", "felt__bread", "felt__crust", "felt__toast", "felt__cookie", "choc"], "burlap": ["felt__sack", "felt__cone", "felt__rope"],
	"canvas": ["felt__curtain", "felt__sheet", "felt__pillow", "felt__tent_in", "felt__plaster"], "velvet": ["felt__armchair", "felt__seat"], "wood": ["logend"], "cardboard": ["cerealbox", "felt__card*"],
}
## Fur: strands per metre across and down, length, how much it hangs, layers, curl, darkness at the roots.
const COATS := {
	"beard": [2.0, 0.7, 0.05, 0.75, 15, 0.0, 0.62], "tache": [2.2, 0.9, 0.028, 0.4, 11, 0.0, 0.66], "white": [1.7, 1.7, 0.045, 0.25, 12, 0.0, 0.6], "cuff": [1.9, 1.9, 0.04, 0.25, 11, 0.0, 0.6], "trim": [2.6, 2.6, 0.024, 0.2, 9, 0.0, 0.62],
	"cat": [2.6, 1.9, 0.024, 0.5, 11, 0.0, 0.5], "teddy": [2.9, 2.9, 0.02, 0.1, 9, 0.02, 0.55], "puppy": [2.4, 1.7, 0.03, 0.4, 11, 0.0, 0.5], "deer": [3.0, 2.0, 0.016, 0.6, 7, 0.0, 0.55], "mane": [1.8, 0.8, 0.05, 0.6, 12, 0.0, 0.45],
	"curls": [1.15, 1.15, 0.075, 0.1, 17, 0.035, 0.3], "rug": [1.6, 1.6, 0.03, 0.1, 9, 0.02, 0.5],
}
## Skin stays warm in blue night light instead of going grey.
const WARM := {"skin": 0.24, "nose": 0.2, "kid_skin": 0.14, "kid_nose": 0.14, "cheek": 0.12}
static var _made := {}
static var _scenes := {}
static var _names := {}
static var _furred := {}

static func _tex(m: ShaderMaterial, slot: String, path: String) -> void:
	if ResourceLoader.exists(path):
		m.set_shader_parameter(slot, load(path))

static func textured(kind: String, color := Color.WHITE, rough := 0.9, world := false, zoom := 1.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s|%s" % [kind, color.to_html(), rough, world, zoom]
	if _made.has(key):
		return _made[key]
	var k: Array = KINDS[kind]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = load("res://assets/textures/%s.png" % kind)
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = world
	m.uv1_scale = Vector3.ONE * float(k[0]) * zoom
	m.uv1_triplanar_sharpness = 6.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if ResourceLoader.exists("res://assets/textures/%s_r.png" % kind):
		m.roughness_texture = load("res://assets/textures/%s_r.png" % kind)
		m.roughness = minf(1.0, rough * 1.3)
	if k[1] > 0.0:
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures/%s_n.png" % kind)
		m.normal_scale = k[1]
	if k[2] > 0.0:
		m.rim_enabled = true
		m.rim = k[2]
		m.rim_tint = 0.7
	_made[key] = m
	return m

## The same for models, which bring their own texture coordinates (see surface.gdshader).
static func surface(kind: String, color := Color.WHITE, rough := 0.9, metal := 0.0, warm := 0.0) -> ShaderMaterial:
	var key := "surface|%s|%s|%s|%s|%s" % [kind, color.to_html(), rough, metal, warm]
	if not _made.has(key):
		var k: Array = KINDS[kind]
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/world/surface.gdshader")
		m.set_shader_parameter("tint", color)
		_tex(m, "albedo_tex", "res://assets/textures/%s.png" % kind)
		_tex(m, "normal_tex", "res://assets/textures/%s_n.png" % kind)
		_tex(m, "rough_tex", "res://assets/textures/%s_r.png" % kind)
		m.set_shader_parameter("repeats", k[0])
		m.set_shader_parameter("bumps", k[1])
		m.set_shader_parameter("sheen", k[2])
		m.set_shader_parameter("folds", k[3])
		if k[3] > 0.0:
			_tex(m, "fold_tex", "res://assets/textures/folds_n.png")
		m.set_shader_parameter("roughness", rough)
		m.set_shader_parameter("metallic", metal)
		m.set_shader_parameter("warm", warm)
		if kind == "skin":
			m.set_shader_parameter("stain", Color(1.0, 0.46, 0.42))
		m.set_shader_parameter("sparkle", 0.8 if kind == "snow" else 0.0)
		m.set_shader_parameter("satin", 0.6 if kind in ["ribbon", "hair"] else 0.0)
		_made[key] = m
	return _made[key]

static func coat(id: String, color: Color) -> ShaderMaterial:
	var key := "coat|%s|%s" % [id, color.to_html()]
	if not _made.has(key):
		var c: Array = COATS.get(id.get_slice("_", 0), COATS.white)
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/world/fur.gdshader")
		m.set_shader_parameter("tint", color)
		m.set_shader_parameter("strands", load("res://assets/textures/fur.png"))
		m.set_shader_parameter("repeats", Vector2(c[0], c[1]))
		m.set_shader_parameter("len", c[2])
		m.set_shader_parameter("droop", c[3])
		m.set_shader_parameter("curl", c[5])
		m.set_shader_parameter("shadow", c[6])
		_made[key] = m
	return _made[key]

static func leaf(kind: String, color := Color.WHITE) -> ShaderMaterial:
	var key := "leaf|%s|%s" % [kind, color.to_html()]
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/world/leaf.gdshader")
		m.set_shader_parameter("tint", color)
		m.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % kind))
		m.set_shader_parameter("wind", 1.0 if kind == "fir_snow" else 0.0)
		_made[key] = m
	return _made[key]

static func plain(color: Color, rough := 0.6, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := "plain|%s|%s|%s|%s" % [color.to_html(), rough, metal, glow]
	if not _made.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = glow
		_made[key] = m
	return _made[key]

## Paper with something drawn on it, just bright enough to read by firelight.
static func lit_paper(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.95
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.14
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

## A dressed copy of a model. tints: {"material name": Color}.
static func model(id: String, tints := {}) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load("res://assets/models/%s.glb" % id)
	var n: Node3D = _scenes[id].instantiate()
	dress(n, tints)
	return n

## The separate moving pieces of a model, by name.
static func parts(n: Node) -> Dictionary:
	var out := {}
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		out[String(mi.name)] = mi
	return out

## What a Blender material is really made of, or "" for things that are just a colour.
static func kind_of(name: String) -> String:
	if not _names.has(name):
		var k := name.get_slice("__", 0) if name.contains("__") else ""
		for real: String in ALIAS:
			for a: String in ALIAS[real]:
				if name == a or (a.ends_with("*") and name.begins_with(a.trim_suffix("*"))):
					k = real
		_names[name] = k
	return _names[name]

static func dress(n: Node, tints := {}) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.mesh = _fluffed(mi.mesh)
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src == null:
				continue
			var name := src.resource_name
			var color: Color = tints.get(name, src.albedo_color)
			var kind := kind_of(name)
			var m: Material = null
			if src.emission_enabled:
				m = plain(color, src.roughness, src.metallic, src.emission_energy_multiplier) if tints.has(name) else null
			elif kind == "fur":
				m = coat(name.get_slice("__", 1), color)
			elif kind == "fir" or kind == "fir_snow":
				m = leaf(kind, color)
			elif KINDS.has(kind):
				var mapped := (mi.mesh as ArrayMesh).surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2
				m = surface(kind, color, src.roughness, src.metallic, WARM.get(name, 0.0)) if mapped else textured(kind, color, src.roughness)
			elif tints.has(name):
				m = plain(color, src.roughness, src.metallic)
			if m:
				mi.set_surface_override_material(i, m)

## Stacks up the layers that fur.gdshader needs. Done once for each mesh.
static func _fluffed(mesh: Mesh) -> Mesh:
	if _furred.has(mesh):
		return _furred[mesh]
	var hairy := false
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i)
		hairy = hairy or (m != null and kind_of(m.resource_name) == "fur")
	if not hairy:
		_furred[mesh] = mesh
		return mesh
	var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var m := mesh.surface_get_material(i)
		if m != null and kind_of(m.resource_name) == "fur":
			a = _stack(a, COATS.get(m.resource_name.get_slice("__", 1).get_slice("_", 0), COATS.white)[4])
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(i, m)
	_furred[mesh] = out
	_furred[out] = out
	return out

static func _stack(a: Array, layers: int) -> Array:
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	var tri: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var ink := PackedColorArray()
	var index := PackedInt32Array()
	for l in layers + 1:
		for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			if a[k] != null:
				if out[k] == null:
					out[k] = a[k].duplicate()
				else:
					out[k].append_array(a[k])
		var c := PackedColorArray()
		c.resize(n)
		c.fill(Color(float(l) / layers, 0, 0))
		ink.append_array(c)
		var t := tri.duplicate()
		if l > 0:
			for q in t.size():
				t[q] += n * l
		index.append_array(t)
	out[Mesh.ARRAY_COLOR] = ink
	out[Mesh.ARRAY_INDEX] = index
	return out
