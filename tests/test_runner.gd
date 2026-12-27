extends SceneTree

const P := PieceData.PieceType
const BLUE := PieceData.Team.BLUE
const RED := PieceData.Team.RED
var failures := 0
var checks := 0

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHOU: ", description)

func _initialize() -> void:
	run.call_deferred()

func rules() -> void:
	var b := BoardLogic.new()
	b.deploy(BLUE)
	b.deploy(RED)
	check(b.grid.size() == 80 and b.check_game_over() == -1, "formação")
	for team in [BLUE, RED]:
		var counts := PieceData.COUNTS.duplicate()
		for cell in b.grid:
			if b.grid[cell].team == team:
				counts[b.grid[cell].special_type] -= 1
				check(cell.y >= 6 if team == BLUE else cell.y <= 3, "zona")
		check(counts.count(0) == 13, "quantidades")
	b.grid.clear()
	var start := Vector2i(0, 4)
	var soldier := PieceData.new(P.SCOUT)
	b.grid[start] = soldier
	b.grid[Vector2i(0, 7)] = PieceData.new(P.FLAG)
	b.grid[Vector2i(0, 2)] = PieceData.new(P.BOMB, RED)
	var moves := b.get_valid_moves(start)
	check(moves.size() == 5 and Vector2i(0, 2) in moves and Vector2i(1, 4) in moves, "raio e obstáculos")
	b.scout_long_attack = false
	check(b.get_valid_moves(start).size() == 4, "ataque longo desativado")
	check(b.get_valid_moves(Vector2i(0, 2)).is_empty() and b.get_valid_moves(Vector2i(0, 7)).is_empty(), "imóveis")
	check(b.is_lake(Vector2i(7, 5)) and not b.is_lake(Vector2i(5, 5)), "lago direito")
	var spy := PieceData.new(P.SPY)
	var marshal := PieceData.new(P.MARSHAL, RED)
	var bomb := PieceData.new(P.BOMB, RED)
	var miner := PieceData.new(P.MINER)
	check(b.resolve_combat(spy, marshal).winner == spy, "emboscada")
	check(b.resolve_combat(marshal, spy).winner == marshal, "ataque inverso")
	check(b.resolve_combat(miner, bomb).bomb_disarmed, "desarme")
	check(b.resolve_combat(soldier, bomb).winner == bomb, "explosão")
	check(b.resolve_combat(soldier, PieceData.new(P.SCOUT, RED)).tie, "empate")
	check(b.check_game_over() == BLUE, "sem bandeira")
	b.grid[Vector2i(9, 0)] = PieceData.new(P.FLAG, RED)
	check(b.check_game_over() == BLUE, "sem movimento")
	b.grid.erase(start)
	check(b.check_game_over() == BoardLogic.DRAW, "bloqueio simultâneo")

