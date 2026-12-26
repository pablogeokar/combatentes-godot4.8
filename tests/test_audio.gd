extends SceneTree

const P := PieceData.PieceType
var failed := false

func check(ok: bool, description: String) -> void:
	if not ok:
		failed = true
		printerr("FALHOU: ", description)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	create_timer(22).timeout.connect(func() -> void: quit(2))
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 10.0
	AudioServer.add_bus_effect(0, capture)
	var main := load("res://scenes/main.tscn").instantiate() as Node
	root.add_child(main)
	var music: AudioStreamPlayer = main.get_node("Music")
	var duel := main.get_node("DuelOverlay")
	var game := root.get_node("GameManager")
	await create_timer(0.2).timeout
	check(music.playing and music.bus == &"Music", "trilha automática")
	music.seek(music.stream.get_length() - 0.2)
	await create_timer(0.6).timeout
	check(music.playing and music.get_playback_position() < 1.0, "reinício da trilha")
	for cue in ["Shot", "Disarm", "Explosion"]:
		var attacker := PieceData.new(P.MINER if cue == "Disarm" else P.CAPTAIN)
		var defender := PieceData.new(P.SPY if cue == "Shot" else P.BOMB, PieceData.Team.RED)
		game.reset()
		game.shuffle_blue()
		game.board.grid[Vector2i(4,6)] = attacker
		game.board.grid[Vector2i(4,5)] = defender
		game.start()
		game.request_move(Vector2i(4,6),Vector2i(4,5))
		await game.duel_started
		var player := duel.get_node(cue) as AudioStreamPlayer
		await create_timer(0.6).timeout
		check(not player.playing, cue + " aguarda impacto")
		await create_timer(0.5).timeout
		check(player.playing and player.bus == &"SFX", cue + " toca no impacto")
		for other in ["Shot", "Disarm", "Explosion"]:
			if cue != other:
				check(not duel.get_node(other).playing, "efeito exclusivo")
		await duel.duel_finished
		if cue == "Explosion":
			check(player.playing, "explosão continua após duelo")
	game.reset()
	await create_timer(2.0).timeout
	check(not duel.get_node("Explosion").playing, "fim da explosão")
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	print("Pico da mixagem em dBFS: ", linear_to_db(peak))
	check(peak > 0.05 and peak < 1.0, "saída de áudio")
	AudioServer.remove_bus_effect(0, 0)
	main.queue_free()
	await create_timer(0.2).timeout
	quit(1 if failed else 0)
