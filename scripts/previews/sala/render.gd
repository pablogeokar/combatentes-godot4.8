extends SceneTree
func _initialize():
	DirAccess.make_dir_recursive_absolute("res://build/previews/sala")
	call_deferred("shoot")
func shoot():
	var preview = load("res://scenes/board/three_d/preview.tscn").instantiate()
	root.add_child(preview)
	var room = load("res://scenes/board/three_d/command_room.gd").new()
	preview.add_child(room)
	var camera = preview.get_node("Camera")
	for k in 4:
		camera.position = Vector3(-4,17,12).rotated(Vector3.UP,k*PI/2)
		camera.look_at(Vector3.ZERO)
		camera.size = 15.8
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/previews/sala/Sala%d.png" % k)
	quit()
