extends Node

signal changed
signal movement_started(from: Vector2i, to: Vector2i, swapping: bool)
signal duel_started(attacker: PieceData, defender: PieceData, result: Dictionary)
signal online_match_found
signal notice(text: String)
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
# --- Modo online ---
# O servidor é a fonte da verdade. Aqui o jogador local é sempre AZUL e fica embaixo:
# quando o servidor o designa vermelho, as coordenadas giram 180° e os times se invertem.
var online := false
var my_team := "blue"
var opponent_name := ""
var end_reason := ""
var ready_self := false
var ready_opponent := false
var scout_long_attack := true
var _pieces: Dictionary = {}
var _last_state := {}
var _queued_state := {}
var _queue: Array[Dictionary] = []
var _active := {}
var _motion_done := false
func _ready() -> void:
	Network.message_received.connect(_on_message)
func reset() -> void:
	online = false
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
	if online:
		if phase == Phase.SETUP and not ready_self:
			Network.send({"type": "setup_shuffle"})
		return
	if phase == Phase.SETUP:
		selected = NONE
		board.deploy(BLUE)
		changed.emit()

func start() -> void:
	if online:
		if phase == Phase.SETUP and not ready_self and board.can_move(BLUE):
			ready_self = true
			selected = NONE
			Network.send({"type": "setup_ready"})
			changed.emit()
		return
	if phase == Phase.SETUP and board.can_move(BLUE):
		selected = NONE
		phase = Phase.PLAY
		changed.emit()

func is_local_turn_ready() -> bool:
	if phase != Phase.PLAY or turn != BLUE:
		return false
	# Online moves are animated before the server confirms play or game over.
	return not online or (Network.connected and ply == int(_last_state.view.ply))

func click(pos: Vector2i, right: bool) -> void:
	if turn != BLUE or phase not in [Phase.SETUP, Phase.PLAY]:
		return
	if online and phase == Phase.SETUP and ready_self and not right:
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
	if online and not Network.connected:
		notice.emit("Sem conexão com o servidor.")
		return
	_begin_motion(from, to)

func _begin_motion(from: Vector2i, to: Vector2i) -> void:
	var swapping := phase == Phase.SETUP
	selected = from
	target = to
	phase = Phase.MOVING
	if online and not swapping:
		_motion_done = false
		Network.send({"type": "move", "from": _wire(from), "to": _wire(to)})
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
		if online:
			Network.send({"type": "setup_swap", "a": _wire(from), "b": _wire(to)})
		changed.emit()
		_flush_state()
	elif online:
		_motion_done = true
		_pump()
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
	var mover := turn
	if online and not _active.is_empty():
		mover = _active.team
	var side := "Azul" if mover == BLUE else "Vermelho"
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
	if online:
		board.apply_move(selected, target, result)
		_active = {}
		pending = {}
		selected = NONE
		ply += 1
		turn = RED if mover == BLUE else BLUE
		phase = Phase.PLAY
		changed.emit()
		_flush_state()
		_pump()
		return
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

# ---------------- Online ----------------
func _wire(pos: Vector2i) -> Dictionary:
	var p := to_local(pos)
	return {"x": p.x, "y": p.y}
# A rotação de 180° é sua própria inversa: serve nos dois sentidos.
func to_local(pos: Vector2i) -> Vector2i:
	return Vector2i(9 - pos.x, 9 - pos.y) if my_team == "red" else pos
func _local_team(server_team: String) -> PieceData.Team:
	return BLUE if server_team == my_team else RED
func exit_to_menu() -> void:
	online = false
	_queue.clear()
	_active = {}
	_queued_state = {}
	get_tree().change_scene_to_file("res://scenes/menu/menu.tscn")
func resign() -> void:
	if online and phase == Phase.PLAY:
		Network.send({"type": "resign"})
func _on_message(msg: Dictionary) -> void:
	match msg.get("type", ""):
		"hello":
			scout_long_attack = msg.get("rules", {}).get("scoutLongAttack", true)
		"state":
			_on_state(msg)
		"move":
			_on_move(msg.move)
		"opponent_connection":
			if online:
				notice.emit("Adversário reconectou." if msg.connected else "Adversário desconectou. Aguardando %d s..." % int(msg.get("timeoutSeconds", 60)))
		"error":
			if online:
				notice.emit(str(msg.get("message", "Erro.")))
				if phase != Phase.DUEL and phase != Phase.GAME_OVER and _active.is_empty() and not _last_state.is_empty():
					_apply_state(_last_state)
