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
var overview := Vector3.ZERO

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
	stop()
	orbit(Vector2.ZERO)
	save()

func orbit(delta: Vector2) -> void:
	angles.x = wrapf(angles.x - delta.x * 0.32, -180, 180)
	angles.y = clampf(angles.y + delta.y * 0.19, MIN_PITCH, MAX_PITCH)
	# Fit the full rim and the tallest figures against all four frustum planes.
	var inverse := Basis.from_euler(Vector3(-deg_to_rad(angles.y), deg_to_rad(angles.x), 0)).transposed()
	var aspect := canvas.size.x / canvas.size.y
	camera.keep_aspect = Camera3D.KEEP_HEIGHT if aspect >= 1 else Camera3D.KEEP_WIDTH
	camera.fov = 23.0
	var slope := Vector2(maxf(aspect, 1), maxf(1 / aspect, 1)) * tan(deg_to_rad(camera.fov * 0.5)) * 0.96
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
	overview = Vector3(midpoint.x, midpoint.y, maxf(distances.x, distances.y))
	_apply(amount)

func _apply(weight: float) -> void:
	amount = weight
	var yaw := angles.x - 17 * weight
	var pitch := lerpf(angles.y, 41, weight)
	camera.rotation_degrees = Vector3(-pitch, yaw, 0)
	var close := focus + Vector3.UP * 0.38 + camera.basis.z * 11.5
	camera.position = (camera.basis * overview).lerp(close, weight)
	canvas.queue_redraw()

func inspect(point: Vector3) -> void:
	if transition:
		transition.kill()
	var start := focus
	var initial := amount
	transition = camera.create_tween().set_trans(Tween.TRANS_SINE)
	var approach := func(t: float) -> void:
		focus = start.lerp(point, t) if initial > 0 else point
		_apply(lerpf(initial, 1.0, t))
	transition.tween_method(approach, 0.0, 1.0, 0.42)
	transition.tween_interval(0.36)
	transition.tween_method(_apply, 1.0, 0.0, 0.56)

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
