class_name Outside
extends Node3D
## The same house from the street. Quiet, snowy, and just for a moment not quiet at all.

const FAR := Vector3(400, 0, 0)  # well away from the living room
const WIN := Vector3(2.0, 2.05, 1.32)
var yelling := 0.0
var street: Street
var santa: Santa
var _hush: Array[MeshInstance3D] = []  # windows of the neighbours who are still asleep
var _lamps: Array[OmniLight3D] = []
var _glow: OmniLight3D
var _big: Node3D
var _out := INF  # when he appeared
var _up := INF  # when they woke up
var _some := 0
var _lit_now := 0
var _t := 0.0

func build() -> void:
	position = FAR
	street = Street.new()
	add_child(street)
	street._hole = Vector2(-0.6, 12.6)
	street._sky()
	if DisplayServer.get_name() == "headless":
		return
	street._ground()
	street._forest()
	street._snowfall()
	street.snow.position = Vector3(-2, 9, 4)
	var trim := Color("f3ead8")
	House.slab(street, Vector3(-0.25, 0, -4.0), Vector3(12.25, 2.0 * House.D - 0.4, 1.04), Mats.textured("siding", Color("e0b36a"), 0.8))
	House.facade(street, 12.0, Color("e0b36a"), trim)
	House.roof(street, 12.0, Color("7a4a3c"), Color("e0b36a"), trim)
	# The neighbours. The first one gets the best view of him.
	for q: Array in [[-10.4, -9.5, 7.0, Color("c7737a"), Color("4a6a63"), 0.0], [-6.4, -24.0, 9.0, Color("8f8fc0"), Color("6b4a6e"), 0.0], [-20.5, -21.0, 9.0, Color("a9b88a"), Color("7a4a3c"), 0.0]]:
		var n := Node3D.new()
		n.position = Vector3(q[0], -0.2, q[1])
		street.add_child(n)
		House.slab(n, Vector3(-0.25, 0, -4.0), Vector3(q[2] + 0.25, 2.0 * House.D - 0.4, 1.04), Mats.textured("siding", q[3], 0.8))
		House.facade(n, q[2], q[3], trim)
		House.roof(n, q[2], q[4], q[3], trim)
		for mi: MeshInstance3D in n.find_children("ext_window", "MeshInstance3D", true, false):
			_hush.append(mi)
		var l := OmniLight3D.new()
		l.position = n.position + Vector3(q[2] * 0.5, 3.6, 4.4)
		l.light_color = Color("ffb060")
		l.omni_range = 8.0
		street.add_child(l)
		_lamps.append(l)
	for q: Array in [[-4.9, -0.6, 0.8], [-12.0, -4.0, 1.5], [-1.9, -14.0, 1.6], [-13.5, -13.0, 1.8]]:
		House.put(street, "pine", Vector3(q[0], -0.1, q[1]), q[0] * 47.0, q[2])
	for i in 6:
		street._mound(Vector3(0.4 + i * 1.5, -0.3, 2.1 + 0.2 * (i % 2)), i * 53.0, 0.85)
	_glow = OmniLight3D.new()
	_glow.position = Vector3(WIN.x - 0.4, WIN.y + 1.2, 3.6)
	_glow.light_color = Color("ffd9a0")
	_glow.light_energy = 2.0
	_glow.omni_range = 4.6
	street.add_child(_glow)
	santa = Santa.new()
	street.add_child(santa)
	santa.mode = "scene"
	(santa._parts.Sack as Node3D).hide()
	_big = Saver.big_mouth(santa._parts.Head)
	_blush()
	away()

func _blush() -> void:
	for mi: MeshInstance3D in santa.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			var src := mi.mesh.surface_get_material(i)
			if m and src and src.resource_name in ["skin", "nose", "cheek"]:
				var own := m.duplicate() as ShaderMaterial
				own.set_shader_parameter("tint", (own.get_shader_parameter("tint") as Color).lerp(Color("d62a1c"), 0.8))
				mi.set_surface_override_material(i, own)

## The first few windows have their lights on.
func _lit(some: int) -> void:
	_lit_now = some
	var dark := Mats.plain(Color("1a2138"), 0.12)
	for i in _hush.size():
		var mi := _hush[i]
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(s).resource_name == "warm_glass":
				mi.set_surface_override_material(s, null if i < some else dark)
	for i in _lamps.size():
		_lamps[i].light_energy = 2.0 if some > i * 7 else 0.0

func away() -> void:
	yelling = 0.0
	if street:
		for n in street.get_children():
			if n is Node3D and not n is Light3D:
				(n as Node3D).hide()
		street.mood(1.0)
		if _glow:
			_glow.hide()

## Everybody out there is asleep, for now.
func come(_which: int) -> void:
	yelling = 0.0
	_t = 0.0
	_out = INF
	_up = INF
	for n in street.get_children():
		if n is Node3D:
			(n as Node3D).show()
	street.mood(0.0)
	street.moon.light_energy = 0.55
	if santa:
		santa.hide()
		_lit(0)

func lean_out() -> void:
	_out = _t

func wake_up(which: int) -> void:
	_up = _t
	_some = 7 + which * 6

func view() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-1.0)), FAR + Vector3(-0.75, 2.6, 9.0))
func word_at() -> Vector3:
	return FAR + Vector3(-1.9, 3.7, 1.6)
func neighbour_at() -> Vector3:
	return FAR + Vector3(-7.0, 2.5, -7.4)

func looks(dt: float) -> void:
	_t += dt
	if santa == null:
		return
	if _t > _up and _lit_now < mini(_some, _hush.size()) and _t - _up > _lit_now * 0.055:  # one after another
		_lit(_lit_now + 1)
		Sfx.play("click", -7, 0.12)
	yelling = maxf(0.0, yelling - dt * 0.5)
	var y := smoothstep(0.0, 0.35, yelling)
	var k := clampf((_t - _out) / 0.14, 0.0, 1.0)
	var draw := smoothstep(0.0, 0.24, _t - _out)  # one big breath first
	santa.visible = k > 0.0
	santa.vel = Vector2.ZERO
	santa.animate(dt)
	santa.scale = Vector3.ONE
	santa.position = WIN + Vector3(0.0, -0.62 + 0.08 * draw, lerpf(-1.5, -0.62, k) + 0.1 * y)
	santa.rotation = Vector3(0.3 * k - 0.12 * draw + 0.72 * y, -0.38 + sin(_t * 41.0) * 0.03 * y, 0)
	for q: Array in [["ArmR", -0.5], ["ArmL", 0.5]]:
		var n := santa._parts[q[0]] as Node3D
		n.basis = Basis(Vector3.RIGHT, -1.0 - 1.4 * y) * Basis(Vector3.BACK, q[1]) * (santa._rest[q[0]] as Transform3D).basis
	for id in ["ForeR", "ForeL"]:
		(santa._parts[id] as Node3D).transform = santa._rest[id]
	(santa._parts.Head as Node3D).rotation = Vector3(-0.25 * draw - 0.35 * y, 0, sin(_t * 37.0) * 0.05 * y)
	_big.visible = y > 0.02
	Saver.shout(santa, _big, y, _t)
	santa._puppet.pull()
