extends Control

const PIECE := preload("res://scenes/board/piece_2d.tscn")
const STEP := 70.4
const ORIGIN := Vector2(28, 28)
const GOLD := Color("#ffdb69")
var views: Dictionary[Vector2i, PieceView] = {}
var motion: Tween
var hover := Vector2i(-1, -1)
var moves: Array[Vector2i] = []

func _ready() -> void:
	GameManager.changed.connect(refresh)
	GameManager.movement_started.connect(_animate)
	mouse_exited.connect(_hover.bind(GameManager.NONE))

func _hover(cell: Vector2i) -> void:
	hover = cell
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var cell := Vector2i(((event.position - ORIGIN) / STEP).floor())
		_hover(cell)
		if event is InputEventMouseButton and event.pressed and event.button_index in [1, 2]:
			GameManager.click(cell, event.button_index == MOUSE_BUTTON_RIGHT)

func _position_for(cell: Vector2i) -> Vector2:
	return (ORIGIN + Vector2(cell) * STEP + Vector2(3, 2)).round()

func _animate(from: Vector2i, to: Vector2i, swapping: bool) -> void:
	moves.clear()
	queue_redraw()
	var duration := 0.32 + 0.09 * (Vector2(from).distance_to(Vector2(to)) - 1.0)
	var attack := not swapping and views.has(to)
	var end := _position_for(to)
	if attack:
		# Leave part of the defender visible until the duel takes over.
		end = end.move_toward(_position_for(from), STEP * 0.42)
	motion = create_tween().set_parallel(true)
	_slide(views[from], end, duration, swapping)
	if swapping:
		_slide(views[to], _position_for(from), duration, true)
	motion.chain().tween_callback(GameManager.movement_finished)

func _slide(view: PieceView, end: Vector2, duration: float, curved: bool) -> void:
	var start := view.position
	var side := (end - start).normalized().orthogonal() * 36.0 if curved else Vector2.ZERO
	# Raise the moving piece only among board pieces, below the duel overlay.
	$Units.move_child(view, -1)
	var frame := view.get_theme_stylebox("panel") as StyleBoxFlat
	frame.border_color = GOLD
	frame.shadow_size = 8
	frame.shadow_offset = Vector2(0, 6)
	var update := func(t: float) -> void:
		var lift := sin(PI * t)
		view.position = start.lerp(end, t) + side * lift
		view.scale = Vector2.ONE * (1.0 + 0.09 * lift)
	motion.tween_method(update, 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func refresh() -> void:
	if motion and motion.is_running():
		motion.kill()
	views.clear()
	for child in $Units.get_children():
		child.queue_free()
	var game := GameManager
	moves.clear()
	if game.phase == game.Phase.PLAY:
		moves = game.board.get_valid_moves(game.selected)
	for cell in game.board.grid:
		var view: PieceView = PIECE.instantiate()
		$Units.add_child(view)
		view.setup(game.board.grid[cell])
		views[cell] = view
		view.position = _position_for(cell)
		if cell == game.selected or cell in moves:
			var frame := view.get_theme_stylebox("panel") as StyleBoxFlat
			frame.border_color = GOLD if cell == game.selected else Color.ORANGE_RED
			frame.set_border_width_all(5)
			view.position.y -= 2
	queue_redraw()

func rect(cell: Vector2i) -> Rect2:
	return Rect2(ORIGIN + Vector2(cell) * STEP, Vector2.ONE * STEP)

func _draw() -> void:
	if GameManager.phase == GameManager.Phase.MOVING:
		draw_rect(rect(GameManager.selected), Color("#65ffdb69"))
		draw_rect(rect(GameManager.target), GOLD, false, 3)
		return
	if GameManager.selected != GameManager.NONE:
		draw_rect(rect(GameManager.selected), GOLD)
	for cell in moves:
		var box := rect(cell)
		if GameManager.board.grid.has(cell):
			draw_rect(box, Color.ORANGE_RED)
		else:
			draw_rect(box, Color("#5064d9ff"))
			draw_circle(box.get_center(), 11, Color("#173d4e"))
			draw_circle(box.get_center(), 8, GOLD)
	if GameManager.board.is_in_bounds(hover) and not GameManager.board.is_lake(hover):
		draw_rect(rect(hover), Color("#bdfff8cb"), false, 3)
