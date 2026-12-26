extends RefCounted

const DEFAULT := Vector2(-12, 56)
const MIN_PITCH := 46.0
const MAX_PITCH := 82.0

var settings_path := "user://board_camera.cfg"
var angles := DEFAULT
var camera: Camera3D
var canvas: Control
var transition: Tween
var focus := Vector3.ZERO
var amount := 0.0
var zoom := 1.0
var zoom_center := Vector3.ZERO
var focus_zoom := 1.0
var overview := Vector3.ZERO
var targets: Array[Vector3] = []
var slope := Vector2.ONE

func _init(view: Camera3D, board: Control) -> void:
	camera = view
	canvas = board
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	var config := ConfigFile.new()
	if config.load(settings_path) == OK:
		var saved = config.get_value("camera", "angles", DEFAULT)
		if saved is Vector2 and saved.is_finite():
			angles = saved
	orbit(Vector2.ZERO)

func save() -> void:
	var config := ConfigFile.new()
	config.set_value("camera", "angles", angles)
	if config.save(settings_path) != OK:
		push_warning("Não foi possível salvar a posição da câmera.")

func reset() -> void:
	angles = DEFAULT
	zoom = 1.0
	zoom_center = Vector3.ZERO
	stop()
	orbit(Vector2.ZERO)
	save()

func zoom_at(factor: float, point: Vector2) -> void:
	if factor <= 0 or is_equal_approx(factor, 1.0):
		return
	# Manual input takes over from the automatic selection tween.
	if transition:
		transition.kill()
	if amount > 0:
		if focus_zoom > 1.0 or (factor > 1 and amount >= 1.0):
			focus_zoom = clampf(focus_zoom * factor, 1.0, 2.0)
			_apply(amount)
		else:
			if amount >= 1.0 and zoom > 1.0:
				# Zooming out of a selection must lead to the full board.
				zoom = 1.0
				zoom_center = Vector3.ZERO
				orbit(Vector2.ZERO)
			_apply(clampf(amount + log(factor), 0.0, 1.0))
		return
	var previous := zoom
	zoom = clampf(zoom * factor, 1.0, 3.0)
	# Move toward the point under the cursor, keeping it on the same ray.
	if zoom > previous:
		var pixel := point * Vector2(camera.get_viewport().size) / canvas.size
		var ray := camera.project_ray_normal(pixel)
		var hit := camera.position - ray * camera.position.y / ray.y
		var edge := Vector3(5, 0, 5)
		zoom_center = zoom_center.lerp(hit.clamp(-edge, edge), (zoom - previous) / (zoom - 1.0))
	elif zoom == 1.0:
		zoom_center = Vector3.ZERO
	orbit(Vector2.ZERO)

# Ponto do chão (y = 0) sob um ponto da tela do tabuleiro.
func ground_at(point: Vector2) -> Vector3:
	var pixel := point * Vector2(camera.get_viewport().size) / canvas.size
	var origin := camera.project_ray_origin(pixel)
	var ray := camera.project_ray_normal(pixel)
	return origin - ray * origin.y / ray.y
# Arrasta a visão com zoom para que o chão sob `from` passe a ficar sob `to`.
func pan(from: Vector2, to: Vector2) -> void:
	if zoom <= 1.0 or amount > 0 or from.is_equal_approx(to):
		return
	# A câmera anda (1 - 1/zoom) vezes o deslocamento do centro do zoom.
	var shift := (ground_at(from) - ground_at(to)) / (1.0 - 1.0 / zoom)
	var edge := Vector3(5, 0, 5)
	zoom_center = (zoom_center + Vector3(shift.x, 0, shift.z)).clamp(-edge, edge)
	orbit(Vector2.ZERO)
func orbit(delta: Vector2) -> void:
	angles.x = wrapf(angles.x - delta.x * 0.32, -180, 180)
	angles.y = clampf(angles.y + delta.y * 0.19, MIN_PITCH, MAX_PITCH)
	# Fit the full rim and the tallest figures against all four frustum planes.
	var inverse := Basis.from_euler(Vector3(-deg_to_rad(angles.y), deg_to_rad(angles.x), 0)).transposed()
	var aspect := canvas.size.x / canvas.size.y
	camera.keep_aspect = Camera3D.KEEP_HEIGHT if aspect >= 1 else Camera3D.KEEP_WIDTH
	camera.fov = 23.0
	slope = Vector2(maxf(aspect, 1), maxf(1 / aspect, 1)) * tan(deg_to_rad(camera.fov * 0.5)) * 0.96
	var high := Vector2.ZERO
	var low := Vector2.ZERO
	for extent: Vector3 in [Vector3(5.4, -0.65, 5.4), Vector3(5, 1.0, 5)]:
		for x in [-1, 1]:
			for z in [-1, 1]:
				var p := inverse * (extent * Vector3(x, 1, z))
				var reach := slope * p.z
				high = high.max(Vector2(p.x, p.y) + reach)
				low = low.min(Vector2(p.x, p.y) - reach)
	var midpoint := (high + low) * 0.5
	var distances := (high - low) / (2 * slope)
	var full := Vector3(midpoint.x, midpoint.y, maxf(distances.x, distances.y))
	overview = full.lerp(inverse * zoom_center, 1.0 - 1.0 / zoom)
	_apply(amount)

func _apply(weight: float) -> void:
	amount = weight
	if is_zero_approx(weight):
		focus_zoom = 1.0
	var yaw := angles.x - 17 * weight
	var pitch := lerpf(angles.y, maxf(41, angles.y - 17), weight)
	camera.rotation_degrees = Vector3(-pitch, yaw, 0)
	var close := _focus_position()
	if focus_zoom > 1.0:
		close = (focus + Vector3.UP * 0.38).lerp(close, 1.0 / focus_zoom)
	camera.position = (camera.basis * overview).lerp(close, weight)
	canvas.queue_redraw()

# Keep the selected piece centered unless a distant legal destination needs space.
func _focus_position() -> Vector3:
	var anchor := focus + Vector3.UP * 0.38
	var distance := 11.5
	if targets.is_empty():
		return anchor + camera.basis.z * distance
	var inverse := camera.basis.transposed()
	var high := Vector2.ONE * 0.6
	var low := -high
	for point in targets:
		var p := inverse * (point - anchor)
		var reach := slope * p.z + Vector2.ONE * 0.6
		high = high.max(Vector2(p.x, p.y) + reach)
		low = low.min(Vector2(p.x, p.y) - reach)
	var required := (high - low) / (2 * slope)
	distance = maxf(distance, maxf(required.x, required.y))
	var offset := Vector2.ZERO.clamp(high - slope * distance, low + slope * distance)
	return anchor + camera.basis * Vector3(offset.x, offset.y, distance)

func inspect(point: Vector3, destinations: Array[Vector3]) -> void:
	if transition:
		transition.kill()
	transition = camera.create_tween().set_trans(Tween.TRANS_SINE)
	if amount > 0:
		transition.tween_method(_apply, amount, 0.0, 0.23)
	transition.tween_callback(func() -> void:
		focus = point
		targets = destinations
	)
	transition.tween_method(_apply, 0.0, 1.0, 0.42)

func begin_tracking() -> void:
	if transition:
		transition.kill()

func track(point: Vector3, weight: float) -> void:
	focus = point
	_apply(weight)

func release_focus() -> void:
	if transition:
		transition.kill()
	if amount > 0:
		transition = camera.create_tween().set_trans(Tween.TRANS_SINE)
		transition.tween_method(_apply, amount, 0.0, 0.25)

func stop() -> void:
	if transition:
		transition.kill()
	_apply(0.0)
