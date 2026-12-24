extends "res://tests/shots.gd"
## Knocks Santa about upstairs many times and reports any frame where he is inside or under a floor he never left.
func _ready() -> void:
	seed(4)
	lv = Level.new()
	add_child(lv)
	lv.set_process(false)
	lv.build(false)
	await _enter()
	var bad := 0
	for n in 300:
		seed(n)
		lv.cookies = 9
		lv._glass_n = 5
		lv.santa.safe = 0.0
		lv.santa.mode = "play"
		_put([27.4, 26.4, 22.0, 28.2, 12.0, 25.6][n % 6], 4.6 + 0.6 * (n % 3))
		var log := ""
		var dir := float(n / 6 % 3 - 1)
		for i in 150:
			lv.ctl = {x = dir, jump = i % 40 == 9, hold = i % 40 < 20, down = false}
			lv.step(1.0 / 60.0)
			if i % 5 == 0:
				lv.looks(1.0 / 12.0)
			var s = lv.santa
			var x: float = s.at.x - Level.HOUSE_X
			log += "(%.1f,%.1f,%s)" % [x, s.at.y, s.mode] if i % 8 == 0 else ""
			var seen: float = (s.get_child(0) as Node3D).global_transform.translated_local(Vector3(0, 0.75, 0)).origin.y
			if s.mode != "glass" and x < 30.5 and ((s.at.y < 4.55 and s.at.y > 2.9) or (s.at.y > 4.5 and absf(seen - s.at.y - 0.75) > 0.6)):
				bad += 1
				if bad <= 5:
					print("THROUGH n=%d i=%d dir=%.0f x=%.2f y=%.2f seen=%.2f mode=%s " % [n, i, dir, x, s.at.y, seen, s.mode], log.right(170))
				break
	print("FALL TEST bad=", bad, " of 300")
	get_tree().quit()