func _on_state(msg: Dictionary) -> void:
	if not online:
		online = true
		_pieces.clear()
		_queue.clear()
		_active = {}
		_queued_state = {}
		_apply_state(msg)
		online_match_found.emit()
	elif phase in [Phase.MOVING, Phase.DUEL] or not _queue.is_empty():
		_queued_state = msg
	else:
		_apply_state(msg)
# Chamado pela cena do jogo ao abrir, para desenhar o estado já recebido.
func enter_online_board() -> void:
	history.clear()
	_apply_state(_last_state)
func _flush_state() -> void:
	if not _queued_state.is_empty() and _queue.is_empty() and phase in [Phase.SETUP, Phase.PLAY]:
		var state := _queued_state
		_queued_state = {}
		_apply_state(state)
func _piece_for(cell: Dictionary) -> PieceData:
	var id := int(cell.id)
	var piece: PieceData = _pieces.get(id)
	if piece == null:
		piece = PieceData.new(int(cell.get("type", PieceData.PieceType.SPY)), _local_team(cell.team), id)
		_pieces[id] = piece
	if cell.has("type"):
		piece.special_type = int(cell.type)
	return piece
func _apply_state(msg: Dictionary) -> void:
	_last_state = msg
	var view: Dictionary = msg.view
	my_team = view.team
	opponent_name = str(msg.opponent.username)
	board = BoardLogic.new()
	board.scout_long_attack = scout_long_attack
	var cells: Array = view.board
	for i in cells.size():
		if cells[i] != null:
			board.grid[to_local(Vector2i(i % 10, floori(i / 10.0)))] = _piece_for(cells[i])
	ready_self = view.ready.self
	ready_opponent = view.ready.opponent
	ply = int(view.ply)
	selected = NONE
	pending = {}
	match view.phase:
		"setup":
			phase = Phase.SETUP
			turn = BLUE
		"playing":
			phase = Phase.PLAY
			turn = _local_team(view.turn)
		_:
			phase = Phase.GAME_OVER
			end_reason = str(view.reason)
			flag_captured = end_reason == "flag"
			winner = BoardLogic.DRAW if view.winner == "draw" else _local_team(view.winner)
	changed.emit()
func _on_move(move: Dictionary) -> void:
	if not online:
		return
	var defender = move.get("defenderType")
	_queue.append({
		"from": to_local(Vector2i(int(move.from.x), int(move.from.y))),
		"to": to_local(Vector2i(int(move.to.x), int(move.to.y))),
		"team": _local_team(move.team),
		"attacker_type": int(move.attackerType),
		"defender_type": -1 if defender == null else int(defender),
	})
	_pump()
# Serializa os eventos: primeiro a animação, depois o duelo, depois o próximo lance.
func _pump() -> void:
	if not online:
		return
	if phase == Phase.MOVING:
		if not _motion_done:
			return
		if _active.is_empty():
			if _queue.is_empty() or _queue[0].team != BLUE:
				return
			_active = _queue.pop_front()
		_resolve(_active)
	elif phase == Phase.PLAY and not _queue.is_empty() and _queue[0].team == RED:
		_active = _queue.pop_front()
		selected = _active.from
		target = _active.to
		_motion_done = false
		phase = Phase.MOVING
		movement_started.emit(selected, target, false)
func _resolve(event: Dictionary) -> void:
	var attacker: PieceData = board.grid.get(event.from)
	var defender: PieceData = board.grid.get(event.to)
	if attacker == null or (event.defender_type > 0 and defender == null):
		# Estado local fora de sincronia: adota o do servidor.
		_active = {}
		_queue.clear()
		phase = Phase.PLAY
		_apply_state(_last_state)
		return
	selected = event.from
	target = event.to
	attacker.special_type = event.attacker_type
	if event.defender_type < 0:
		_commit({})
		return
	defender.special_type = event.defender_type
	phase = Phase.DUEL
	pending = board.resolve_combat(attacker, defender)
	duel_started.emit(attacker, defender, pending)
