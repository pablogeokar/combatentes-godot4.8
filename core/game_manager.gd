extends Node

signal changed
signal movement_started(from: Vector2i, to: Vector2i, swapping: bool)
signal duel_started(attacker: PieceData, defender: PieceData, result: Dictionary)
signal opponent_exchange(a: Vector2i, b: Vector2i)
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
const HOME := Rect2i(0, 6, 10, 4)
var reserve: Array[PieceData] = []
var placing := 0
var formation := preload("res://core/formation_store.gd").new()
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
var opponent_connected := true
var scout_long_attack := true
var _pieces: Dictionary = {}
var _last_state := {}
var _queued_state := {}
var _queue: Array[Dictionary] = []
var _active := {}
var _motion_done := false
var _published_cells: Array[int] = []
var _resend_progress := false
func _ready() -> void:
	Network.message_received.connect(_on_message)
	changed.connect(_publish_progress)
	Network.connection_changed.connect(func(connected: bool) -> void:
		if not connected and online:
			_resend_progress = true
		if not connected and online and phase == Phase.SETUP and ready_self and not _last_state.view.ready.self:
			ready_self = false
			changed.emit()
	)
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
	selected = NONE
	placing = 0
	ready_self = false
	reserve = BoardLogic.make_army(BLUE)
	changed.emit()

func can_edit() -> bool:
	return phase == Phase.SETUP and not ready_self

func can_save_formation() -> bool:
	return can_edit() and reserve.is_empty() and board.can_move(BLUE)

func _home_cell(index: int) -> Vector2i:
	return HOME.position + Vector2i(index % HOME.size.x, floori(index / float(HOME.size.x)))

func current_formation() -> Array[int]:
	if not can_save_formation():
		return []
	var layout: Array[int] = []
	for i in HOME.get_area():
		var piece: PieceData = board.grid.get(_home_cell(i))
		if not piece or piece.team != BLUE:
			return []
		layout.append(piece.special_type)
	return layout

func save_formation(title := "Minha formação") -> bool:
	var layout := current_formation()
	if layout.is_empty():
		return false
	if not formation.save(layout, title):
		notice.emit("Não foi possível salvar a formação.")
		return false
	changed.emit()
	notice.emit("Formação salva neste dispositivo.")
	return true

func load_formation(title := "Minha formação") -> bool:
	var layout := formation.read(title)
	return apply_formation(layout, formation.recovered)

func apply_formation(layout: Array[int], recovered := false) -> bool:
	if not can_edit():
		return false
	if layout.is_empty():
		notice.emit("Não foi possível ler a formação salva.")
		return false
	# Reuse this match's pieces, including the IDs assigned by the server.
	var pool := reserve.duplicate()
	for piece in board.grid.values():
		if piece.team == BLUE:
			pool.append(piece)
	var restored := BoardLogic.new()
	for i in layout.size():
		var kind := layout[i]
		for j in pool.size():
			if pool[j].special_type == kind:
				restored.grid[_home_cell(i)] = pool.pop_at(j)
				break
	if restored.grid.size() != HOME.get_area() or not pool.is_empty() or not restored.can_move(BLUE):
		notice.emit("A formação salva não é válida para esta partida.")
		return false
	board.grid.merge(restored.grid, true)
	reserve.clear()
	selected = NONE
	placing = 0
	changed.emit()
	notice.emit("Formação recuperada da cópia de segurança." if recovered else "Formação carregada.")
	return true

func remaining(kind: int) -> int:
	var count := 0
	for piece in reserve:
		if piece.special_type == kind:
			count += 1
	return count

func choose(kind: int) -> void:
	if can_edit() and remaining(kind) > 0:
		selected = NONE
		placing = 0 if placing == kind else kind
		changed.emit()

func remove_selected() -> void:
	if can_edit() and selected != NONE:
		reserve.append(board.grid[selected])
		board.grid.erase(selected)
		selected = NONE
		changed.emit()

func _collect() -> void:
	for cell in board.grid.keys():
		if board.grid[cell].team == BLUE:
			reserve.append(board.grid[cell])
			board.grid.erase(cell)
	selected = NONE
	placing = 0

func clear_setup() -> void:
	if can_edit():
		_collect()
		changed.emit()

func shuffle_blue() -> void:
	if not can_edit():
		return
	# Complete a partial formation. A second shuffle rearranges the whole army.
	if reserve.is_empty():
		_collect()
	selected = NONE
	placing = 0
	reserve.shuffle()
	var spaces: Array[Vector2i] = []
	for y in range(6, 10):
		for x in 10:
			var cell := Vector2i(x, y)
			if not board.grid.has(cell):
				spaces.append(cell)
	# If the random fill blocks every exit, swap only newly placed pieces.
	var exit := NONE
	var mobile := NONE
	for cell in spaces:
		board.grid[cell] = reserve.pop_back()
		if cell.y == HOME.position.y and not board.is_lake(cell + Vector2i.UP):
			exit = cell
		if board.grid[cell].is_movable:
			mobile = cell
	if exit != NONE and mobile != NONE and not board.can_move(BLUE):
		var blocked := board.grid[exit]
		board.grid[exit] = board.grid[mobile]
		board.grid[mobile] = blocked
	changed.emit()

func start() -> void:
	if not can_edit() or not reserve.is_empty() or not board.can_move(BLUE):
		return
	if online:
		if not Network.connected:
			notice.emit("Sem conexão com o servidor.")
			return
		for swap in _formation_swaps():
			if not Network.send(swap):
				notice.emit("Não foi possível enviar a formação.")
				return
		ready_self = Network.send({"type": "setup_ready"})
	else:
		phase = Phase.PLAY
	selected = NONE
	placing = 0
	changed.emit()

