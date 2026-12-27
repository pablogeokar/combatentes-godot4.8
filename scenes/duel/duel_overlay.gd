extends ColorRect

signal duel_finished(result: Dictionary)

const ARENA := preload("res://assets/models/arena.glb")
const Fighter := preload("res://scenes/duel/fighter.gd")
const Impact := preload("res://scenes/duel/impact.gd")
const P := PieceData.PieceType
# Pose times shared by the camera, fighters and effects.
const CLOSE_UP := 0.55
const WINDUP_END := 0.65
const IMPACT := 0.79
const ADVANCE := 1.46
const END := 2.28

@onready var board := $"../Board2D"
var fighters: Array[Fighter] = []
var tags: Array[Label] = []
var arena: Node3D
var effect: Impact
var timeline: Tween
var outcome: Dictionary
var start: Transform3D
var center: Vector3
var side: Vector3
var blockers: Array[MeshInstance3D] = []
var follow: bool
var struck := false
var burst_shots := 0
var vignette := ShaderMaterial.new()

func fit_screen(area: Rect2, compact: bool) -> void:
	position = -get_parent().global_position
	size = get_viewport_rect().size
	var font_size := clampi(int(area.size.x / 32), 13, 34 if compact else 28)
	$Caption.add_theme_font_size_override("font_size",font_size)
	$Caption.size = Vector2(area.size.x, font_size * 2.8)
	$Caption.position = area.position - position + Vector2(0,area.size.y - font_size * 3.3)

	for tag in tags:
		_size_tag(tag)
	vignette.set_shader_parameter("caption_y",$Caption.get_rect().get_center().y / size.y)
	vignette.set_shader_parameter("caption_height",$Caption.size.y / size.y)

func _ready() -> void:
	vignette.shader = preload("res://scenes/duel/focus.gdshader")
	material = vignette
	GameManager.duel_started.connect(play)
	duel_finished.connect(GameManager.duel_finished)
	GameManager.changed.connect(_cancel_if_stale)

func play(attacker: PieceData, defender: PieceData, result: Dictionary) -> void:
	outcome = result
	struck = false
	burst_shots = 0
	follow = board.follow_moves
	start = board.camera.transform
	board.rig.stop()
	board.queue_redraw()
	var a: MeshInstance3D = board.views[GameManager.selected]
	var b: MeshInstance3D = board.views[GameManager.target]
	var axis := a.position.direction_to(b.position)
	center = (a.position + b.position) * 0.5 + Vector3.UP * 0.39
	arena = ARENA.instantiate()
	board.units.add_child(arena)
	arena.position = (a.position + b.position) * 0.5
	arena.basis = Basis(axis, Vector3.UP, axis.cross(Vector3.UP))
	side = axis.cross(Vector3.UP)
	if side.dot(start.basis.z) < 0:
		side = -side
	for view: MeshInstance3D in board.views.values():
		var delta := view.position - center
		if delta.dot(side) > 0.5 and delta.dot(side) < 3 and absf(delta.dot(axis)) < 1.6:
			blockers.append(view)
	fighters.append(Fighter.new(a,attacker,board.models.castings[attacker.special_type],axis,result.winner != attacker))
	fighters.append(Fighter.new(b,defender,board.models.castings[defender.special_type],-axis,result.winner != defender))
	for fighter in fighters:
		fighter.victory_turn = fighter.direction.signed_angle_to(side, Vector3.UP) * 0.86
		fighter.incoming = defender.special_type if fighter == fighters[0] else attacker.special_type
		fighter.attacking = (not fighter.lost or result.tie) and not result.flag_captured
		tags.append(_rank_tag(fighter.piece))
	var blast: bool = defender.special_type == P.BOMB and not result.bomb_disarmed
	var point := center if result.tie else (b.position if result.winner == attacker else a.position) + Vector3.UP * 0.51
	if blast:
		point = b.position + Vector3.UP * 0.42
	effect = Impact.new()
	board.units.add_child(effect)
	effect.setup(point,blast,Color("52ffce") if result.bomb_disarmed else Color("ffb342"))
	if not result.flag_captured and defender.special_type != P.BOMB:
		for fighter in fighters:
			if fighter.attacking:
				effect.weapon(fighter, fighter.origin + fighter.direction * 0.96, IMPACT)
	$Caption.hide()
	vignette.set_shader_parameter("show_result", false)
	show()
	_frame(0.0)
	timeline = create_tween()
	# Briefly frame both ranks, then play the strike and recovery at normal speed.
	timeline.tween_method(_frame, 0.0, CLOSE_UP, CLOSE_UP)
	timeline.tween_method(_frame, CLOSE_UP, WINDUP_END, 0.30)
	timeline.tween_method(_frame, WINDUP_END, END, END - WINDUP_END)
	timeline.tween_callback(_finish)

