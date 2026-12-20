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
	var event := InputEventMouseButton.new()
	event.position = Vector2(83, 83) + Vector2(cell) * 70.4
	event.button_index = button
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func run() -> void:
	create_timer(10).timeout.connect(func() -> void: quit(2))
	rules()
	var main := load("res://scenes/main.tscn").instantiate() as Node
	root.add_child(main)
	await process_frame
	var game = root.get_node("GameManager")
	var b: BoardLogic = game.board
	var a := Vector2i(0, 6)
	var c := Vector2i(1, 6)
	var unit := b.grid[a]
	mouse(a)
	mouse(c)
	check(b.grid[c] == unit, "troca por clique")
	mouse(Vector2i.ZERO, MOUSE_BUTTON_RIGHT)
	check(b.grid[Vector2i.ZERO].suspicion == 1, "suspeita")
	b.grid.clear()
	b.grid[a] = PieceData.new(P.MINER)
	b.grid[Vector2i(9, 9)] = PieceData.new(P.FLAG)
	b.grid[Vector2i(0, 4)] = PieceData.new(P.FLAG, RED)
	b.grid[Vector2i(9, 0)] = PieceData.new(P.SPY, RED)
	game.start()
	mouse(a)
	mouse(Vector2i(0, 5))
	check(game.turn == RED, "turno da IA")
	await create_timer(0.9).timeout
	check(game.turn == BLUE and game.ply == 2, "resposta da IA")
	mouse(Vector2i(0, 5))
	mouse(Vector2i(0, 4))
	check(game.phase == game.Phase.DUEL and b.grid.size() == 4, "duelo pendente")
	mouse(Vector2i(9, 9))
	check(game.selected == Vector2i(0, 5), "bloqueio de entrada")
	await create_timer(2.4).timeout
	check(game.phase == game.Phase.GAME_OVER and game.winner == BLUE and b.grid.size() == 3, "captura")
	game.reset()
	check(game.phase == game.Phase.SETUP and game.board.grid.size() == 80, "reinício")
	print(checks, " verificações, ", failures, " falhas")
	quit(1 if failures else 0)