func _setup_click(pos: Vector2i) -> void:
	if not HOME.has_point(pos):
		selected = NONE
	elif board.grid.has(pos):
		placing = 0
		if selected != NONE and selected != pos:
			_begin_motion(selected, pos)
			return
		selected = NONE if selected == pos else pos
	elif selected != NONE:
		board.grid[pos] = board.grid[selected]
		board.grid.erase(selected)
		selected = NONE
	elif placing:
		for i in reserve.size():
			if reserve[i].special_type == placing:
				board.grid[pos] = reserve.pop_at(i)
				break
		if remaining(placing) == 0:
			placing = 0
	else:
		notice.emit("Escolha uma peça na reserva.")
	changed.emit()

func is_local_turn_ready() -> bool:
	if phase != Phase.PLAY or turn != BLUE:
		return false
	# Online moves are animated before the server confirms play or game over.
	return not online or (Network.connected and ply == int(_last_state.view.ply))

func click(pos: Vector2i, right: bool) -> void:
	if turn != BLUE or phase not in [Phase.SETUP, Phase.PLAY]:
		return
	if phase == Phase.SETUP and not right:
		if can_edit():
			_setup_click(pos)
		return
	var piece: PieceData = board.grid.get(pos)
	if right:
		if piece and piece.team == RED:
			piece.suspicion = (piece.suspicion + 1) % PieceData.MARKS.size()
		else:
			selected = NONE
	elif piece and piece.team == BLUE:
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
	if online and swapping and Network.connected:
		# The occupied squares are unchanged. Send only the public gesture,
		# never the private swaps used later to commit the full formation.
		Network.send({"type": "setup_progress", "matchId": _last_state.matchId,
			"cells": _published_cells, "exchange": [_wire(from), _wire(to)]})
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
# Publish occupancy in board order, independent of rank and selection.
func _publish_progress() -> void:
	if not online or not can_edit() or not Network.connected or _last_state.is_empty():
		return
	var cells: Array[int] = []
	for pos in board.grid:
		if board.grid[pos].team == BLUE:
			var server_pos := to_local(pos)
			cells.append(server_pos.y * 10 + server_pos.x)
	cells.sort()
	if cells == _published_cells and not _resend_progress:
		return
	if Network.send({"type": "setup_progress", "matchId": _last_state.matchId, "cells": cells}):
		_published_cells = cells
		_resend_progress = false

# The server keeps a complete, hidden army. Commit the local formation with
# its existing swap protocol, using the server's piece IDs and coordinates.
func _formation_swaps() -> Array[Dictionary]:
	var swaps: Array[Dictionary] = []
	var cells: Array = _last_state.view.board.duplicate()
	for pos in board.grid:
		var piece := board.grid[pos]
		if piece.team != BLUE:
			continue
		var dest := to_local(pos)
		var index := dest.y * 10 + dest.x
		if int(cells[index].id) == piece.id:
			continue
		for i in cells.size():
			if cells[i] != null and int(cells[i].id) == piece.id:
				swaps.append({"type": "setup_swap", "a": _wire(pos), "b": {"x": i % 10, "y": floori(i / 10.0)}})
				var old = cells[index]
				cells[index] = cells[i]
				cells[i] = old
				break
	return swaps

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
		"setup_exchange":
			if online and phase in [Phase.SETUP, Phase.MOVING] and _last_state.view.phase == "setup" and msg.matchId == _last_state.matchId:
				var a := to_local(Vector2i(msg.a.x, msg.a.y))
				var b := to_local(Vector2i(msg.b.x, msg.b.y))
				opponent_exchange.emit(a, b)
		"opponent_connection":
			if online:
				opponent_connected = msg.connected
				if phase == Phase.SETUP:
					changed.emit()
				notice.emit("Adversário reconectou." if msg.connected else "Adversário desconectou. Aguardando %d s..." % int(msg.get("timeoutSeconds", 60)))
		"error":
			if online:
				if phase == Phase.SETUP and not _last_state.view.ready.self:
					ready_self = false
					changed.emit()
				notice.emit(str(msg.get("message", "Erro.")))
				if phase != Phase.DUEL and phase != Phase.GAME_OVER and _active.is_empty() and not _last_state.is_empty():
					_apply_state(_last_state)
func _on_state(msg: Dictionary) -> void:
	if not online:
		online = true
		_last_state = {}
		ready_self = false
		_published_cells.clear()
		_resend_progress = true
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
	if phase == Phase.SETUP:
		changed.emit()
	else:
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
	var view: Dictionary = msg.view
	var was_connected := opponent_connected
	opponent_connected = msg.opponent.get("connected", true)
	# Keep the local draft, reserve and selection intact, including during swap acknowledgements.
	if view.phase == "setup" and not view.ready.self and not _last_state.is_empty() and _last_state.matchId == msg.matchId:
		_last_state = msg
		var refresh := ready_opponent != bool(view.ready.opponent) or was_connected != opponent_connected
		ready_opponent = view.ready.opponent
		for i in 40:
			var pos := Vector2i(i % 10, floori(i / 10.0))
			var remote := to_local(pos)
			var cell = view.board[remote.y * 10 + remote.x]
			if cell == null:
				if board.grid.erase(pos):
					refresh = true
			else:
				var sentinel := _piece_for(cell)
				if board.grid.get(pos) != sentinel:
					board.grid[pos] = sentinel
					refresh = true
		if refresh:
			changed.emit()
		elif _resend_progress:
			_publish_progress()
		return
	_last_state = msg
	reserve.clear()
	placing = 0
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
			if not ready_self:
				_collect()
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
