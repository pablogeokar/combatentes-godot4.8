extends Control

const BoardCamera := preload("res://scenes/board/three_d/board_camera.gd")
var rig: BoardCamera
var halo := MeshInstance3D.new()
var last_phase := -1
const Models := preload("res://scenes/board/three_d/miniatures.gd")
const Board := preload("res://scenes/board/three_d/board_3d.gd")
const DragTrail := preload("res://scenes/board/three_d/drag_trail.gd")
var trail := DragTrail.new()
@onready var stage: SubViewport = $Map/Stage
@onready var camera: Camera3D = $Map/Stage/Scene/Camera
@onready var units: Node3D = $Map/Stage/Scene/Units
var models := Models.new()
var friendly_badge := _badge_style(Color("102f52"))
var enemy_badge := _badge_style(Color("79291d"))
const CAMERA_TIME := 0.24
const MAX_ZOOM := 1.38
@export var follow_moves := true:
	set(active):
		follow_moves = active
		if not active and rig:
			rig.release_focus()

const GOLD := Color("#ffdb69")
var views: Dictionary[Vector2i, MeshInstance3D] = {}
var motion: Tween
var hover := Vector2i(-1, -1)
var moves: Array[Vector2i] = []

func _ready() -> void:
	rig = BoardCamera.new(camera, self)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.385
	ring.outer_radius = 0.46
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = GOLD
	ring.material = gold
	halo.mesh = ring
	halo.visible = false
	units.add_child(halo)
	units.add_child(trail)
	$Map/Stage/Scene/Sun.directional_shadow_max_distance = 52.0
	stage.transparent_bg = true
	$Map.texture = stage.get_texture()
	GameManager.changed.connect(refresh)
	GameManager.movement_started.connect(_animate)
	mouse_exited.connect(_hover.bind(GameManager.NONE))

func fit_view(bounds: Vector2) -> void:
	size = bounds
	$Map.size = bounds
	var resolution := minf(1280.0 / minf(bounds.x, bounds.y), 2048.0 / maxf(bounds.x, bounds.y))
	stage.size = Vector2i((bounds * resolution).round())
	rig.orbit(Vector2.ZERO)

func _hover(cell: Vector2i) -> void:
	if hover == cell:
		return
	hover = cell
	queue_redraw()

const MOUSE := -2
var finger := -1
var second_finger := -1
var second_point := Vector2.ZERO
var touch_cell := Vector2i(-1, -1)
var touch_start := 0
var press_point := Vector2.ZERO
var dragging := false
var selection := Vector2i(-1, -1)

func cancel_touch() -> void:
	if dragging:
		rig.save()
	finger = -1
	second_finger = -1
	dragging = false

func _press(id: int, point: Vector2, double: bool) -> void:
	if finger != -1 or GameManager.phase not in [GameManager.Phase.SETUP, GameManager.Phase.PLAY]:
		return
	touch_cell = cell_at(point)
	if double and not GameManager.board.is_in_bounds(touch_cell):
		rig.reset()
		return
	finger = id
	press_point = point
	touch_start = Time.get_ticks_msec()

func _drag(point: Vector2) -> void:
	var delta := point - press_point
	if not dragging:
		if delta.length() < (6.0 if finger == MOUSE else 15.0):
			return
		dragging = true
		_hover(GameManager.NONE)
	press_point = point
	rig.orbit(delta)

func _release(point: Vector2, canceled: bool) -> void:
	var cell := touch_cell
	var tap := not canceled and not dragging and press_point.distance_to(point) < (6.0 if finger == MOUSE else 15.0)
	var held := finger != MOUSE and Time.get_ticks_msec() - touch_start >= 450
	cancel_touch()
	if tap:
		var unit: PieceData = GameManager.board.grid.get(cell)
		GameManager.click(cell, held and unit != null and unit.team == GameManager.RED)

