extends SceneTree

var failures := 0
var checks := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHOU: ", message)

func _initialize() -> void:
	run.call_deferred()

func touch(point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)

func tap(point: Vector2) -> void:
	touch(point, true)
	touch(point, false)

func tap_button(button: Button) -> void:
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = root.get_screen_transform() * button.get_global_rect().get_center()
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func run() -> void:
	create_timer(12).timeout.connect(func() -> void: quit(2))
	var main := load("res://scenes/main.tscn").instantiate() as Control
	root.size = Vector2i(390, 844)
	root.add_child(main)
	var board := main.get_node("Board2D") as Control
	var hud: Control = main.mobile_hud
	var game := root.get_node("GameManager")
	var ending := main.get_node("EndScreen") as Control
	await process_frame
	await tap_button(hud.levels[2])
	check(game.ai.level == OpponentAI.Level.HARD, "dificuldade por toque")
	await tap_button(hud.camera)
	check(not board.follow_moves, "câmera por toque")
	await tap_button(hud.camera)
	await tap_button(hud.reserve.choices[PieceData.PieceType.FLAG])
	tap(board.get_global_transform() * board.cell_screen(Vector2i(9, 9)))
	check(game.board.grid.has(Vector2i(9, 9)) and hud.action.disabled, "posicionamento por toque")
	await tap_button(hud.shuffle)
	check(game.board.grid[Vector2i(9, 9)].special_type == PieceData.PieceType.FLAG, "completar preserva bandeira")
	game.formation.path = "user://mobile-formation-%s.json" % OS.get_process_id()
	var dialog = main.formations
	await tap_button(hud.reserve.save_button)
	check(dialog.visible, "janela de formações")
	dialog.title.text = "Defesa"
	dialog.title.text_changed.emit("Defesa")
	await tap_button(dialog.confirm)
	await tap_button(hud.reserve.edit)
	check(game.reserve.size() == 40 and not hud.reserve.load_button.disabled, "salvar e limpar por toque")
	await tap_button(hud.reserve.load_button)
	await tap_button(dialog.rows.get_child(0))
	await tap_button(dialog.confirm)
	check(game.reserve.is_empty() and game.board.grid[Vector2i(9, 9)].special_type == PieceData.PieceType.FLAG, "carregar por toque")
	await tap_button(hud.reserve.save_button)
	await tap_button(dialog.rows.get_child(0))
	await tap_button(dialog.confirm)
	check(dialog.confirm.text == "Substituir", "pede confirmação para substituir")
	await tap_button(dialog.cancel)
	check(not dialog.visible, "cancelar substituição")
	await tap_button(hud.reserve.load_button)
	await tap_button(dialog.rows.get_child(0))
	await tap_button(dialog.rename_button)
	dialog.new_name.text = "Leste"
	dialog.new_name.text_changed.emit("Leste")
	await tap_button(dialog.confirm)
	check(dialog.entries.has("Leste") and not dialog.entries.has("Defesa"), "renomeia por toque")
	await tap_button(dialog.rows.get_child(0))
	await tap_button(dialog.delete_button)
	check(dialog.confirm.text == "Confirmar exclusão" and dialog.entries.has("Leste"), "exige confirmação")
	await tap_button(dialog.confirm)
	check(dialog.entries.is_empty() and game.board.grid.size() == 80, "exclui por toque sem limpar tabuleiro")
	await tap_button(dialog.cancel)
	DirAccess.remove_absolute(game.formation.path)
	DirAccess.remove_absolute(game.formation.path + ".bak")
	var token: PieceData = game.board.grid[Vector2i(9, 9)]
	tap(board.get_global_transform() * board.cell_screen(Vector2i(9, 9)))
	check(game.selected == Vector2i(9, 9), "seleção por toque")
	for dims: Vector2i in [Vector2i(320, 568), Vector2i(568, 320), Vector2i(390, 844), Vector2i(844, 390), Vector2i(768, 1024), Vector2i(1024, 768)]:
		root.size = dims
		await process_frame
		await process_frame
		var screen := root.get_visible_rect().grow(1)
		check(game.selected == Vector2i(9, 9) and game.board.grid[game.selected] == token, "rotação mantém seleção")
		check(screen.encloses(board.get_global_rect()), "tabuleiro visível %s" % dims)
		if hud.visible:
			for button: Button in [hud.levels[0], hud.levels[2], hud.action, hud.shuffle, hud.camera, hud.reserve.edit, hud.reserve.save_button, hud.reserve.load_button, hud.reserve.choices[1], hud.reserve.choices[12]]:
				check(screen.encloses(button.get_global_rect()), "botão visível %s" % dims)
				check(not board.get_global_rect().intersects(button.get_global_rect()), "botão fora da grade")
		for win in [true, false]:
			ending.present(win, false, 25, "Difícil")
			for child in ["Art", "Menu", "Replay", "Summary"]:
				check(screen.encloses(ending.get_node(child).get_global_rect()), "resultado %s %s" % [child, dims])
			ending.hide()
	root.size = Vector2i(390, 844)
	await process_frame
	var target: Vector2 = board.get_global_transform() * board.cell_screen(Vector2i.ZERO)
	touch(target, true)
	await create_timer(0.52).timeout
	touch(target, false)
	check(game.board.grid[Vector2i.ZERO].suspicion == 1, "toque longo")
	check(game.selected == Vector2i(9, 9), "marcar não ataca")
	await tap_button(hud.action)
	check(game.phase == game.Phase.PLAY, "início por toque")
	var bar = main.match_bar
	check(bar.visible and not hud.visible and not main.get_node("HUD").visible, "só a barra superior durante a partida")
	await tap_button(bar.journal)
	check(bar.drawer.visible, "diário abre por toque")
	for dims in [Vector2i(844, 390), Vector2i(320, 568), Vector2i(390, 844)]:
		root.size = dims
		await process_frame
		await process_frame
		var screen := root.get_visible_rect().grow(1)
		check(screen.encloses(bar.drawer.get_global_rect()), "diário visível %s" % dims)
		check(bar.get_global_rect().end.y <= board.get_global_rect().position.y + 1, "barra fora do tabuleiro")
		for item in [bar.follow, bar.journal, bar.fullscreen, bar.exit]:
			check(screen.encloses(item.get_global_rect()), "controle de partida visível")
		for square in [Vector2i.ZERO, Vector2i(9, 0), Vector2i(0, 9), Vector2i(9, 9)]:
			var pixel: Vector2 = board.cell_screen(square)
			check(board.cell_at(pixel) == square and Rect2(Vector2.ZERO, board.size).has_point(pixel), "grade na partida %s" % dims)
	await tap_button(bar.journal)
	check(not bar.drawer.visible, "fechar diário")
	var origin := Vector2i.ZERO
	var dest := Vector2i.ZERO
	for cell in game.board.grid:
		if cell.y == 6 and not game.board.get_valid_moves(cell).is_empty():
			origin = cell
			dest = game.board.get_valid_moves(cell)[0]
			break
	tap(board.get_global_transform() * board.cell_screen(origin))
	tap(board.get_global_transform() * board.cell_screen(dest))
	check(game.phase == game.Phase.MOVING, "jogada por toque")
	root.size = Vector2i(844, 390)
	await create_timer(1.05).timeout
	check(game.ply == 1 and game.board.grid.has(dest), "rotação durante animação")
	main.queue_free()
	await create_timer(0.25).timeout
	print(checks, " verificações mobile, ", failures, " falhas")
	quit(1 if failures else 0)
