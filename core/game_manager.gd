extends Node

signal changed
signal movement_started(from: Vector2i, to: Vector2i, swapping: bool)
signal duel_started(attacker: PieceData, defender: PieceData, result: Dictionary)

enum Phase { SETUP, PLAY, MOVING, DUEL, GAME_OVER }
const BLUE := PieceData.Team.BLUE
const RED := PieceData.Team.RED
const NONE := Vector2i(-1, -1)
var board := BoardLogic.new()
var ai := OpponentAI.new()
var phase := Phase.SETUP
var turn := BLUE
var selected := NONE
var winner := BoardLogic.ONGOING
var history: Array[String] = []
var pending := {}
var target := NONE
var ply := 0
var flag_captured := false

func reset() -> void:
	board = BoardLogic.new()
	ai.deploy(board)
	turn = BLUE
	phase = Phase.SETUP
	ply = 0
	flag_captured = false
	winner = BoardLogic.ONGOING
	history.clear()
	pending = {}
	shuffle_blue()

func shuffle_blue() -> void:
	if phase == Phase.SETUP:
		selected = NONE
		board.deploy(BLUE)
		changed.emit()

func start() -> void:
	if phase == Phase.SETUP and board.can_move(BLUE):
		selected = NONE
		phase = Phase.PLAY
		changed.emit()

func click(pos: Vector2i, right: bool) -> void:
	if turn != BLUE or phase not in [Phase.SETUP, Phase.PLAY]:
		return
	var piece: PieceData = board.grid.get(pos)
	if right:
		if piece and piece.team == RED:
			piece.suspicion = (piece.suspicion + 1) % PieceData.MARKS.size()
		else:
			selected = NONE
	elif piece and piece.team == BLUE:
		if phase == Phase.SETUP and selected != NONE and selected != pos:
			_begin_motion(selected, pos)
			return
		else:
			selected = NONE if selected == pos else pos
	elif phase == Phase.PLAY and pos in board.get_valid_moves(selected):
		request_move(selected, pos)
		return
	else:
		selected = NONE
	changed.emit()

func request_move(from: Vector2i, to: Vector2i) -> void:
	if phase != Phase.PLAY or to not in board.get_valid_moves(from) or board.grid[from].team != turn:
		return
	_begin_motion(from, to)

func _begin_motion(from: Vector2i, to: Vector2i) -> void:
	var swapping := phase == Phase.SETUP
	selected = from
	target = to
	phase = Phase.MOVING
	movement_started.emit(from, to, swapping)

func movement_finished() -> void:
	if phase != Phase.MOVING:
		return
	var from := selected
	var to := target
	if board.grid.has(to) and board.grid[to].team == turn:
		var other := board.grid[to]
		board.grid[to] = board.grid[from]
		board.grid[from] = other
		selected = NONE
		phase = Phase.SETUP
		changed.emit()
	elif board.grid.has(to):
		phase = Phase.DUEL
		pending = board.resolve_combat(board.grid[from], board.grid[to])
		duel_started.emit(board.grid[from], board.grid[to], pending)
	else:
		_commit({})

func duel_finished(result: Dictionary) -> void:
	if phase == Phase.DUEL and is_same(result, pending):
		_commit(result)

func square(pos: Vector2i) -> String:
	return "ABCDEFGHIJ"[pos.x] + str(pos.y + 1)

func _commit(result: Dictionary) -> void:
	var side := "Azul" if turn == BLUE else "Vermelho"
	var entry := "%s   %s → %s" % [side, square(selected), square(target)]
	if not result.is_empty():
		flag_captured = result.flag_captured
		var outcome := "Empate"
		if flag_captured:
			outcome = "Bandeira capturada"
		elif not result.tie:
			outcome = "Azul venceu" if result.winner.team == BLUE else "Vermelho venceu"
		entry += "   •   " + outcome
	history.push_front(entry)
	history.resize(mini(3, history.size()))
	ai.observe(board.grid[selected], board.grid.get(target), selected, result)
	board.apply_move(selected, target, result)
	pending = {}
	selected = NONE
	ply += 1
	winner = board.check_game_over()
	phase = Phase.PLAY if winner == BoardLogic.ONGOING else Phase.GAME_OVER
	if phase == Phase.PLAY:
		turn = RED if turn == BLUE else BLUE
	changed.emit()
	if phase == Phase.PLAY and turn == RED:
		_ai(board)

func _ai(match_board: BoardLogic) -> void:
	await get_tree().create_timer(0.65).timeout
	if match_board != board or turn != RED or phase != Phase.PLAY:
		return
	var move := ai.choose(board)
	if not move.is_empty():
		request_move(move[0], move[1])
