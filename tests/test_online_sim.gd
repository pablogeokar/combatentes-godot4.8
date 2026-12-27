extends SceneTree
# Simula mensagens do servidor para cobrir duelo, fila de estados, perspectiva e erros.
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
func cell(id: int, team: String, type := 0) -> Dictionary:
	var c := {"id": id, "team": team}
	if type > 0:
		c["type"] = type
	return c
func state(team: String, phase: String, turn: String, ply: int, pieces: Dictionary, extra := {}) -> Dictionary:
	var board: Array = []
	board.resize(100)
	for pos: Vector2i in pieces:
		board[pos.y * 10 + pos.x] = pieces[pos]
	var view := {"phase": phase, "team": team, "turn": turn, "ply": ply, "board": board,
		"ready": {"self": true, "opponent": true}, "winner": null, "reason": null}
	view.merge(extra, true)
	return {"type": "state", "matchId": "m1", "opponent": {"id": "u2", "username": "rival"}, "view": view}
func move_event(team: String, from: Vector2i, to: Vector2i, attacker: int, defender) -> Dictionary:
	return {"type": "move", "move": {"ply": 0, "team": team, "from": {"x": from.x, "y": from.y},
		"to": {"x": to.x, "y": to.y}, "attackerType": attacker, "defenderType": defender,
		"outcome": "move", "message": null}}
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var game := root.get_node("GameManager")
	var net := root.get_node("Network")
	net.connected = true
	# Um novo estado não deve interromper as peças que ainda estão descendo.
	var setup := {"ready": {"self": false, "opponent": false}}
	var home := Vector2i(4, 6)
	var away := Vector2i(5, 3)
	var draft := {home: cell(1, "blue", 2), Vector2i(5, 6): cell(2, "blue", 2)}
	game._on_message(state("blue", "setup", "blue", 0, draft, setup))
	var preview := load("res://scenes/board/board_2d.tscn").instantiate() as Control
	root.add_child(preview)
	preview.refresh()
	game.choose(PieceData.PieceType.SCOUT)
	game.click(home, false)
	var drop: Tween = preview.placements[home]
	drop.custom_step(0.15)
	var height: float = preview.views[home].position.y
	check(height > 0, "peça local desce de cima")
	draft[away] = cell(-36, "red")
	game._on_message(state("blue", "setup", "blue", 0, draft, setup))
	check(preview.views[home].position.y == height and preview.placements[home] == drop, "mantém animação local")
	var remote: Tween = preview.placements[away]
	remote.custom_step(0.15)
	check(preview.views[away].mesh == preview.models.hidden and preview.views[away].position.y > 0, "sentinela desce oculta")
	var sentinel: MeshInstance3D = preview.views[away]
	var midair := sentinel.transform
	draft.erase(away)
	game._on_message(state("blue", "setup", "blue", 0, draft, setup))
	check(not remote.is_valid() and not preview.views.has(away), "retirada cancela animação")
	check(preview.withdrawals.get(away) == sentinel and sentinel.transform == midair, "retirada continua da posição atual")
	check(sentinel.mesh == preview.models.hidden, "mantém sentinela oculta na retirada")
	draft[away] = cell(-36, "red")
	game._on_message(state("blue", "setup", "blue", 0, draft, setup))
	check(sentinel.is_queued_for_deletion() and not preview.withdrawals.has(away), "reposição cancela a retirada anterior")
	preview.placements[away].custom_step(0.5)
	drop.custom_step(0.4)
	check(preview.placements.is_empty() and is_zero_approx(preview.views[home].position.y), "pousa na casa")
	var destination := Vector2i(0, 6)
	var moving: MeshInstance3D = preview.views[home]
	game.click(home, false)
	game.click(destination, false)
	preview.placements[destination].custom_step(0.27)
	check(moving.position.y > 1 and absf(moving.position.x + 2.5) < 0.01, "passa por cima das casas intermediárias")
	var before := moving.transform
	game.click(destination, false)
	game.click(home, false)
	check(moving.transform == before and preview.views[home] == moving, "redireciona sem saltar nem duplicar a peça")
	preview.placements[home].custom_step(1.0)
	check(moving.position.is_equal_approx(Vector3(-0.5, 0, 1.5)) and preview.withdrawals.is_empty(), "retorna ao centro sem retirada")
	var adjacent := Vector2i(5, 6)
	game.choose(PieceData.PieceType.SCOUT)
	game.click(adjacent, false)
	game.click(adjacent, false)
	game.click(home, false)
	check(preview.placements.is_empty() and preview.motion.is_valid(), "troca assume a animação")
	preview.motion.custom_step(1.0)
	check(preview.placements.is_empty(), "troca não repete a queda")
	var local_view: MeshInstance3D = preview.views[home]
	var rival_view: MeshInstance3D = preview.views[away]
	game.click(home, false)
	game.remove_selected()
	draft.erase(away)
	game._on_message(state("blue", "setup", "blue", 0, draft, setup))
	check(preview.withdrawals.size() == 2 and game.reserve.size() == 1, "reserva atualizada durante retiradas simultâneas")
	await create_timer(0.12).timeout
	check(local_view.position.y > 0 and rival_view.position.y > 0, "as peças dos dois lados sobem")
	await create_timer(0.32).timeout
	check(preview.withdrawals.is_empty() and not is_instance_valid(local_view) and not is_instance_valid(rival_view), "remove as duas miniaturas ao terminar")
	preview.free()
	game.online = false
	# --- Perspectiva vermelha: coordenadas giram e os times se invertem ---
	game._on_message({"type": "hello", "rules": {"scoutLongAttack": true}})
	game._on_message(state("red", "setup", "blue", 0, {
		Vector2i(1, 2): cell(41, "red", 10), Vector2i(8, 7): cell(1, "blue"),
	}))
	check(game.online and game.my_team == "red", "online como vermelho")
	check(game.board.grid.has(Vector2i(8, 7)) and game.board.grid[Vector2i(8, 7)].team == PieceData.Team.BLUE, "minha ficha gira para baixo")
	check(game.board.grid[Vector2i(8, 7)].special_type == 10, "tipo próprio visível")
	check(game.board.grid[Vector2i(1, 2)].team == PieceData.Team.RED, "ficha do rival no topo")
	check(game.to_local(Vector2i(0, 0)) == Vector2i(9, 9), "rotação 180°")
	game.online = false
	game._pieces.clear()
	game.my_team = "blue"
	# --- Partida como azul ---
	var major := Vector2i(4, 6)
	var foe := Vector2i(4, 5)
	game._on_message(state("blue", "playing", "blue", 0, {
		major: cell(1, "blue", 7), foe: cell(41, "red"), Vector2i(9, 9): cell(2, "blue", 12),
		Vector2i(9, 0): cell(42, "red"), Vector2i(0, 0): cell(43, "red"),
	}))
	check(game.online and game.phase == game.Phase.PLAY and game.turn == game.BLUE, "estado de partida")
	check(game.board.grid[foe].team == PieceData.Team.RED, "rival oculto")
	var main := load("res://scenes/main.tscn").instantiate() as Node
	root.add_child(main)
	await process_frame
	var bell: AudioStreamPlayer = main.get_node("TurnBell")
	check(bell.playing, "campainha ao entrar na própria vez")
	bell.stop()
	game.click(major, false)
	game.click(foe, false)
	check(game.phase == game.Phase.MOVING, "lance enviado e animando")
	# Erro do servidor durante a animação: volta ao último estado.
	game._on_message({"type": "error", "code": "invalid_move", "message": "Jogada inválida."})
	check(game.phase == game.Phase.PLAY and game.board.grid.has(major), "erro restaura o estado")
	check(not bell.playing, "seleção e jogada rejeitada não repetem a campainha")
	game.request_move(major, foe)
	# O servidor responde: evento e estado chegam durante a animação.
	game._on_message(move_event("blue", major, foe, 7, 4))
	game._on_message(state("blue", "playing", "red", 1, {
		foe: cell(1, "blue", 7), Vector2i(9, 9): cell(2, "blue", 12),
		Vector2i(9, 0): cell(42, "red"), Vector2i(0, 0): cell(43, "red"),
	}))
	check(game._queued_state.size() > 0, "estado aguarda a animação")
	check(await until(func() -> bool: return game.phase == game.Phase.DUEL), "duelo abre")
	check(game.pending.message == "MAJOR VENCEU" and game.board.grid[foe].special_type == 4, "duelo revela o sargento")
	check(await until(func() -> bool: return game.phase == game.Phase.PLAY, 6.0), "duelo termina")
	check(game.turn == game.RED and game.ply == 1 and game.board.grid[foe].team == PieceData.Team.BLUE, "major ocupa a casa")
	check(game._queued_state.is_empty(), "estado aplicado depois do duelo")
	check(not bell.playing, "silêncio na vez do rival")
	# Lance do rival sem combate.
	game._on_message(move_event("red", Vector2i(9, 0), Vector2i(9, 1), 2, null))
	check(game.phase == game.Phase.MOVING and game.board.grid.has(Vector2i(9, 0)), "rival anima")
	game._on_message(state("blue", "playing", "blue", 2, {
		foe: cell(1, "blue", 7), Vector2i(9, 9): cell(2, "blue", 12),
		Vector2i(9, 1): cell(42, "red"), Vector2i(0, 0): cell(43, "red"),
	}))
	check(await until(func() -> bool: return game.phase == game.Phase.PLAY and game.ply == 2), "lance do rival aplicado")
	check(game.turn == game.BLUE and game.board.grid.has(Vector2i(9, 1)) and not game.board.grid.has(Vector2i(9, 0)), "rival avançou")
	check(game.board.grid[Vector2i(9, 1)].team == PieceData.Team.RED, "continua oculto")
	check(bell.playing, "campainha após a animação online")
	bell.stop()
	game._on_message(game._last_state)
	check(not bell.playing, "estado repetido não toca novamente")
	# Two quiet moves should restore the full board after the rival's reply.
	var board_view := main.get_node("Board2D")
	var overview: Transform3D = board_view.camera.transform
	game.click(foe, false)
	game.click(major, false)
	game._on_message(move_event("blue", foe, major, 7, null))
	check(await until(func() -> bool: return game.ply == 3), "avanço local sem batalha")
	check(board_view.rig.amount > 0.95, "foco mantido até a resposta online")
	game._on_message(move_event("red", Vector2i(9, 1), Vector2i(9, 2), 2, null))
	check(await until(func() -> bool: return game.ply == 4), "resposta online sem batalha")
	check(game.turn == game.BLUE and board_view.camera.transform.is_equal_approx(overview), "visão geral após resposta online")
	# Fim de jogo: o estado final revela todas as peças.
	game._on_message(state("blue", "finished", "blue", 5, {
		foe: cell(1, "blue", 7), Vector2i(9, 9): cell(2, "blue", 12),
		Vector2i(9, 1): cell(42, "red", 12), Vector2i(0, 0): cell(43, "red", 5),
	}, {"winner": "blue", "reason": "flag"}))
	check(not bell.playing, "sem campainha ao encerrar a partida")
	check(game.phase == game.Phase.GAME_OVER and game.winner == game.BLUE and game.flag_captured, "vitória online")
	await process_frame
	check(main.get_node("EndScreen").visible and not main.get_node("EndScreen/Replay").visible, "tela de vitória sem revanche")
	check(game.board.grid[Vector2i(0, 0)].special_type == 5, "exército revelado no fim")
	main.queue_free()
	await create_timer(0.25).timeout
	print(checks, " verificações online simuladas, ", failures, " falhas")
	quit(1 if failures else 0)
