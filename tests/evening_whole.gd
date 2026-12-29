extends "res://tests/evening_bot.gd"
## Sits down and plays the real game, scenes and all, faster than life: -- <first house> <last house>
var _was := ""
var _home := -1
var _last := 0
var _rest := 0.0
var _began := 0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.time_scale = 5.0
	Settings.path = "user://test_settings.cfg"
	Evening.puppet = true
	Evening.first = int(a[0]) - 1
	_last = int(a[1])
	me = SKILLS["fair"]
	_began = Time.get_ticks_msec()
	game = Evening.new()
	add_child(game)
	get_tree().create_timer(85.0, true, false, true).timeout.connect(func():
		print("whole: OUT OF TIME in house %d, %s %s" % [game.number + 1, game.mode, game.shots.scene])
		get_tree().quit(1))

func _process(delta: float) -> void:
	var now := "%d %s %s" % [game.number + 1, game.mode, game.shots.scene]
	if now != _was:
		_was = now
		if game.mode == "play":
			next = 0.0
			use_in = -1.0
			seen.clear()
		if game.number != _home:
			_home = game.number
			print("whole: house %d after %.0f s, %d nodes, %d MB on the card" % [_home + 1, (Time.get_ticks_msec() - _began) / 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
		if game.shots.scene in ["scream", "late", "caught", "morning", "end", "leave"]:
			print("whole:   ", now, "  tries %d hits %d hugs %d lost %d" % [game.tries, game.stats.hits, game.stats.hugs, game.stats.lost])
		if game.number + 1 > _last and game.mode == "play":
			print("whole: all the way through")
			get_tree().quit()
	if game.mode == "play":
		_think(minf(delta, 0.05))
	else:
		_rest -= delta
		if _rest <= 0.0 and game.hints.word != "":
			_rest = 1.5
			game.shots.pressed()
