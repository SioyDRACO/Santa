extends Node
## Pictures of the fireside menu. Args: hover=1 options tag=x size=1920x1080
func _ready() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if o.has("size"):
		var q: PackedStringArray = o.size.split("x")
		get_window().size = Vector2i(int(q[0]), int(q[1]))
	var f := Fireside.new()
	add_child(f)
	f.at = int(o.get("hover", "0"))
	await get_tree().create_timer(2.6).timeout
	if o.has("options"):
		f._choose(1)
		await get_tree().create_timer(0.9).timeout
	if o.has("leave"):
		f.busy = true
		await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/menu%s.png" % o.get("tag", ""))
	get_tree().quit()
