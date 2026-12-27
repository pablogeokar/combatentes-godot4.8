extends SceneTree
# Teste de ponta a ponta contra o servidor real. Rode com tests/run_online.sh,
# que sobe o servidor (porta 3100) e um bot que entra primeiro na fila.
var failures := 0
var checks := 0
func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHOU: ", description)
func until(condition: Callable, seconds := 8.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return false
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var net := root.get_node("Network")
	var game := root.get_node("GameManager")
	game.formation.path = "user://online-formation-%s.json" % OS.get_process_id()
	game.reset()
	game.choose(PieceData.PieceType.FLAG)
	game.click(Vector2i(9, 9), false)
	game.shuffle_blue()
	check(game.save_formation(), "salva contra a IA")
	net.server_url = "http://127.0.0.1:3100"
	var name := "godot_" + str(randi() % 1000000)
	var auth: Dictionary = await net.authenticate("/auth/register", name, "senha-segura-1")
	check(auth.ok, "registro")
	var bad: Dictionary = await net.authenticate("/auth/login", name, "senha-errada-1")
	check(not bad.ok and bad.message != "", "login inválido")
	auth = await net.authenticate("/auth/login", name, "senha-segura-1")
	check(auth.ok and net.token != "", "login")
	net.open_socket()
	check(await until(func() -> bool: return net.connected), "conexão websocket")
	net.send({"type": "queue_join"})
	check(await until(func() -> bool: return game.online), "pareamento")
	check(game.my_team == "red", "bot entrou primeiro e é azul no servidor")
	check(game.phase == game.Phase.SETUP and game.board.grid.is_empty(), "tabuleiro vazio dos dois lados")
	check(game.reserve.size() == 40, "40 fichas na reserva")
	var main := load("res://scenes/main.tscn").instantiate() as Node
	root.add_child(main)
	await process_frame
	game.choose(PieceData.PieceType.FLAG)
	game.click(Vector2i(9, 9), false)
	game.choose(PieceData.PieceType.SCOUT)
	var board := main.get_node("Board2D")
	check(await until(func() -> bool: return board.views.has(Vector2i.ZERO)), "primeira sentinela na casa girada")
	check(board.views.get(Vector2i.ZERO) != null and board.views[Vector2i.ZERO].mesh == board.models.hidden, "miniatura oculta")
	check(game.placing == PieceData.PieceType.SCOUT and game.reserve.size() == 39, "mantém seleção e reserva")
	var flag_view: MeshInstance3D = board.views[Vector2i(9, 9)]
	var hidden_view: MeshInstance3D = board.views[Vector2i.ZERO]
	game.click(Vector2i(9, 9), false)
	game.click(Vector2i(4, 9), false)
	check(board.views.get(Vector2i(4, 9)) == flag_view and board.placements.has(Vector2i(4, 9)), "transporte local sem recriar a peça")
	check(await until(func() -> bool: return board.views.get(Vector2i(5, 0)) == hidden_view), "sentinela acompanha mudança de casa")
	check(hidden_view.mesh == board.models.hidden and game.reserve.size() == 39, "sem revelar a peça nem alterar a reserva")
	game.choose(PieceData.PieceType.SCOUT)
	game.click(Vector2i(8, 9), false)
	check(await until(func() -> bool: return board.views.has(Vector2i(9, 3)) and board.views.has(Vector2i(8, 3)) and not board.views.has(Vector2i.ZERO)), "movimentação de sentinelas")
	var first: MeshInstance3D = board.views[Vector2i(9, 3)]
	game.click(Vector2i(4, 9), false)
	game.click(Vector2i(8, 9), false)
	check(await until(func() -> bool: return board.views.get(Vector2i(8, 3)) == first), "troca de duas sentinelas sincronizada")
	check(first.mesh == board.models.hidden, "troca mantém patentes ocultas")
	check(await until(func() -> bool: return game.can_edit()), "fim da troca local")
	game.clear_setup()
	check(await until(func() -> bool: return game.board.grid.is_empty()), "limpeza sincronizada")
	game.shuffle_blue()
	check(await until(func() -> bool: return game.ready_opponent and game.board.grid.size() == 80), "preenchimento e confirmação do rival")
	check(game.phase == game.Phase.SETUP and not game.ready_self, "sorteio de novo")
	check(game.load_formation(), "carrega formação local como vermelho")
	DirAccess.remove_absolute(game.formation.path)
	var layout: Dictionary = game.board.grid.duplicate()
	game.start()
	check(game.ready_self, "confirmou")
	check(await until(func() -> bool: return game.phase == game.Phase.PLAY), "partida começou")
	check(game.board.grid[Vector2i(9, 9)].special_type == PieceData.PieceType.FLAG, "servidor aceitou a formação")
	for cell in layout:
		if layout[cell].team == game.BLUE:
			check(game.board.grid[cell].id == layout[cell].id, "confirmação online %s" % cell)
	# O bot (azul no servidor) joga primeiro; a animação adversária termina em ply 1.
	check(await until(func() -> bool: return game.ply == 1 and game.phase == game.Phase.PLAY and game.turn == game.BLUE, 10.0), "lance do adversário aplicado")
	# Meu lance: primeira ficha minha com jogada.
	var from := Vector2i(-1, -1)
	var to := Vector2i(-1, -1)
	for cell in game.board.grid:
		var piece: PieceData = game.board.grid[cell]
		if piece.team == PieceData.Team.BLUE and not game.board.get_valid_moves(cell).is_empty():
			from = cell
			to = game.board.get_valid_moves(cell)[0]
			break
	game.request_move(from, to)
	check(game.phase == game.Phase.MOVING, "meu lance anima")
	check(await until(func() -> bool: return game.ply >= 3 and game.phase == game.Phase.PLAY and game.turn == game.BLUE, 15.0), "meu lance e resposta do bot")
	check(game.board.grid.size() <= 80, "tabuleiro consistente")
	game.resign()
	check(await until(func() -> bool: return game.phase == game.Phase.GAME_OVER), "fim por desistência")
	check(game.winner == game.RED and game.end_reason == "resign", "bot venceu")
	await process_frame
	check(main.get_node("EndScreen").visible, "tela de derrota online")
	main.queue_free()
	await create_timer(0.25).timeout
	print(checks, " verificações online, ", failures, " falhas")
	quit(1 if failures else 0)
