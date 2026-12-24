class_name Settings
extends RefCounted
## What the player has chosen, kept between sessions.

static var path := "user://settings.cfg"  # tests keep theirs somewhere else
static var fullscreen := false
static var shake := true

static func load_all() -> void:
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return
	Sfx.music_volume = c.get_value("sound", "music", Sfx.music_volume)
	Sfx.effects_volume = c.get_value("sound", "effects", Sfx.effects_volume)
	Sfx.apply_volumes()
	shake = c.get_value("screen", "shake", true)
	if c.get_value("screen", "full", false):
		set_fullscreen(true)

static func save() -> void:
	var c := ConfigFile.new()
	c.set_value("sound", "music", Sfx.music_volume)
	c.set_value("sound", "effects", Sfx.effects_volume)
	c.set_value("screen", "full", fullscreen)
	c.set_value("screen", "shake", shake)
	c.save(path)

static func set_fullscreen(on: bool) -> void:
	fullscreen = on
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)

static func set_sound(music: float, effects: float) -> void:
	Sfx.music_volume = music
	Sfx.effects_volume = effects
	Sfx.apply_volumes()
