class_name Doll
extends Node3D
## A wooden figure: where it stands, which way it looks, and how it wobbles when it moves.

var at := Vector2.ZERO
var up := 0.0
var vel := Vector2.ZERO
var face := 0.0  # which way it looks; 0 is towards the viewer
var r := 0.4
var house: Dollhouse
var game: Evening
var state := "idle"
var t := 0.0  # how long it has been in this state
var model: Node3D
var p := {}
var stride := 0.0
var tilt := Vector3.ZERO  # the whole figure, for tumbling
var _home := {}
var _want := {}
var _shift := {}
var _sq := 0.0
var _sqv := 0.0
var _sway := Vector2.ZERO
var _last := Vector2.ZERO

func dress(id: String) -> void:
	model = Toy.model(id)
	add_child(model)
	p = Toy.parts(model)
	for k: String in p:
		_home[k] = (p[k] as Node3D).position

func go(s: String) -> void:
	state = s
	t = 0.0

func look_along(d: Vector2, k := 1.0) -> void:
	if d.length() > 0.01:
		face = lerp_angle(face, atan2(d.x, d.y), k)

func ahead() -> Vector2:
	return Vector2(sin(face), cos(face))

func thump(power := 0.25) -> void:
	_sqv -= power * 14.0

## Where a piece should turn to. It gets there by itself.
func pose(part: String, turn: Vector3, shift := Vector3.ZERO) -> void:
	_want[part] = turn
	_shift[part] = shift

## How the figure is drawn. k is how quickly the pieces follow.
func settle(dt: float, k := 15.0) -> void:
	var f := 1.0 - exp(-dt * k)
	for n: String in _want:
		var q: Node3D = p[n]
		q.rotation = q.rotation.lerp(_want[n], f)
		q.position = q.position.lerp((_home[n] as Vector3) + (_shift[n] as Vector3), f)
	_sqv += (-_sq * 260.0 - _sqv * 13.0) * dt
	_sq = clampf(_sq + _sqv * dt, -0.45, 0.4)
	# It rocks against whatever it was just doing, like a roly-poly
	var a := (vel - _last) / maxf(dt, 0.001)
	_last = vel
	_sway = _sway.lerp((a * 0.012).limit_length(0.28), 1.0 - exp(-dt * 9.0))
	position = Vector3(at.x, up, at.y)
	var local := _sway.rotated(face)
	model.basis = Basis.from_euler(Vector3(0, face, 0)) * Basis.from_euler(Vector3(-local.y, 0, local.x) + tilt) * Basis.from_scale(Vector3(1.0 - _sq * 0.55, 1.0 + _sq, 1.0 - _sq * 0.55))
