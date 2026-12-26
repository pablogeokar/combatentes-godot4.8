extends Control

const Models := preload("res://scenes/board/three_d/miniatures.gd")
const Board := preload("res://scenes/board/three_d/board_3d.gd")
@onready var stage: SubViewport = $Map/Stage
@onready var camera: Camera3D = $Map/Stage/Scene/Camera
@onready var units: Node3D = $Map/Stage/Scene/Units
var models := Models.new()
var friendly_badge := _badge_style(Color("102f52"))
var enemy_badge := _badge_style(Color("79291d"))
const CAMERA_TIME := 0.24
const MAX_ZOOM := 1.38
@export var follow_moves := true

const GOLD := Color("#ffdb69")
var views: Dictionary[Vector2i, MeshInstance3D] = {}
var motion: Tween
var hover := Vector2i(-1, -1)
var moves: Array[Vector2i] = []

func _ready() -> void:
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.rotation_degrees = Vector3(-56, -12, 0)
	camera.position = camera.basis.z * 31.5 + camera.basis.x * 0.51 + Vector3.BACK * 0.7
	camera.fov = 23.0
	$Map/Stage/Scene/Sun.directional_shadow_max_distance = 44.0
	stage.transparent_bg = true
	$Map.texture = stage.get_texture()
	GameManager.changed.connect(refresh)
	GameManager.movement_started.connect(_animate)
	mouse_exited.connect(_hover.bind(GameManager.NONE))

func _hover(cell: Vector2i) -> void:
	if hover == cell:
		return
	hover = cell
	queue_redraw()

var finger := -1
var touch_cell := Vector2i(-1, -1)
var touch_start := 0

func cancel_touch() -> void:
	finger = -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var cell := cell_at(event.position)
		if event.pressed and finger == -1:
			if GameManager.turn != GameManager.BLUE or GameManager.phase not in [GameManager.Phase.SETUP, GameManager.Phase.PLAY]:
				return
			finger = event.index
			touch_cell = cell
			touch_start = Time.get_ticks_msec()
		elif not event.pressed and finger == event.index:
			finger = -1
			if not event.canceled and cell == touch_cell:
				var unit: PieceData = GameManager.board.grid.get(cell)
				var mark := unit != null and unit.team == GameManager.RED and Time.get_ticks_msec() - touch_start >= 450
				GameManager.click(cell, mark)
		accept_event()
	elif event is InputEventScreenDrag and event.index == finger:
		if cell_at(event.position) != touch_cell:
			finger = -1
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		var cell := cell_at(event.position)
		_hover(cell)
		if event is InputEventMouseButton and event.pressed and event.button_index in [1, 2]:
			GameManager.click(cell, event.button_index == MOUSE_BUTTON_RIGHT)

func _project(point: Vector3) -> Vector2:
	return camera.unproject_position(point) * size / Vector2(stage.size)

func cell_screen(cell: Vector2i) -> Vector2:
	return $Map.get_transform() * _project(Board.cell_center(cell))

func cell_at(point: Vector2) -> Vector2i:
	var local: Vector2 = $Map.get_transform().affine_inverse() * point
	var pixel := local * Vector2(stage.size) / size
	var origin := camera.project_ray_origin(pixel)
	var ray := camera.project_ray_normal(pixel)
	var hit := origin - ray * origin.y / ray.y
	var cell := Vector2i(floori(hit.x + 5), floori(hit.z + 5))
	if hit.distance_to(Board.cell_center(cell)) < 0.27:
		return cell
	# A head can project across the far edge of its own square.
	for candidate in [cell, cell + Vector2i.DOWN]:
		if not views.has(candidate):
			continue
		var center := Board.cell_center(candidate)
		var head := _project(center + Vector3.UP * 0.72)
		var radius := head.distance_to(_project(center + Vector3.UP * 0.72 + camera.basis.x * 0.2))
		if local.distance_to(head) < radius:
			return candidate
	return cell

func _animate(from: Vector2i, to: Vector2i, swapping: bool) -> void:
	moves.clear()
	queue_redraw()
	var duration := 0.32 + 0.09 * (Vector2(from).distance_to(Vector2(to)) - 1.0)
	var attack := not swapping and views.has(to)
	var end := Board.cell_center(to)
	if attack:
		# Leave part of the defender visible until the duel takes over.
		end = end.move_toward(Board.cell_center(from), 0.72)
	motion = create_tween().set_parallel(true)
	_slide(views[from], end, duration, swapping)
	if swapping:
		_slide(views[to], Board.cell_center(from), duration, true)
	motion.chain().tween_callback(GameManager.movement_finished)

