extends Node3D
# Poeira levantada e marcas de arrasto deixadas pela peça que desliza no tabuleiro.
# Uso: begin(início) → follow(posição) a cada quadro → finish(). As marcas somem sozinhas.
const MARK := preload("res://scenes/board/three_d/drag_mark.gdshader")
const MARK_WIDTH := 0.56
const MARK_OPACITY := 0.75
const MARK_HOLD := 2.5
const MARK_FADE := 3.0
# Pouco acima do tampo das casas para não brigar com o depth.
const FLOOR := Vector3.UP * 0.004

var dust := CPUParticles3D.new()
var mark: MeshInstance3D
var plane: PlaneMesh
var paint: ShaderMaterial
var origin := Vector3.ZERO
var count := 0

func _ready() -> void:
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 0.3
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.vertex_color_use_as_albedo = true
	look.albedo_texture = soft
	look.disable_receive_shadows = true
	puff.material = look
	dust.mesh = puff
	dust.amount = 72
	dust.lifetime = 1.1
	dust.emitting = false
	dust.local_coords = false
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = 0.3
	dust.emission_ring_inner_radius = 0.18
	dust.emission_ring_height = 0.02
	dust.direction = Vector3.UP
	dust.spread = 75.0
	dust.initial_velocity_min = 0.15
	dust.initial_velocity_max = 0.45
	dust.gravity = Vector3(0, 0.06, 0)
	dust.damping_min = 0.8
	dust.damping_max = 1.6
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.4
	dust.scale_amount_curve = Curve.new()
	dust.scale_amount_curve.add_point(Vector2(0, 0.5))
	dust.scale_amount_curve.add_point(Vector2(1, 1.6))
	var fade := Gradient.new()
	fade.set_color(0, Color(0.5, 0.41, 0.31, 0.0))
	fade.set_color(1, Color(0.5, 0.41, 0.31, 0.0))
	fade.add_point(0.15, Color(0.52, 0.42, 0.31, 0.62))
	fade.add_point(0.6, Color(0.55, 0.47, 0.38, 0.3))
	dust.color_ramp = fade
	add_child(dust)

func begin(start: Vector3) -> void:
	finish()
	origin = start
	count += 1
	plane = PlaneMesh.new()
	paint = ShaderMaterial.new()
	paint.shader = MARK
	paint.set_shader_parameter("seed", float(count) * 3.7)
	paint.set_shader_parameter("opacity", 0.0)
	plane.material = paint
	mark = MeshInstance3D.new()
	mark.mesh = plane
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.visible = false
	add_child(mark)
	dust.position = start + FLOOR
	# A skipped slide must not render an uninitialized particle at the origin.
	dust.hide()

# "moving" diz se a peça está de fato andando (fora das rampas de câmera).
func follow(point: Vector3, moving: bool) -> void:
	if not mark:
		return
	var ground := Vector3(point.x, 0, point.z)
	dust.position = ground + FLOOR
	if moving and not dust.visible:
		dust.restart()
		dust.show()
	dust.emitting = moving
	var path := ground - Vector3(origin.x, 0, origin.z)
	var span := path.length()
	if span < 0.05:
		return
	# A faixa começa um pouco atrás da base e termina sob a peça.
	var tail := Vector3(origin.x, 0, origin.z) - path / span * 0.18
	var length := span + 0.18
	plane.size = Vector2(MARK_WIDTH, length)
	paint.set_shader_parameter("trail_length", length)
	paint.set_shader_parameter("opacity", MARK_OPACITY * clampf(span / 0.6, 0.0, 1.0))
	mark.transform = Transform3D(Basis.looking_at(path / span, Vector3.UP), (tail + ground) / 2 + FLOOR)
	mark.visible = true

func finish() -> void:
	dust.emitting = false
	if not mark:
		return
	var done := mark
	var fading := paint
	mark = null
	paint = null
	plane = null
	var start: float = fading.get_shader_parameter("opacity")
	var tween := done.create_tween()
	tween.tween_interval(MARK_HOLD)
	tween.tween_method(func(value: float) -> void: fading.set_shader_parameter("opacity", value), start, 0.0, MARK_FADE)
	tween.tween_callback(done.queue_free)
