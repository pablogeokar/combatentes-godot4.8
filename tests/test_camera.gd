extends SceneTree

var failures := 0
var checks := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		printerr("FALHOU: ", message)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func send(event: InputEvent, point: Vector2) -> void:
	event.position = point
	root.push_input(event, true)

func run() -> void:
	root.size = Vector2i(1280, 800)
	var main := load("res://scenes/main.tscn").instantiate() as Control
	root.add_child(main)
	await process_frame
	var game := root.get_node("GameManager")
	var board := main.get_node("Board2D") as Control
	var rig = board.rig
	rig.settings_path = "user://test-camera-%s.cfg" % OS.get_process_id()
	rig.reset()
	var initial: Vector2 = rig.angles
	var start := board.get_global_rect().get_center()
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	send(mouse, start)
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	send(move, start + Vector2(208, 65))
	mouse.pressed = false
	send(mouse, start + Vector2(208, 65))
	check(rig.angles.x != initial.x and rig.angles.y != initial.y, "arrasto do mouse")
	var rotated: Vector2 = rig.angles
	var cell := Vector2i(5, 7)
	var point: Vector2 = board.get_global_transform() * board.cell_screen(cell)
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	send(touch, point)
	send(InputEventScreenDrag.new(), point + Vector2(-120, -60))
	touch.pressed = false
	send(touch, point + Vector2(-120, -60))
	check(rig.angles != rotated and game.selected == game.NONE, "arrasto por toque não seleciona")
	var config := ConfigFile.new()
	check(config.load(rig.settings_path) == OK and config.get_value("camera", "angles").is_equal_approx(rig.angles), "preferência salva")
	for yaw in [0, 45, 90, 135, 180, -135, -90, -45]:
		for pitch in [46, 82]:
			rig.angles = Vector2(yaw, pitch)
			rig.orbit(Vector2.ZERO)
			for x in 10:
				for y in 10:
					var square := Vector2i(x, y)
					var pixel: Vector2 = board.cell_screen(square)
					check(Rect2(Vector2.ZERO, board.size).has_point(pixel) and board.cell_at(pixel) == square, "projeção %s %s" % [rig.angles, square])
	var home: Transform3D = board.camera.transform
	game.click(cell, false)
	await create_timer(0.55).timeout
	check(rig.amount > 0.95 and board.camera.position.length() < home.origin.length(), "aproximação")
	check(not board.camera.basis.is_equal_approx(home.basis), "perspectiva")
	check(board.cell_screen(cell).distance_to(board.size / 2) < 65, "peça em foco")
	await create_timer(0.95).timeout
	check(board.camera.transform.is_equal_approx(home) and game.selected == cell, "volta ao ângulo manual")
	board.follow_moves = false
	game.click(cell, false)
	game.click(cell, false)
	await create_timer(0.15).timeout
	check(board.camera.transform.is_equal_approx(home), "modo fixo")
	rig.reset()
	check(rig.angles == initial, "restaurar ângulo inicial")
	DirAccess.remove_absolute(rig.settings_path)
	main.queue_free()
	await create_timer(0.25).timeout
	print(checks, " verificações de câmera, ", failures, " falhas")
	quit(1 if failures else 0)
