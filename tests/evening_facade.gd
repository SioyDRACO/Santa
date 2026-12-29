extends "res://tests/evening_room.gd"
## The closed house from the street.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().positional_shadow_atlas_size = 4096
	preload("res://tests/evening_look.gd").world(self, 1.0)
	outside()
	for id: String in ["front", "roof"]:
		var n := put(id, 0, 0)
		for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			q.layers = 2
	for q: Array in [["sign", 6, 5.9, 0, 3.3], ["snowman", 1.6, 8.2, 20, -0.1], ["sled", 9.8, 8.6, -60, -0.1], ["deer", 11.4, 9.0, -60, -0.1], ["santa", 7.4, 8.2, 10, -0.1]]:
		var n := put(q[0], q[1], q[2], q[3], q[4])
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.layers = 2
	for q: Vector3 in [Vector3(4.6, 1.7, 6.0), Vector3(7.4, 1.7, 6.0)]:
		lamp(q, "ffb45c", 1.6, 5.0, false).light_cull_mask = 2
	cam = Camera3D.new()
	add_child(cam)
	cam.make_current()
	cam.fov = 32
	cam.position = Vector3(6.0, 3.4, 23.5)
	cam.look_at(Vector3(6.0, 3.0, 5))
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % a[0])
	get_tree().quit()