func _frame(t: float) -> void:
	# Lower the ornament before the victor crosses the center.
	var lift := smoothstep(0.09,0.45,t) * (1.0 - smoothstep(1.24,ADVANCE,t))
	arena.position.y = -0.11 * (1.0 - lift)
	arena.visible = lift > 0.01
	if t >= IMPACT and not struck:
		struck = true
		if outcome.bomb_disarmed:
			$Disarm.play()
		elif fighters[1].piece.special_type == P.BOMB:
			$Explosion.play()
		elif not outcome.flag_captured:
			var lead: PieceData = fighters[0].piece if outcome.tie else outcome.winner
			if lead.special_type in [P.SPY, P.MINER, P.LIEUTENANT, P.MARSHAL]:
				$Clash.play()
			else:
				$Shot.play()
				if lead.special_type == P.SERGEANT:
					burst_shots = 1
		$Caption.text = outcome.message
		$Caption.modulate = Color("ffda85")
		$Caption.show()
		vignette.set_shader_parameter("show_result", true)
	if burst_shots in [1,2] and t >= IMPACT + burst_shots * Fighter.BURST:
		if t < IMPACT + (burst_shots + 1) * Fighter.BURST:
			$Shot.play()
		burst_shots += 1
	for fighter in fighters:
		fighter.pose(t,IMPACT,outcome.flag_captured,outcome.bomb_disarmed)
	var survivor := fighters[0]
	if not survivor.lost:
		survivor.view.position = survivor.view.position.lerp(fighters[1].origin,smoothstep(ADVANCE,1.95,t))
	effect.sample(t - IMPACT)
	for fighter in fighters:
		if fighter.cheer > 0.0:
			effect.light.position = fighter.view.position + side * 0.82 + Vector3.UP * 1.16
			effect.light.light_color = Color("ffebbf")
			effect.light.light_energy = 1.25 * fighter.cheer
	if follow:
		_camera(t)
	_position_tags(t)

func _rank_tag(piece: PieceData) -> Label:
	var tag := Label.new()
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("143961") if piece.team == GameManager.BLUE else Color("812b24")
	plate.border_color = Color("efcb83")
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(8)
	plate.shadow_size = 4
	plate.shadow_color = Color(0,0,0,0.6)
	plate.content_margin_left = 12
	plate.content_margin_right = 12
	plate.content_margin_top = 4
	plate.content_margin_bottom = 4
	tag.add_theme_stylebox_override("normal",plate)
	tag.text = "%s · %s" % [piece.badge, piece.name]
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tag)
	_size_tag(tag)
	return tag

func _size_tag(tag: Label) -> void:
	var scale_factor := get_viewport().get_final_transform().get_scale().x
	tag.add_theme_font_size_override("font_size",clampi(roundi(16 / scale_factor),22,48))
	tag.reset_size()

