extends Node
## Plays the houses over and over without drawing them, roughly the way a person would.
## -- <good|fair|new> <house 1-6> <tries>
const SKILLS := {
	"good": {"lag": 0.16, "notice": 0.95, "early": 0.15, "mash": 6.5, "late": 0.35, "clumsy": 0.04, "wobble": 0.06},
	"fair": {"lag": 0.28, "notice": 0.80, "early": 0.35, "mash": 5.0, "late": 0.55, "clumsy": 0.14, "wobble": 0.14},
	"new": {"lag": 0.45, "notice": 0.50, "early": 0.55, "mash": 3.6, "late": 0.90, "clumsy": 0.32, "wobble": 0.28},
}
var game: Evening
var me := {}
var clock := 0.0
var next := 0.0
var press := 0.0
var use_in := -1.0
var way := Vector2.ZERO
var seen := {}  # which dangers have been noticed, and which traps have been forgotten about

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	me = SKILLS[a[0]]
	var n := int(a[1]) - 1
	Evening.auto = true
	Evening.first = n
	game = Evening.new()
	add_child(game)
	await get_tree().process_frame
	var tries := int(a[2])
	var done := 0
	var first := 0
	var sums := {}
	var times: Array[float] = []
	var stop := Time.get_ticks_msec() + 40000
	var i := 0
	while i < tries and Time.get_ticks_msec() < stop:
		if i > 0:
			game.build(n)
			game.lull = 1.0
			game.lively = 1.0
			game.begin()
		var got := false
		for again in 3:  # the same house again, a little kinder every time
			_run()
			for k: String in game.stats:
				sums[k] = sums.get(k, 0.0) + game.stats[k]
			sums["n"] = sums.get("n", 0) + 1
			if game.result == "done":
				got = true
				times.append(game.played)
				if again == 0:
					first += 1
				break
			var kind := [game.lull, game.lively]
			game.build(n)
			game.lull = kind[0]
			game.lively = kind[1]
			game.begin()
		done += int(got)
		i += 1
		if i % 4 == 0:
			await get_tree().process_frame
	times.sort()
	var line := "%-4s house %d: first try %2d of %d, within three tries %2d. Median %d s. Each try:" % [a[0], n + 1, first, i, done, int(times[times.size() / 2]) if times else -1]
	for k: String in ["hits", "sprung", "saves", "bumps", "screams", "too_late", "woken", "hugs", "lost"]:
		line += " %s %.1f" % [k, sums.get(k, 0.0) / float(sums.n)]
	print(line)
	get_tree().quit()

func _run() -> void:
	clock = 0.0
	next = 0.0
	use_in = -1.0
	seen.clear()
	while game.result == "" and clock < 300.0:
		_think(1.0 / 60.0)
		game.step(1.0 / 60.0)
		clock += 1.0 / 60.0
	if game.result == "":
		game.result = "slow"
		print("house %d SLOW: santa %s %s aching %s held %s way %s, kids %s, gifts %s" % [game.number + 1, game.nick.at, game.nick.state, game.nick.aching, game.held, way, game.kids.map(func(k): return [k.state, k.at, k.close, k.goal.kind if k.goal else ""]), game.gifts.map(func(g): return [g.id, g.where, g.at])])

func _think(dt: float) -> void:
	var n := game.nick
	if n.state == "hug":
		if game.hug_t > me.late:
			press -= dt
			if press <= 0.0:
				press = randf_range(0.75, 1.25) / me.mash
				game.ctl.dive = true
		game.ctl.move = Vector2.ZERO
		return
	if use_in >= 0.0:
		use_in -= dt
		if use_in < 0.0:
			game.ctl.use = true
	elif not game.what().is_empty() and not game.what().get("quiet", false):
		use_in = me.lag * randf_range(0.6, 1.3)
	next -= dt
	if next > 0.0:
		return
	next = me.lag * randf_range(0.5, 1.2)
	way = _where()
	game.ctl.move = way.rotated(randfn(0.0, me.wobble))

func _where() -> Vector2:
	var n := game.nick
	var h := game.house
	var to := h.hearth
	if n.aching:
		to = h.window_at
	else:
		var k := game.danger()
		if k and k.close > me.early:
			var id := k.get_instance_id() + int(k.t) * 0
			if not seen.has(id):
				seen[id] = randf() < me.notice
			if seen[id]:
				var d := k.at - n.at
				if d.length() < 2.6 and d.length() > 1.1 and k.close > 0.6 and n.ahead().dot(d.normalized()) > 0.9:
					game.ctl.dive = true
				return d.normalized()
		else:
			for q in game.kids:
				if q.state != "walk":
					seen.erase(q.get_instance_id())
		if game.held >= 0 and game.gifts[game.held].id == "teddy":
			var best: Kiddo = null
			for q in game.kids:
				if q.asleep() and not q.elder and not q.state in ["cuddle", "bed", "doze", "air", "ride"] and (best == null or q.at.distance_to(n.at) < best.at.distance_to(n.at)):
					best = q
			if best:
				to = best.at
			else:
				game.ctl.use = true
				return Vector2.ZERO
		elif game.held >= 0:
			to = h.spots[game.held]
		else:
			var near := INF
			for g in game.gifts:
				if g.where == "floor" and g.id != "teddy" and n.at.distance_to(g.at) < near:
					near = n.at.distance_to(g.at)
					to = g.at
			if near == INF:
				to = h.sack_at + (n.at - h.sack_at).normalized() * 0.8 if game.left() > 0 else h.hearth
	var path := h.route(n.at, to)
	var d: Vector2 = (path[0] if path.size() and n.at.distance_to(path[0]) > 0.15 else (path[1] if path.size() > 1 else to)) - n.at
	if d.length() < 0.12:
		return Vector2.ZERO
	d = d.normalized()
	for s in game.snags:
		if not s.armed:
			continue
		if not seen.has(s.get_instance_id()) or randf() < 0.01:
			seen[s.get_instance_id()] = randf() > me.clumsy
		if not seen[s.get_instance_id()]:
			continue
		if s.kind == "train":
			var ahead := n.at + d * 0.8
			if s.on_track(ahead, 0.55) and not s.on_track(n.at, 0.5) and (s.due(ahead) < 1.0 or range(3).any(func(i): return Vector2(s.car(i).x, s.car(i).y).distance_to(ahead) < 1.1)):
				return Vector2.ZERO
			if s.on_track(n.at, 0.6) and s.due(n.at) < 0.9:
				return (n.at - s.seat()).normalized() if n.at.distance_to(s.seat()) < 1.0 else d
			continue
		var o := s.at - n.at
		if o.length() < 1.5 and o.normalized().dot(d) > 0.45:
			var side := signf(o.cross(d)) if absf(o.cross(d)) > 0.05 else 1.0
			d = (d + o.normalized().orthogonal() * -side * 1.5).normalized()
	if game.chase:
		for k in game.kids:
			if not k.asleep() and k.at.distance_to(n.at) < 1.9:
				d = (d + (n.at - k.at).normalized() * 0.9).normalized()
	return d
