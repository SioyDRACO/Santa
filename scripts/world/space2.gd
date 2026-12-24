class_name Space2
extends RefCounted
## A tiny side-on collision world: solid boxes, plus one-way floors and slopes.
## It runs without rendering, so tests can play whole levels quickly.

const STEP := 0.36
var walls: Array[Rect2] = []
var floors: Array[Dictionary] = []

func wall(x0: float, y0: float, x1: float, y1: float) -> void:
	walls.append(Rect2(x0, y0, x1 - x0, y1 - y0))

## extra: bounce (launch speed), vx (moving floor), kind (what it is made of).
func ledge(x0: float, y0: float, x1: float, y1: float, extra := {}) -> Dictionary:
	var f := {a = Vector2(x0, y0), b = Vector2(x1, y1), bounce = 0.0, vx = 0.0, kind = ""}
	f.merge(extra, true)
	floors.append(f)
	return f

static func height(f: Dictionary, x: float) -> float:
	var a: Vector2 = f.a
	var b: Vector2 = f.b
	return lerpf(a.y, b.y, clampf((x - a.x) / maxf(0.001, b.x - a.x), 0.0, 1.0))

## Moves a box standing at p (middle of its feet) by d.
func move(p: Vector2, d: Vector2, half: float, tall: float, grounded: bool, drop: bool) -> Dictionary:
	var out := {p = p, floor = {}, side = 0, head = false}
	var x := p.x + d.x
	for w in walls:
		if p.y + (STEP if grounded else 0.03) >= w.end.y or p.y + tall <= w.position.y + 0.03:  # a head touching the ceiling is not a side hit
			continue
		if x + half > w.position.x and x - half < w.end.x:
			var left := x < w.get_center().x
			x = w.position.x - half if left else w.end.x + half
			out.side = 1 if left else -1
	var y := p.y + d.y
	if d.y > 0.0:
		for w in walls:
			if x + half * 0.7 > w.position.x and x - half * 0.7 < w.end.x and p.y + tall <= w.position.y + 0.06 and y + tall > w.position.y:
				y = w.position.y - tall - 0.002
				out.head = true
	else:
		var best := -INF
		var low := y - (STEP * 0.85 if grounded else 0.0)
		for f in floors:
			if drop or f.get("off", false) or x + half * 0.5 < f.a.x or x - half * 0.5 > f.b.x:
				continue
			var fy := height(f, x)
			var lean := absf((f.b.y - f.a.y) / maxf(0.001, f.b.x - f.a.x) * d.x)
			if fy <= p.y + (STEP if grounded else 0.05) + lean and fy >= low and fy > best:
				best = fy
				out.floor = f
		for w in walls:
			if x + half * 0.7 > w.position.x and x - half * 0.7 < w.end.x and w.end.y <= p.y + (STEP if grounded else 0.05) and w.end.y >= low and w.end.y > best:
				best = w.end.y
				out.floor = {a = Vector2(w.position.x, best), b = Vector2(w.end.x, best), bounce = 0.0, vx = 0.0, kind = "solid"}
		if best > -INF:
			y = best
	out.p = Vector2(x, y)
	return out
