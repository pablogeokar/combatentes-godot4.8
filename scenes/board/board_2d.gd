extends Control

const PIECE := preload("res://scenes/board/piece_2d.tscn")
const STEP := 70.4
const ORIGIN := Vector2(28, 28)
const GOLD := Color("#ffdb69")
var hover := Vector2i(-1, -1)
var moves: Array[Vector2i] = []

func _ready() -> void:
	GameManager.changed.connect(refresh)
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

func refresh() -> void:
	for child in $Units.get_children():
		child.queue_free()
	var game := GameManager
	moves.clear()
	if game.phase == game.Phase.PLAY:
		moves = game.board.get_valid_moves(game.selected)
	for cell in game.board.grid:
		var view: PieceView = PIECE.instantiate()
		$Units.add_child(view)
		view.setup(game.board.grid[cell], game.phase == game.Phase.GAME_OVER)
		view.position = (ORIGIN + Vector2(cell) * STEP + Vector2(3, 2)).round()
		if cell == game.selected or cell in moves:
			var frame := view.get_theme_stylebox("panel") as StyleBoxFlat
			frame.border_color = GOLD if cell == game.selected else Color.ORANGE_RED
			frame.set_border_width_all(5)
			view.position.y -= 2
	queue_redraw()

func rect(cell: Vector2i) -> Rect2:
	return Rect2(ORIGIN + Vector2(cell) * STEP, Vector2.ONE * STEP)

func _draw() -> void:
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
