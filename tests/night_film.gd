extends "res://tests/night_bot.gd"
## Films a pretend player: lots of small pictures, one after another, on one sheet. "-- middling 1 1 every=0.4 seed=107 from=0"
func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var every := 0.4
	var s := 107
	var from := 0.0
	var name_ := "film"
	for q: String in a.duplicate():
		if q.contains("="):
			a.erase(q)
			match q.get_slice("=", 0):
				"every": every = float(q.get_slice("=", 1))
				"seed": s = int(q.get_slice("=", 1))
				"from": from = float(q.get_slice("=", 1))
				"name": name_ = q.get_slice("=", 1)
	who = a[0]
	_k = KINDS[who]
	get_window().size = Vector2i(1280, 720)
	n = load("res://scenes/sleepwalkers.tscn").instantiate()
	n.auto = func(_n): return {move = Vector2.ZERO, dive = false, use = false, tap = false, fire = false, aim = {}}
	add_child(n)
	n.set_process(false)
	n.hud._dark.color.a = 0.0
	seed(s)
	n.begin(int(a[2]))
	n._t = 0.0
	var shots: Array[Image] = []
	var t := 0.0
	var next := from
	while shots.size() < 30 and t < 120.0:
		for i in 3:
			t += 1.0 / 60.0
			if n.state != "over":
				n.ctl = _think(1.0 / 60.0)
				n.step(1.0 / 60.0)
			n.looks(1.0 / 60.0)
		if t >= next:
			next += every
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.resize(400, 225, Image.INTERPOLATE_LANCZOS)
			shots.append(img)
			if n.state == "over":
				break
		else:
			await get_tree().process_frame
	var sheet := Image.create(2000, 225 * ceili(shots.size() / 5.0), false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(0, 0, 400, 225), Vector2i(i % 5 * 400, i / 5 * 225))
	sheet.save_png("res://shots/night_%s.png" % name_)
	print("filmed %d frames, ended %s: %s" % [shots.size(), n.state, n.result])
	get_tree().quit()
