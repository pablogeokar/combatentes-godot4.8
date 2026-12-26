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
	game.shuffle_blue()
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
	var before_zoom: Transform3D = board.camera.transform
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	point = board.get_global_transform() * board.cell_screen(cell)
	send(wheel, point)
	check(rig.zoom > 1 and board.camera.position.length() < before_zoom.origin.length(), "zoom pela roda")
	check(board.cell_at(board.get_global_transform().affine_inverse() * point) == cell, "seleção com zoom")
	wheel.factor = 40
	send(wheel, point)
	check(rig.zoom == 3, "limite de aproximação")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	send(wheel, start)
	check(board.camera.transform.is_equal_approx(before_zoom), "afastar restaura visão geral")
	var second := InputEventScreenTouch.new()
	second.index = 1
	touch.pressed = true
	second.pressed = true
	send(touch, point)
	send(second, point + Vector2(50, 0))
	var pinch := InputEventScreenDrag.new()
	pinch.index = 1
	send(pinch, point + Vector2(100, 0))
	check(is_equal_approx(rig.zoom, 2.0), "zoom por pinça")
	# Arrastar os dois dedos juntos move a visão: o chão sob o meio dos dedos acompanha.
	var middle := board.get_global_transform().affine_inverse() * (point + Vector2(50, 0))
	var pinch_anchor: Vector3 = rig.ground_at(middle)
	var center_before: Vector3 = rig.zoom_center
	var first := InputEventScreenDrag.new()
	first.index = 0
	for step in range(1, 11):
		var offset := Vector2(-40, -60) * step / 10.0
		send(first, point + offset)
		send(pinch, point + Vector2(100, 0) + offset)
	check(absf(rig.zoom - 2.0) < 0.05, "arrasto com dois dedos mantém o zoom")
	check(rig.zoom_center != center_before, "arrasto com dois dedos move a visão")
	var moved_middle := board.get_global_transform().affine_inverse() * (point + Vector2(10, -60))
	check(rig.ground_at(moved_middle).distance_to(pinch_anchor) < 0.35, "chão acompanha os dedos")
	send(first, point)
	send(pinch, point + Vector2(100, 0))
	send(pinch, point + Vector2(50, 0))
	second.pressed = false
	touch.pressed = false
	send(second, point + Vector2(50, 0))
	send(touch, point)
	check(game.selected == game.NONE and board.camera.transform.is_equal_approx(before_zoom), "pinça não gira nem seleciona")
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
	game.start()
	var home: Transform3D = board.camera.transform
	game.click(cell, false)
	await create_timer(0.55).timeout
	check(rig.amount > 0.95 and board.camera.position.length() < home.origin.length(), "aproximação")
	check(not board.camera.basis.is_equal_approx(home.basis), "perspectiva")
	check(board.cell_screen(cell).distance_to(board.size / 2) < 65, "peça em foco")
	await create_timer(0.95).timeout
	check(is_equal_approx(rig.amount, 1.0) and game.selected == cell, "mantém foco sem temporizador")
	var focused: Vector3 = board.camera.position
	var gesture := InputEventMagnifyGesture.new()
	gesture.factor = 1.25
	send(gesture, start)
	check(board.camera.position.distance_to(rig.focus) < focused.distance_to(rig.focus), "zoom no foco pelo trackpad")
	gesture.factor = 0.8
	send(gesture, start)
	check(board.camera.position.is_equal_approx(focused), "afastar no foco")
	var other := Vector2i(4, 7)
	game.click(other, false)
	await create_timer(0.24).timeout
	check(rig.amount < 0.08, "visão geral ao trocar de peça")
	await create_timer(0.5).timeout
	check(rig.amount > 0.99 and board.cell_screen(other).distance_to(board.size / 2) < 65, "foco na nova peça")
	game.click(other, false)
	await create_timer(0.32).timeout
	check(board.camera.transform.is_equal_approx(home), "volta ao ângulo manual ao desmarcar")
	board.follow_moves = false
	game.click(cell, false)
	await create_timer(0.15).timeout
	check(board.camera.transform.is_equal_approx(home), "modo fixo")
	wheel.factor = 1.0
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	send(wheel, start)
	rig.reset()
	check(rig.zoom == 1 and rig.zoom_center == Vector3.ZERO, "restaurar zoom")
	check(rig.angles == initial, "restaurar ângulo inicial")
	board.follow_moves = true
	game.board.grid.clear()
	var scout := Vector2i(0, 9)
	var rival := Vector2i(0, 0)
	game.board.grid[scout] = PieceData.new(PieceData.PieceType.SCOUT)
	game.board.grid[rival] = PieceData.new(PieceData.PieceType.FLAG, PieceData.Team.RED)
	game.click(scout, false)
	await create_timer(0.55).timeout
	for delta in [Vector2.ZERO, Vector2(280, 50), Vector2(-470, -100)]:
		rig.orbit(delta)
		check(rig.amount > 0.99, "rotação mantém o foco")
		for target in board.moves:
			var pixel: Vector2 = board.cell_screen(target)
			check(Rect2(Vector2.ZERO, board.size).has_point(pixel) and board.cell_at(pixel) == target, "destino do soldado %s" % target)
	var current: Vector2 = rig.angles
	game.click(rival, false)
	await create_timer(0.5).timeout
	check(rig.amount > 0.99 and game.phase == game.Phase.MOVING, "aproximação até a batalha")
	await game.duel_started
	check(is_zero_approx(rig.amount) and rig.angles == current, "duelo preserva o ângulo escolhido")
	await create_timer(0.65).timeout
	var camera: Camera3D = board.camera
	for duelist in [game.selected, game.target]:
		var anchor: Vector3 = board.views[duelist].position + Vector3.UP * 0.5
		check(camera.is_position_in_frustum(anchor) and camera.position.distance_to(anchor) < 7, "close do duelo")
	await game.changed
	check(rig.angles == current and camera.position.is_equal_approx(camera.basis * rig.overview), "restaura a visão após o combate")
	DirAccess.remove_absolute(rig.settings_path)
	main.queue_free()
	await create_timer(0.25).timeout
	print(checks, " verificações de câmera, ", failures, " falhas")
	quit(1 if failures else 0)
