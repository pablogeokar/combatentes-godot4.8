extends SceneTree

const P := PieceData.PieceType
const FROM := Vector2i(4,6)
const TO := Vector2i(4,5)
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		printerr("FALHOU: ",message)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var main := load("res://scenes/main.tscn").instantiate() as Node
	root.add_child(main)
	var game := root.get_node("GameManager")
	var board := main.get_node("Board2D")
	var duel := main.get_node("DuelOverlay")
	var pairs := [[P.SPY,P.MARSHAL],[P.MINER,P.BOMB],[P.CAPTAIN,P.BOMB],[P.SCOUT,P.FLAG]]
	for rank in range(P.SPY,P.MARSHAL + 1):
		pairs.append([rank,rank])
	for pair in pairs:
		game.reset()
		game.board.grid[FROM] = PieceData.new(pair[0])
		game.board.grid[TO] = PieceData.new(pair[1],game.RED)
		game.start()
		game.request_move(FROM,TO)
		board.motion.custom_step(2.0)
		check(duel.visible and game.phase == game.Phase.DUEL,"duelo em andamento")
		duel.timeline.custom_step(0.85)
		check(board.views[TO].mesh == board.models.castings[pair[1]],"revelação temporária")
		check(duel.struck and duel.effect.get_viewport() == board.stage,"impacto no tabuleiro")
		var result: Dictionary = game.pending
		duel.timeline.custom_step(2.0)
		check(not duel.visible and not game.board.grid.has(FROM),"fim do combate")
		check(game.board.grid.get(TO) == result.winner,"sobrevivente ou empate")
		await process_frame
	game.reset()
	game.board.grid[FROM] = PieceData.new(P.SERGEANT)
	game.board.grid[TO] = PieceData.new(P.SCOUT,game.RED)
	game.start()
	game.request_move(FROM,TO)
	board.motion.custom_step(2.0)
	duel.timeline.custom_step(0.65)
	game.reset()
	await process_frame
	check(not duel.visible and not duel.timeline.is_valid(),"interrompe animação ao reiniciar")
	for view in board.views.values():
		check(view.material_override == null and is_zero_approx(view.position.y),"restaura miniatura")
	main.queue_free()
	await create_timer(0.8).timeout
	print(checks," verificações de combate, ",failures," falhas")
	quit(1 if failures else 0)