func _position_tags(t: float) -> void:
	# Project into the board's scaled viewport, below the match toolbar.
	var bounds: Rect2 = board.get_global_rect()
	bounds.position -= global_position
	var area := bounds.grow(-6)
	var camera: Camera3D = board.camera
	for i in fighters.size():
		var fighter := fighters[i]
		var tag := tags[i]
		var top := fighter.view.get_aabb().end.y * fighter.view.scale.y
		var point := camera.unproject_position(fighter.view.position + Vector3.UP * top)
		var head := bounds.position + point / Vector2(board.stage.size) * bounds.size
		var pos := head - Vector2(tag.size.x / 2, tag.size.y + 20)
		tag.position = pos.clamp(area.position,area.end - tag.size).round()
		tag.modulate.a = 1.0 - smoothstep(IMPACT + 0.44, IMPACT + 0.72, t)
		tag.visible = tag.modulate.a > 0
	# At shallow separation, share the available space around the midpoint.
	var left := tags[0]
	var right := tags[1]
	if not left.visible or not right.visible or not left.get_rect().grow(5).intersects(right.get_rect()):
		return
	if left.get_rect().get_center().x > right.get_rect().get_center().x:
		left = tags[1]
		right = tags[0]
	var split := clampf((left.get_rect().end.x + right.position.x) / 2,
		area.position.x + left.size.x + 5, area.end.x - right.size.x - 5)
	left.position.x = split - left.size.x - 5
	right.position.x = split + 5

func _camera(t: float) -> void:
	var returning := t > 1.83
	var weight := 1.0 - smoothstep(1.83,END,t) if returning else smoothstep(0,CLOSE_UP,t)
	vignette.set_shader_parameter("focus", weight)
	var camera: Camera3D = board.camera
	var rig = board.rig
	var wide := start
	if returning:
		var basis := Basis.from_euler(Vector3(-rig.angles.y,rig.angles.x,0) * PI/180)
		wide = Transform3D(basis,basis * rig.overview)
	# Interpolate the look point and distance, so both bases stay in frame throughout the orbit.
	var aim := center.lerp(fighters[1].origin + Vector3.UP*0.39,0.85*smoothstep(1.39,1.94,t) if not outcome.tie else 0.0)
	var direction := side.rotated(Vector3.UP,lerpf(-0.2,0.21,t/END)) + Vector3.UP * 0.45
	var rotation := wide.basis.slerp(Basis.looking_at(-direction),weight)
	var distance := (wide.origin - aim).dot(wide.basis.z)
	var focus := wide.origin - wide.basis.z * distance
	var close := maxf(4.35,6.0 * minf(1.0,board.size.y / board.size.x))
	var reach := exp(lerpf(log(maxf(1,distance)),log(close),weight))
	var shake := sin(105*t) * (1.0-smoothstep(IMPACT,IMPACT+0.25,t)) if t >= IMPACT else 0.0
	var offset := rotation.y * shake * (0.055 if effect.blast else 0.013)
	camera.transform = Transform3D(rotation,focus.lerp(aim,weight) + rotation.z * reach + offset)
	for view in blockers:
		view.position.y = -1.2 * smoothstep(0.4,0.94,weight)

func _cancel_if_stale() -> void:
	if visible and (GameManager.phase != GameManager.Phase.DUEL or not is_same(GameManager.pending,outcome)):
		timeline.kill()
		for audio in [$Shot, $Clash, $Disarm, $Explosion]:
			audio.stop()
		_cleanup()

func _cleanup() -> void:
	hide()
	for fighter in fighters:
		if fighter.smoke:
			fighter.smoke.queue_free()
		fighter.ring.queue_free()
		fighter.view.material_override = null
	for view in blockers:
		view.position.y = 0.0
	blockers.clear()
	fighters.clear()
	for tag in tags:
		tag.queue_free()
	tags.clear()
	arena.queue_free()
	effect.queue_free()
	board.rig.stop()
	board.queue_redraw()

func _finish() -> void:
	_cleanup()
	duel_finished.emit(outcome)