# Transform only the board canvas. The HUD and duel stay in screen space.
func _frame_piece(focus: Vector2, amount: float) -> void:
	var zoom := lerpf(1.0, MAX_ZOOM, amount)
	var margin := size * (zoom - 1.0)
	var anchor := Vector2(smoothstep(0.0, size.x, focus.x), smoothstep(0.0, size.y, focus.y))
	$Map.position = -margin * anchor
	$Map.scale = Vector2.ONE * zoom
	queue_redraw()

func _slide(view: MeshInstance3D, end: Vector3, duration: float, curved: bool) -> void:
	var start := view.position
	var side := (end - start).normalized().cross(Vector3.UP) * 0.45 if curved else Vector3.ZERO
	var follow := follow_moves and not curved
	var ramp := CAMERA_TIME if follow else 0.0
	var total := duration + 2.0 * ramp
	var update := func(elapsed: float) -> void:
		var t := smoothstep(ramp * 0.65, total - ramp * 0.65, elapsed)
		var lift := sin(PI * t)
		view.position = start.lerp(end, t) + (side + Vector3.UP * 0.29) * lift
		queue_redraw()
		if follow:
			var amount := smoothstep(0.0, ramp, minf(elapsed, total - elapsed))
			_frame_piece(_project(view.position), amount)
	motion.tween_method(update, 0.0, total, total)

func refresh() -> void:
	if motion and motion.is_running():
		motion.kill()
	_frame_piece(Vector2.ZERO, 0.0)
	var game := GameManager
	moves.clear()
	if game.phase == game.Phase.PLAY:
		moves = game.board.get_valid_moves(game.selected)
	for cell in views.keys():
		if not game.board.grid.has(cell):
			views[cell].queue_free()
			views.erase(cell)
	for cell in game.board.grid:
		if not views.has(cell):
			var view := MeshInstance3D.new()
			units.add_child(view)
			views[cell] = view
		var piece := game.board.grid[cell]
		views[cell].mesh = models.model(piece)
		views[cell].scale.y = 0.86
		views[cell].position = Board.cell_center(cell)
		views[cell].rotation_degrees.y = -24 if piece.team == game.BLUE else 12
	queue_redraw()

func _outline(cell: Vector2i, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for offset in [Vector3(-1,0,-1), Vector3(1,0,-1), Vector3(1,0,1), Vector3(-1,0,1), Vector3(-1,0,-1)]:
		points.append(_project(Board.cell_center(cell) + offset * 0.46))
	draw_polyline(points, color, width, true)

func _badge_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color("edc683")
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	return style

func _badge(center: Vector2, value: String, enemy: bool) -> void:
	var font := ThemeDB.fallback_font
	var width := maxf(20, font.get_string_size(value, HORIZONTAL_ALIGNMENT_CENTER, -1, 15).x + 7)
	var box := Rect2(center.round() - Vector2(width / 2, 10), Vector2(width, 20))
	draw_style_box(enemy_badge if enemy else friendly_badge, box)
	draw_string(font, box.position + Vector2(0,15), value, HORIZONTAL_ALIGNMENT_CENTER, width, 15, Color.WHITE)

func _draw() -> void:
	draw_set_transform($Map.position, 0.0, $Map.scale)
	var game := GameManager
	if game.selected != game.NONE:
		_outline(game.selected, GOLD, 4)
	if game.phase == game.Phase.MOVING:
		_outline(game.target, GOLD, 3)
	for cell in moves:
		if game.board.grid.has(cell):
			_outline(cell, Color.ORANGE_RED, 4)
		else:
			var center := _project(Board.cell_center(cell))
			draw_circle(center, 11, Color("#173d4e"), true, -1, true)
			draw_circle(center, 8, GOLD, true, -1, true)
	if game.board.is_in_bounds(hover) and not game.board.is_lake(hover):
		_outline(hover, Color("#bdfff8cb"), 2)
	for cell in views:
		var piece: PieceData = game.board.grid.get(cell)
		if not piece:
			continue
		var enemy := piece.team == game.RED
		var value: String = PieceData.MARKS[piece.suspicion] if enemy else piece.badge
		if not value.is_empty():
			_badge(_project(views[cell].position) + Vector2(-14, 4), value, enemy)