func _zoom(factor: float, point: Vector2) -> void:
	if GameManager.phase in [GameManager.Phase.SETUP, GameManager.Phase.PLAY]:
		rig.zoom_at(factor, point)
		_hover(GameManager.NONE)

# Dois dedos: afastar ou aproximar faz zoom; mover os dois juntos arrasta a visão.
func _pinch(event: InputEventScreenDrag) -> void:
	var previous := press_point.distance_to(second_point)
	var middle := (press_point + second_point) * 0.5
	if event.index == finger:
		press_point = event.position
	else:
		second_point = event.position
	var distance := press_point.distance_to(second_point)
	var center := (press_point + second_point) * 0.5
	if minf(previous, distance) > 5.0:
		_zoom(distance / previous, center)
	if GameManager.phase in [GameManager.Phase.SETUP, GameManager.Phase.PLAY]:
		rig.pan(middle, center)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if finger >= 0 and second_finger == -1 and finger != event.index:
				second_finger = event.index
				second_point = event.position
			else:
				_press(event.index, event.position, event.double_tap)
		elif second_finger >= 0 and event.index in [finger, second_finger]:
			cancel_touch()
		elif finger == event.index:
			_release(event.position, event.canceled)
		accept_event()
	elif event is InputEventScreenDrag and event.index in [finger, second_finger]:
		if second_finger >= 0:
			_pinch(event)
		else:
			_drag(event.position)
		accept_event()
	elif event is InputEventMagnifyGesture:
		_zoom(event.factor, event.position)
		accept_event()
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseMotion:
			if finger == MOUSE:
				_drag(event.position)
			elif finger == -1:
				_hover(cell_at(event.position))
		elif event is InputEventMouseButton:
			if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
				_zoom(pow(1.15, direction * event.factor), event.position)
				accept_event()
			elif event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					_press(MOUSE, event.position, event.double_click)
				elif finger == MOUSE:
					_release(event.position, event.canceled)
			elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and finger == -1:
				GameManager.click(cell_at(event.position), true)

func _unhandled_key_input(event: InputEvent) -> void:
	if GameManager.phase != GameManager.Phase.DUEL and event.pressed and not event.echo and event.keycode == KEY_R and is_visible_in_tree():
		rig.reset()
		get_viewport().set_input_as_handled()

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
	# A tilted camera can project the torso and head onto other squares.
	for height: float in [0.72, 0.45, 0.25]:
		var point_3d := origin + ray * ((height - origin.y) / ray.y)
		var candidate := Vector2i(floori(point_3d.x + 5), floori(point_3d.z + 5))
		if views.has(candidate) and point_3d.distance_to(Board.cell_center(candidate) + Vector3.UP * height) < 0.24:
			return candidate
	return cell

func _animate(from: Vector2i, to: Vector2i, swapping: bool) -> void:
	if swapping:
		rig.release_focus()
	halo.visible = false
	cancel_touch()
	moves.clear()
	queue_redraw()
	var duration := 0.32 + 0.09 * (Vector2(from).distance_to(Vector2(to)) - 1.0)
	var attack := not swapping and views.has(to)
	var end := Board.cell_center(to)
	if attack:
		# Leave part of the defender visible until the duel takes over.
		end = end.move_toward(Board.cell_center(from), 0.96)
	motion = create_tween().set_parallel(true)
	_slide(views[from], end, duration, swapping, attack)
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

