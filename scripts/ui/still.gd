class_name Still
extends SubViewport
## A few models with their own light, for the things on screen that are real objects.

var root := Node3D.new()
var cam := Camera3D.new()
var _awake := 0.0

func setup(px: Vector2i, fov := 24.0) -> Still:
	size = px
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = UPDATE_ONCE
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c9b4b8")
	e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 6.0
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	for q: Array in [[Vector3(-38, -36, 0), Color("ffd9ac"), 1.1], [Vector3(-20, 150, 0), Color("a8bcff"), 0.6]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_color = q[1]
		l.light_energy = q[2]
		l.shadow_enabled = q[2] > 1.0
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		l.directional_shadow_max_distance = 12.0
		add_child(l)
	cam.fov = fov
	add_child(cam)
	add_child(root)
	return self

func look(from: Vector3, to: Vector3) -> Still:
	cam.position = from
	cam.basis = Basis.looking_at(to - from)
	return self

## Redraws for this long, then goes back to sleep. A still picture costs nothing.
func wake(time: float) -> void:
	_awake = maxf(_awake, time)
	render_target_update_mode = UPDATE_ALWAYS

func _process(dt: float) -> void:
	if _awake > 0.0:
		_awake -= dt
		if _awake <= 0.0:
			render_target_update_mode = UPDATE_ONCE
