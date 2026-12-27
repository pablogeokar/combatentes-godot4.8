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
	DirAccess.make_dir_recursive_absolute("res://build/previews/duelo")
	run.call_deferred()

func run() -> void:
	var main := load("res://scenes/main.tscn").instantiate() as Node
	root.add_child(main)
	var game := root.get_node("GameManager")
	var board := main.get_node("Board2D")
	var duel := main.get_node("DuelOverlay")
	var movie = OS.get_cmdline_user_args().has("movie")
	var index = 0
	for pair in [[P.SPY,P.MARSHAL],[P.CAPTAIN,P.BOMB],[P.SERGEANT,P.SERGEANT]]:
		game.reset()
		game.shuffle_blue()
		game.board.grid.erase(Vector2i(0,0))
		game.board.grid[FROM] = PieceData.new(pair[0])
		game.board.grid[TO] = PieceData.new(pair[1],game.RED)
		game.start()
		for n in 4: await process_frame
		game.request_move(FROM,TO)
		board.motion.custom_step(2.0)
		duel.timeline.pause()
		var last = 0.0
		for i in (range(74) if movie else [23,31,43,51,55,56,57,58,59,60,61,62,63,64,72]):
			var t = i/30.0
			duel.timeline.custom_step(t-last)
			last = t
			await RenderingServer.frame_post_draw
			var img = root.get_texture().get_image()
			img.resize(1280,720,Image.INTERPOLATE_LANCZOS)
			img.save_jpg("res://build/previews/duelo/f%03d.jpg" % (index+i),0.96)
		duel.timeline.custom_step(0.2)
		index += 74
		await process_frame
	main.queue_free()
	await create_timer(0.8).timeout
	quit()