func _slide(view: MeshInstance3D, end: Vector3, duration: float, curved: bool, attack := false) -> void:
	var start := view.position
	var side := (end - start).normalized().cross(Vector3.UP) * 0.45 if curved else Vector3.ZERO
	var follow := follow_moves and not curved
	var ramp := CAMERA_TIME if follow else 0.0
	var total := duration + 2.0 * ramp
	var tracking := follow and (selection == GameManager.selected or rig.amount > 0)
	var original := rig.focus
	var initial := rig.amount
	var local_turn := GameManager.turn == GameManager.BLUE
	# Movimento normal: a peça é arrastada rente ao chão e deixa poeira e marcas.
	# A troca do posicionamento segue em arco, por cima das outras peças.
	var hop := 0.29 if curved else 0.0
	if not curved:
		trail.begin(start)
	if tracking:
		rig.begin_tracking()
		if initial == 0 or not local_turn:
			rig.targets.clear()
	var update := func(elapsed: float) -> void:
		var t := smoothstep(ramp * 0.65, total - ramp * 0.65, elapsed)
		var lift := sin(PI * t)
		view.position = start.lerp(end, t) + (side + Vector3.UP * hop) * lift
		if not curved:
			trail.follow(view.position, t > 0.0 and t < 1.0)
			if elapsed >= total:
				trail.finish()
		queue_redraw()
		if tracking and follow_moves:
			var enter := smoothstep(0.0, ramp, elapsed)
			var finish := smoothstep(total - ramp, total, elapsed)
			var point := view.position if local_turn else original.lerp(view.position, enter)
			var weight := lerpf(initial, 1.0, enter)
			# Finish the opponent’s move in the player’s chosen overview.
			if not attack and not local_turn:
				weight *= 1.0 - finish
			rig.track(point, weight)
		elif follow and follow_moves:
			var amount := smoothstep(0.0, ramp, minf(elapsed, total - elapsed))
			_frame_piece(_project(view.position), amount)
	motion.tween_method(update, 0.0, total, total)

func refresh() -> void:
	if motion and motion.is_running():
		motion.kill()
	trail.finish()
	_frame_piece(Vector2.ZERO, 0.0)
	var game := GameManager
	if last_phase != game.phase:
		last_phase = game.phase
		rig.stop()
		cancel_touch()
	# An online state update can hand back the turn without a move animation.
	if game.phase == game.Phase.PLAY and game.turn == game.BLUE and game.selected == game.NONE and selection == game.NONE and rig.amount > 0:
		rig.release_focus()
	halo.visible = game.selected != game.NONE
	if halo.visible:
		halo.position = Board.cell_center(game.selected) + Vector3.UP * 0.05
	moves.clear()
	if game.phase == game.Phase.PLAY:
		moves = game.board.get_valid_moves(game.selected)
	if selection != game.selected:
		selection = game.selected
		_hover(game.NONE)
		if follow_moves and selection != game.NONE and game.turn == game.BLUE and game.phase == game.Phase.PLAY:
			var destinations: Array[Vector3] = []
			for cell in moves:
				destinations.append(Board.cell_center(cell))
			rig.inspect(Board.cell_center(selection), destinations)
		elif game.turn == game.BLUE or game.phase != game.Phase.PLAY:
			rig.release_focus()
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
	if game.phase == game.Phase.DUEL:
		return
	if game.can_edit() and (game.placing or game.selected != game.NONE):
		for y in range(6, 10):
			for x in 10:
				var cell := Vector2i(x, y)
				if not views.has(cell):
					_outline(cell, Color("8ed9ffbf"), 2)
	if game.phase == game.Phase.MOVING:
		_outline(game.target, GOLD, 3)
	for cell in moves:
		if game.board.grid.has(cell):
			_outline(cell, Color.ORANGE_RED, 4)
		else:
			var center := _project(Board.cell_center(cell))
			draw_circle(center, 11, Color("#173d4e"), true, -1, true)
			draw_circle(center, 8, GOLD, true, -1, true)
	if hover != game.selected and game.board.is_in_bounds(hover) and not game.board.is_lake(hover):
		_outline(hover, Color("#bdfff8cb"), 2)
	for cell in views:
		var piece: PieceData = game.board.grid.get(cell)
		if not piece:
			continue
		var enemy := piece.team == game.RED
		var value: String = PieceData.MARKS[piece.suspicion] if enemy else piece.badge
		if not value.is_empty():
			_badge(_project(views[cell].position) + Vector2(-14, 4), value, enemy)