func mouse(cell: Vector2i, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var board := root.get_node("Main/Board2D") as Control
	press_at(board.get_transform() * board.cell_screen(cell), button)

func press_at(point: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_node("Main").get_global_transform() * point
	event.button_index = button
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func strategy() -> void:
	var b := BoardLogic.new()
	var ai := OpponentAI.new()
	for level in OpponentAI.Level.values():
		ai.level = level
		b = BoardLogic.new()
		for i in 12:
			ai.deploy(b)
			var flag := Vector2i(-1, -1)
			for pos in b.grid:
				if b.grid[pos].special_type == P.FLAG:
					flag = pos
			check(flag.y == 0 and b.grid.size() == 40 and b.can_move(RED), "formação defensiva")
			var guarded := true
			for direction: Vector2i in OpponentAI.DIRECTIONS:
				var neighbor := flag + direction
				if b.is_in_bounds(neighbor):
					guarded = guarded and b.grid[neighbor].special_type == P.BOMB
			check(guarded, "barreira de bombas")
			check(b.grid[flag + 2 * Vector2i.DOWN].special_type == P.COLONEL, "guarda")
		for i in 9:
			var survivor := PieceData.new(P.CAPTAIN, BLUE, i)
			var scout := PieceData.new(P.SCOUT, RED)
			ai.observe(scout, survivor, Vector2i.ZERO, b.resolve_combat(scout, survivor))
		check(ai.known.size() == mini(9, OpponentAI.MEMORY_SIZE[level]), "limite de memória")
		ai.deploy(b)
		check(ai.known.is_empty() and ai.moved.is_empty(), "nova partida")
		b.grid.clear()
		b.grid[Vector2i.ZERO] = PieceData.new(P.FLAG, RED)
		b.grid[Vector2i(0, 2)] = PieceData.new(P.COLONEL, RED)
		b.grid[Vector2i(0, 1)] = PieceData.new(P.MINER)
		b.grid[Vector2i(9, 7)] = PieceData.new(P.GENERAL, RED)
		b.grid[Vector2i(9, 8)] = PieceData.new(P.SPY)
		check(ai.choose(b)[1] == Vector2i(0, 1), "intercepta invasor")
	b.grid.clear()
	var marshal := PieceData.new(P.MARSHAL)
	var red := PieceData.new(P.CAPTAIN, RED)
	ai.observe(marshal, red, Vector2i(4, 6), b.resolve_combat(marshal, red))
	ai.observe(marshal, null, Vector2i(4, 5), {})
	b.grid[Vector2i.ZERO] = PieceData.new(P.FLAG, RED)
	b.grid[Vector2i(4, 4)] = marshal
	b.grid[Vector2i(4, 3)] = PieceData.new(P.GENERAL, RED)
	b.grid[Vector2i(5, 4)] = PieceData.new(P.SPY, RED)
	check(ai.choose(b) == [Vector2i(5, 4), Vector2i(4, 4)], "espia o Marechal após movimento")
	var spy := b.grid[Vector2i(5, 4)]
	ai.observe(spy, marshal, Vector2i(5, 4), b.resolve_combat(spy, marshal))
	check(not ai.known.has(marshal), "esquece eliminados")
	seed(110)
	var move := ai.choose(b)
	b.grid[Vector2i(4, 4)] = PieceData.new(P.BOMB)
	seed(110)
	check(ai.choose(b) == move, "trocar patente oculta não altera decisão")
	var bomb := b.grid[Vector2i(4, 4)]
	ai.observe(red, bomb, Vector2i(4, 3), b.resolve_combat(red, bomb))
	b.grid[Vector2i(4, 3)] = PieceData.new(P.MINER, RED)
	check(ai.choose(b) == [Vector2i(4, 3), Vector2i(4, 4)], "desarma bomba memorizada")
	b.grid.clear()
	ai.known.clear()
	ai.recent.clear()
	b.grid[Vector2i(9, 0)] = PieceData.new(P.FLAG, RED)
	b.grid[Vector2i(2, 3)] = PieceData.new(P.MINER, RED)
	b.grid[Vector2i(2, 6)] = PieceData.new(P.FLAG)
	for step in 5:
		var route := ai.choose(b)
		check(route[1] in b.get_valid_moves(route[0]), "passo legal no desvio")
		var result := {}
		if b.grid.has(route[1]):
			result = b.resolve_combat(b.grid[route[0]], b.grid[route[1]])
		ai.observe(b.grid[route[0]], b.grid.get(route[1]), route[0], result)
		b.apply_move(route[0], route[1], result)
	check(b.grid[Vector2i(2, 6)].team == RED, "contorna lago em cinco passos")
	ai.recent.clear()
	b.grid.clear()
	b.grid[Vector2i(9, 0)] = PieceData.new(P.FLAG, RED)
	b.grid[Vector2i(4, 3)] = PieceData.new(P.CAPTAIN, RED)
	b.grid[Vector2i(4, 5)] = marshal
	ai.observe(marshal, red, Vector2i(4, 6), b.resolve_combat(marshal, red))
	check(ai.choose(b)[1] != Vector2i(4, 4), "evita contra-ataque conhecido")
	randomize()

func check_duel_layers(main: Node, game: Node) -> void:
	var board := main.get_node("Board2D") as Control
	var attacker: MeshInstance3D = board.views[game.selected]
	var overlay := main.get_node("DuelOverlay") as Control
	check(overlay.visible and overlay.is_greater_than(board) and attacker.get_viewport() == board.stage,
		"duelo acima da ficha atacante")

func concealment(main: Node, game: Node) -> void:
	game.shuffle_blue()
	var b: BoardLogic = game.board
	b.grid.clear()
	var red := PieceData.new(P.GENERAL, RED)
	var dest := Vector2i(4, 6)
	b.grid[dest] = PieceData.new(P.CAPTAIN)
	b.grid[Vector2i(4, 5)] = red
	b.grid[Vector2i(9, 9)] = PieceData.new(P.FLAG)
	b.grid[Vector2i(0, 0)] = PieceData.new(P.FLAG, RED)
	b.grid[Vector2i(1, 7)] = PieceData.new(P.SPY)
	var bell := main.get_node("TurnBell") as AudioStreamPlayer
	check(not bell.playing, "sem campainha durante o posicionamento")
	game.start()
	check(bell.playing and bell.bus == &"SFX", "campainha no primeiro turno contra a IA")
	bell.stop()
	game.turn = RED
	game.request_move(Vector2i(4, 5), dest)
	check(game.phase == game.Phase.MOVING, "aproximação vermelha")
	await game.duel_started
	check_duel_layers(main, game)
	await game.changed
	check(bell.playing, "campainha após o duelo da IA")
	check(game.turn == BLUE and b.grid[dest] == red, "sobrevivente vermelho")
	check("General" not in game.history[0], "diário sem patente")
	var board := main.get_node("Board2D")
	var survivor: MeshInstance3D = board.views[dest]
	check(survivor.mesh == board.models.model(PieceData.new(P.FLAG, RED)), "sentinela oculta depois do duelo")
	mouse(dest, MOUSE_BUTTON_RIGHT)
	check(red.suspicion == 1, "pode marcar sobrevivente")
	game.reset()

func check_board_projection(board: Control) -> void:
	# Use a reproducible angle without changing the player’s saved view.
	board.rig.angles = board.rig.DEFAULT
	board.rig.orbit(Vector2.ZERO)
	var stage: SubViewport = board.get_node("Map/Stage")
	var camera := stage.get_camera_3d()
	check(camera.projection == Camera3D.PROJECTION_PERSPECTIVE and camera.rotation_degrees.x >= -82.01, "câmera inclinada")
	var unique := {}
	for kind in range(1, 13):
		var mesh: ArrayMesh = board.models.model(PieceData.new(kind, BLUE))
		unique[mesh] = true
		var bounds := mesh.get_aabb()
		var footprint := Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)
		check(absf(bounds.position.y) < 0.002 and Rect2(-0.5, -0.5, 1, 1).encloses(footprint), "encaixe da peça %d" % kind)
		check(mesh == board.models.model(PieceData.new(kind, BLUE)), "malha compartilhada %d" % kind)
		check(mesh.get_surface_count() == 1 and mesh.get_aabb().size.y > 0.6, "miniatura %d" % kind)
		check(board.models.model(PieceData.new(kind, RED)) == board.models.model(PieceData.new(P.SPY, RED)), "patente adversária oculta")
	check(unique.size() == 12, "doze modelos distintos")
	var model := stage.get_node("Scene/Board")
	var rules := BoardLogic.new()
	for x in 10:
		for z in 10:
			var cell := Vector2i(x, z)
			var center: Vector3 = model.cell_center(cell)
			var screen := camera.unproject_position(center) * board.size / Vector2(stage.size)
			check(board.cell_at(screen) == cell and Rect2(Vector2.ZERO, board.size).has_point(screen), "projeção 3D %s" % cell)
			if board.views.has(cell):
				var top := camera.unproject_position(center + Vector3.UP * 0.72) * board.size / Vector2(stage.size)
				check(board.cell_at(top) == cell, "seleção acima da base %s" % cell)
			var flooded := false
			for lake in [model.get_node("LeftLake"), model.get_node("RightLake")]:
				var bounds: AABB = lake.get_aabb()
				flooded = flooded or bounds.grow(0.1).has_point(center - lake.position)
			check(flooded == rules.is_lake(cell), "água 3D %s" % cell)

func run() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1280, 800)
	create_timer(21).timeout.connect(func() -> void: quit(2))
	rules()
	strategy()
	var main := load("res://scenes/main.tscn").instantiate() as Node
	root.add_child(main)
	var manager := root.get_node("GameManager")
	check(manager.board.grid.size() == 40 and main.action.disabled, "começa sem peças azuis")
	manager.shuffle_blue()
	check_board_projection(main.get_node("Board2D"))
	await process_frame
	var game = root.get_node("GameManager")
	press_at(Vector2(1180, 465))
	check(game.ai.level == OpponentAI.Level.HARD, "seletor difícil")
	await concealment(main, game)
	check(game.ai.level == OpponentAI.Level.HARD, "mantém dificuldade")
	press_at(Vector2(870, 465))
	check(game.ai.level == OpponentAI.Level.EASY, "seletor fácil")
	var b: BoardLogic = game.board
	game.shuffle_blue()
	var a := Vector2i(0, 6)
	var c := Vector2i(1, 6)
	var unit := b.grid[a]
	mouse(a)
	mouse(c)
	await game.changed
	check(b.grid[c] == unit, "troca por clique")
	mouse(Vector2i.ZERO, MOUSE_BUTTON_RIGHT)
	check(b.grid[Vector2i.ZERO].suspicion == 1, "suspeita")
	b.grid.clear()
	b.grid[a] = PieceData.new(P.MINER)
	b.grid[Vector2i(9, 9)] = PieceData.new(P.FLAG)
	b.grid[Vector2i(0, 4)] = PieceData.new(P.FLAG, RED)
	b.grid[Vector2i(9, 0)] = PieceData.new(P.SPY, RED)
	game.start()
	var board_view := main.get_node("Board2D")
	board_view.rig.orbit(Vector2(55, 24))
	var overview: Transform3D = board_view.camera.transform
	mouse(a)
	mouse(Vector2i(0, 5))
	check(game.phase == game.Phase.MOVING and b.grid.has(a), "aguarda deslocamento")
	var moving: MeshInstance3D = main.get_node("Board2D").views[a]
	var initial := moving.position
	mouse(Vector2i(9, 9))
	await create_timer(0.4).timeout
	var map := main.get_node("Board2D/Map") as TextureRect
	var rig = main.get_node("Board2D").rig
	check(rig.amount > 0.95 and rig.focus.is_equal_approx(moving.position), "foco durante deslocamento")
	check(map.get_rect().position.x <= 0 and map.position.x + map.size.x * map.scale.x >= 760, "sem margem vazia")
	check(not main.get_node("HUD").visible and main.match_bar.visible, "barra de partida sem painel lateral")
	check(main.match_bar.get_global_rect().end.y <= main.get_node("Board2D").get_global_rect().position.y + 1, "barra acima do tabuleiro")
	check(moving.position.z < initial.z and moving.position.z > initial.z - 1 and is_zero_approx(moving.position.y), "posição intermediária rente ao chão")
	var trail = main.get_node("Board2D").trail
	check(trail.mark != null and trail.mark.visible and trail.dust.emitting, "poeira e marca durante o arrasto")
	check(game.selected == a and game.ply == 0, "bloqueio em movimento")
	await game.changed
	check(game.turn == RED, "turno da IA")
	check(rig.amount > 0.95 and map.scale == Vector2.ONE, "movimento sem batalha mantém foco")
	await game.movement_started
	check(game.phase == game.Phase.MOVING and game.turn == RED, "animação da IA")
	await create_timer(0.4).timeout
	check(rig.amount > 0.95 and rig.focus.z < 0, "acompanhamento da IA")
	await game.changed
	check(game.turn == BLUE and game.ply == 2, "resposta da IA")
	check(is_zero_approx(rig.amount) and board_view.camera.transform.is_equal_approx(overview), "visão geral no início do próximo turno")
	press_at(main.match_bar.follow.get_global_rect().get_center() - main.global_position)
	check(not main.get_node("Board2D").follow_moves, "controle de câmera")
	mouse(Vector2i(0, 5))
	mouse(Vector2i(0, 4))
	await create_timer(0.15).timeout
	check(map.scale == Vector2.ONE, "câmera fixa opcional")
	await game.duel_started
	check_duel_layers(main, game)
	check(game.phase == game.Phase.DUEL and b.grid.size() == 4, "duelo pendente")
	mouse(Vector2i(9, 9))
	check(game.selected == Vector2i(0, 5), "bloqueio de entrada")
	await game.changed
	check(game.phase == game.Phase.GAME_OVER and game.winner == BLUE and b.grid.size() == 3, "captura")
	var ending := main.get_node("EndScreen") as Control
	var music := main.get_node("Music") as AudioStreamPlayer
	check(ending.visible and ending.get_node("Art").texture == preload("res://assets/tela_vitoria.jpeg"), "arte de vitória")
	check(music.playing and music.stream == preload("res://assets/sounds/comemoracao.mp3"), "música de vitória")
	press_at(Vector2(1110, 760))
	check(game.phase == game.Phase.SETUP and game.board.grid.size() == 40 and game.reserve.size() == 40, "reserva após vitória")
	check(main.get_node("HUD").visible and not main.match_bar.visible, "painel restaurado")
	check(not ending.visible and music.playing and music.stream == main.board_music, "música do tabuleiro")
	game.shuffle_blue()
	game.start()
	game.board.grid.clear()
	game.board.grid[Vector2i.ZERO] = PieceData.new(P.FLAG, RED)
	game.board.grid[Vector2i(0, 1)] = PieceData.new(P.SCOUT, RED)
	game.board.grid[Vector2i(0, 2)] = PieceData.new(P.FLAG, BLUE)
	game.board.grid[Vector2i(1, 2)] = PieceData.new(P.MAJOR, BLUE)
	game.turn = RED
	game.changed.emit()
	game.request_move(Vector2i(0, 1), Vector2i(0, 2))
	await game.changed
	await create_timer(0.45).timeout
	check(ending.visible and ending.get_node("Art").texture == preload("res://assets/tela_derrota.jpeg"), "arte de derrota")
	check(music.playing and music.stream == preload("res://assets/sounds/derrota_fim.wav"), "música de derrota")
	check(not ending.get_node("Blocked").visible, "derrota por captura")
	press_at(Vector2(490, 630))
	check(game.phase == game.Phase.SETUP and game.reserve.size() == 40 and game.ply == 0 and game.ai.level == OpponentAI.Level.EASY, "revanche na mesma dificuldade")
	check(music.playing and music.stream == main.board_music, "trilha ao rejogar")
	game.phase = game.Phase.GAME_OVER
	game.winner = RED
	game.changed.emit()
	await process_frame
	check(ending.get_node("Blocked").is_visible_in_tree(), "derrota por bloqueio")
	press_at(Vector2(780, 630))
	check(game.phase == game.Phase.SETUP and not ending.visible, "menu após derrota")
	print(checks, " verificações, ", failures, " falhas")
	main.queue_free()
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
