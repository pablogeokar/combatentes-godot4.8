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
		if rank < P.MARSHAL:
			pairs.append([rank+1,rank])
	pairs.append([P.SCOUT,P.SERGEANT])
	for pair in pairs:
		game.reset()
		game.shuffle_blue()
		game.board.grid[FROM] = PieceData.new(pair[0])
		game.board.grid[TO] = PieceData.new(pair[1],game.RED)
		game.start()
		game.request_move(FROM,TO)
		board.motion.custom_step(2.0)
		check(duel.visible and game.phase == game.Phase.DUEL,"duelo em andamento")
		duel.timeline.custom_step(0.8)
		var caption: Label = duel.get_node("Caption")
		check(not duel.struck and not caption.visible and not duel.vignette.get_shader_parameter("show_result"), "rodapé oculto antes do golpe")
		check(board.views[TO].mesh == board.models.castings[pair[1]],"revelação temporária")
		for i in 2:
			var piece: PieceData = duel.fighters[i].piece
			var tag: Label = duel.tags[i]
			check(tag.visible and tag.text == "%s · %s" % [piece.badge, piece.name], "identificação do combatente")
			check(board.get_global_rect().encloses(tag.get_global_rect()), "patente dentro da área do jogo")
		check(not duel.tags[0].get_rect().intersects(duel.tags[1].get_rect()), "patentes separadas")
		duel.timeline.custom_step(0.2)
		check(duel.fighters[0].view.position.distance_to(duel.fighters[1].view.position) >= 0.714, "bases separadas no golpe")
		for fighter in duel.fighters:
			check(fighter.tip().is_finite(), "posição válida da arma")
		if pair[1] in [P.BOMB, P.FLAG]:
			check(duel.effect.lines.is_empty(), "sem disparos na bomba ou bandeira")
		elif pair == [P.SERGEANT,P.SERGEANT]:
			check(duel.effect.lines.size() == 12, "três clarões e três rastros por sargento no empate")
		else:
			check(not duel.effect.lines.is_empty(), "rastro do ataque")
		if pair == [P.SPY,P.MARSHAL]:
			check(duel.fighters[0].attacking and not duel.fighters[1].attacking, "marechal em guarda contra o espião")
		var guards := []
		for fighter in duel.fighters:
			if fighter.lost and not fighter.attacking and fighter.piece.special_type <= P.MARSHAL:
				var pose: Transform3D = fighter.material.get_shader_parameter("torso")
				check(not pose.is_equal_approx(Transform3D.IDENTITY), "guarda antes do impacto")
				guards.append([fighter,pose])
		duel.timeline.custom_step(0.06)
		for guard in guards:
			var target = guard[0]
			var reaction: Transform3D = target.material.get_shader_parameter("torso")
			check(not reaction.is_equal_approx(guard[1]) and reaction.is_finite(), "reação corporal ao golpe")
			if target.incoming == P.SERGEANT:
				for shot in 3:
					var offset: float = shot * target.BURST
					check(target.shock(offset + 0.03) > target.shock(offset), "reação a cada disparo")
		duel.timeline.custom_step(0.14)
		check(duel.struck and duel.effect.get_viewport() == board.stage,"impacto no tabuleiro")
		var result: Dictionary = game.pending
		check(caption.visible and caption.text == result.message and duel.vignette.get_shader_parameter("show_result"), "rodapé mostra apenas o resultado")
		var arena: Node3D = duel.arena
		check(arena.visible and arena.get_parent() == board.units, "arena ativa no impacto")
		check(not board.trail.dust.visible, "sem poeira residual ao pular movimento")
		duel.timeline.custom_step(0.25)
		for fighter in duel.fighters:
			if fighter.lost:
				check(fighter.view.material_override == fighter.ghost and fighter.view.position.y > 0, "fantasma se eleva")
				check(fighter.smoke.visible, "fumaça acompanha a transformação")
			else:
				check(fighter.view.material_override == fighter.solid and not fighter.smoke, "vencedor permanece sólido")
		duel.timeline.custom_step(0.42)
		for fighter in duel.fighters:
			if fighter.piece == result.winner:
				check(fighter.cheer > 0.95 and fighter.ring.scale.x > 1, "destaque do vencedor")
				var torso: Transform3D = fighter.material.get_shader_parameter("torso")
				var head: Transform3D = fighter.material.get_shader_parameter("head")
				check(torso != Transform3D.IDENTITY or head != Transform3D.IDENTITY, "gesto de vitória")
				check(duel.effect.light.light_energy > 0.0, "luz na comemoração")
			else:
				check(is_zero_approx(fighter.cheer), "sem comemoração na derrota ou empate")
		duel.timeline.custom_step(0.57)
		for fighter in duel.fighters:
			check(is_zero_approx(fighter.cheer) and fighter.ring.scale == Vector3.ONE, "fim da comemoração")
		check(not arena.visible, "arena recolhida no retorno")
		for fighter in duel.fighters:
			if fighter.lost:
				check(not fighter.smoke.visible, "fumaça dissipada")
		duel.timeline.custom_step(0.16)
		check(arena.is_queued_for_deletion(), "remove arena ao terminar")
		check(duel.tags.is_empty(), "remove identificações após o combate")
		check(not duel.visible and not game.board.grid.has(FROM),"fim do combate")
		check(game.board.grid.get(TO) == result.winner,"sobrevivente ou empate")
		await process_frame
	game.reset()
	game.shuffle_blue()
	game.board.grid[FROM] = PieceData.new(P.SERGEANT)
	game.board.grid[TO] = PieceData.new(P.SCOUT,game.RED)
	game.start()
	game.request_move(FROM,TO)
	board.motion.custom_step(2.0)
	duel.timeline.custom_step(1.87)
	var interrupted_smoke: MeshInstance3D = duel.fighters[1].smoke
	var interrupted_arena: Node3D = duel.arena
	game.reset()
	await process_frame
	check(not is_instance_valid(interrupted_smoke) and not is_instance_valid(interrupted_arena), "limpa fumaça e arena ao interromper")
	check(duel.tags.is_empty() and not duel.visible and not duel.timeline.is_valid(),"interrompe animação ao reiniciar")
	for view in board.views.values():
		check(view.material_override == null and is_zero_approx(view.position.y),"restaura miniatura")
	main.queue_free()
	await create_timer(0.8).timeout
	print(checks," verificações de combate, ",failures," falhas")
	quit(1 if failures else 0)
