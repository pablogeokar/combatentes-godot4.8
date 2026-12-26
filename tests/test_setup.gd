extends SceneTree

const P := PieceData.PieceType
var failures := 0
var checks := 0

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHOU: ", description)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game := root.get_node("GameManager")
	var path := "user://test-formation-%s.json" % OS.get_process_id()
	game.formation.path = path
	game.reset()
	check(not game.save_formation() and not game.load_formation(), "não salva reserva vazia nem carrega sem arquivo")
	var board: BoardLogic = game.board
	var corner := Vector2i(9, 9)
	var front := Vector2i(0, 6)
	check(board.grid.size() == 40 and game.reserve.size() == 40, "lado azul vazio")
	game.choose(P.FLAG)
	for cell in [Vector2i(-1, 7), Vector2i(10, 9), Vector2i(2, 5), Vector2i(0, 5), Vector2i.ZERO]:
		game.click(cell, false)
		check(game.remaining(P.FLAG) == 1 and board.grid.size() == 40, "fora da zona %s" % cell)
	game.click(corner, false)
	check(game.remaining(P.FLAG) == 0 and game.placing == 0, "esgota a bandeira")
	game.choose(P.FLAG)
	check(game.placing == 0, "não duplica bandeira")
	game.click(corner, false)
	game.click(front, false)
	check(not board.grid.has(corner) and board.grid[front].special_type == P.FLAG, "mover para casa vazia")
	game.click(front, false)
	game.remove_selected()
	check(game.remaining(P.FLAG) == 1 and not board.grid.has(front), "retirar")
	game.choose(P.SCOUT)
	game.click(front, false)
	game.click(corner, false)
	check(game.remaining(P.SCOUT) == 6, "repetir tipo")
	game.start()
	check(game.phase == game.Phase.SETUP, "não inicia incompleto com saída")
	var scout := board.grid[front]
	game.shuffle_blue()
	check(board.grid[front] == scout and game.reserve.is_empty(), "completar mantém posições")
	game.clear_setup()
	check(game.reserve.size() == 40 and board.grid.size() == 40, "limpar")
	game.choose(P.BOMB)
	for x in [0, 1, 4, 5, 8, 9]:
		game.click(Vector2i(x, 6), false)
	game.shuffle_blue()
	game.start()
	check(game.phase == game.Phase.SETUP and not board.can_move(game.BLUE), "bloqueio sem saída")
	for i in 20:
		game.shuffle_blue()
		check(board.can_move(game.BLUE) and board.grid.size() == 80, "auto-posicionar válido")
	game.clear_setup()
	var ids := {}
	var index := 0
	for kind in range(1, PieceData.COUNTS.size()):
		game.choose(kind)
		for i in PieceData.COUNTS[kind]:
			var cell := Vector2i(index % 10, 6 + floori(index / 10.0))
			game.click(cell, false)
			check(board.grid[cell].special_type == kind, "colocação manual %s" % cell)
			ids[board.grid[cell].id] = true
			index += 1
	check(ids.size() == 40 and game.reserve.is_empty(), "40 identificadores únicos")
	check(game.save_formation(), "salvar formação manual")
	var saved: Array = game.formation.read()
	game.reset()
	board = game.board
	var opponent := board.grid[Vector2i.ZERO]
	var army: Array = game.reserve.duplicate()
	game.choose(P.FLAG)
	game.click(front, false)
	game.click(front, false)
	check(game.load_formation(), "restaurar após reiniciar")
	check(board.grid[Vector2i.ZERO] == opponent and game.selected == game.NONE and game.reserve.is_empty(), "mantém adversário e limpa seleção")
	for i in 40:
		var piece := board.grid[Vector2i(i % 10, 6 + floori(i / 10.0))]
		check(piece.special_type == saved[i] and piece in army, "mesma casa com a peça da nova partida")
	game.shuffle_blue()
	check(game.save_formation(), "substituir formação")
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("{")
	broken.close()
	check(game.load_formation() and game.formation.recovered and board.grid[front].special_type == saved[0], "recuperar cópia anterior")
	DirAccess.remove_absolute(path + ".bak")
	var before := board.grid.duplicate()
	saved[0] = P.FLAG
	broken = FileAccess.open(path, FileAccess.WRITE)
	broken.store_string(JSON.stringify({"version": 1, "cells": saved}))
	broken.close()
	check(not game.load_formation() and board.grid == before, "recusa contagem inválida sem alterar a formação")
	DirAccess.remove_absolute(path)
	var old := FileAccess.open(path, FileAccess.WRITE)
	old.store_string(JSON.stringify({"version": 1, "cells": game.current_formation()}))
	old.close()
	var legacy: Array = game.current_formation()
	check(game.formation.read("Minha formação") == legacy, "lê a formação única antiga")
	game.shuffle_blue()
	check(game.save_formation("Avanço") and not game.save_formation("   "), "salva outra formação com nome")
	var second: Array = game.current_formation()
	check(game.formation.list_local().size() == 2, "mantém a formação antiga")
	check(game.load_formation("Minha formação") and game.current_formation() == legacy, "carrega a formação original")
	check(game.load_formation("Avanço") and game.current_formation() == second, "escolhe a segunda formação")
	var store = game.formation
	check(not store.edit_local("Avanço", second, "  "), "rejeita nome vazio")
	check(not store.edit_local("Avanço", second, "Minha formação"), "rejeita nome repetido")
	check(not store.edit_local("Avanço", []), "rejeita exclusão de versão desatualizada")
	check(store.edit_local("Avanço", second, "  Frente  "), "renomeia no dispositivo")
	check(store.read("Frente") == second and store.read("Avanço").is_empty(), "preserva posições")
	check(store.edit_local("Frente", second) and store.read("Minha formação") == legacy, "exclui somente a escolhida")
	check(store.edit_local("Minha formação", legacy) and store.list_local().is_empty(), "exclui última formação")
	DirAccess.remove_absolute(path)
	check(store.list_local().is_empty(), "recuperação não restaura formação excluída")
	check(game.save_formation("Nova"), "permite salvar depois de excluir a última")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	game.start()
	check(not game.save_formation() and not game.load_formation(), "bloqueia durante partida")
	game.clear_setup()
	game.choose(P.BOMB)
	check(game.phase == game.Phase.PLAY and board.grid.size() == 80 and game.placing == 0, "formação confirmada")
	print(checks, " verificações de posicionamento, ", failures, " falhas")
	quit(1 if failures else 0)
