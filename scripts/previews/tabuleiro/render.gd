extends SceneTree
func _initialize():
	DirAccess.make_dir_recursive_absolute("res://build/previews/tabuleiro")
	call_deferred("shoot")
func shoot():
	var preview = load("res://scenes/board/three_d/preview.tscn").instantiate()
	root.add_child(preview)
	var camera = preview.get_node("Camera")
	camera.position = Vector3(0,16,11)
	camera.look_at(Vector3.ZERO)
	camera.size = 10.4
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/previews/tabuleiro/Godot.png")
	quit()
