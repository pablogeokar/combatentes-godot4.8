extends ColorRect

signal duel_finished(result: Dictionary)

const Fighter := preload("res://scenes/duel/fighter.gd")
const Impact := preload("res://scenes/duel/impact.gd")
const P := PieceData.PieceType
const IMPACT := 0.79
const END := 2.28

@onready var board := $"../Board2D"
var fighters: Array[Fighter] = []
var effect: Impact
var timeline: Tween
var outcome: Dictionary
var start: Transform3D
var center: Vector3
var side: Vector3
var blockers: Array[MeshInstance3D] = []
var follow: bool
var struck := false
var vignette := ShaderMaterial.new()

func fit_screen(area: Rect2, compact: bool) -> void:
	position = -get_parent().global_position
	size = get_viewport_rect().size
	var font_size := clampi(int(area.size.x / 32), 13, 34 if compact else 28)
	$Caption.add_theme_font_size_override("font_size",font_size)
	$Caption.size = Vector2(area.size.x, font_size * 2.8)
	$Caption.position = area.position - position + Vector2(0,area.size.y - font_size * 3.3)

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
	follow = board.follow_moves
	start = board.camera.transform
	board.rig.stop()
	board.queue_redraw()
	var a: MeshInstance3D = board.views[GameManager.selected]
	var b: MeshInstance3D = board.views[GameManager.target]
	var axis := a.position.direction_to(b.position)
	center = (a.position + b.position) * 0.5 + Vector3.UP * 0.39
	side = axis.cross(Vector3.UP)
	if side.dot(start.basis.z) < 0:
		side = -side
	for view: MeshInstance3D in board.views.values():
		var delta := view.position - center
		if delta.dot(side) > 0.5 and delta.dot(side) < 3 and absf(delta.dot(axis)) < 1.6:
			blockers.append(view)
	fighters.append(Fighter.new(a,attacker,board.models.castings[attacker.special_type],axis,result.winner != attacker))
	fighters.append(Fighter.new(b,defender,board.models.castings[defender.special_type],-axis,result.winner != defender))
	var blast: bool = defender.special_type == P.BOMB and not result.bomb_disarmed
	var point := center if result.tie else (b.position if result.winner == attacker else a.position) + Vector3.UP * 0.51
	if blast:
		point = b.position + Vector3.UP * 0.42
	effect = Impact.new()
	board.units.add_child(effect)
	effect.setup(point,blast,Color("52ffce") if result.bomb_disarmed else Color("ffb342"))
	if not result.flag_captured and defender.special_type != P.BOMB:
		for fighter in fighters:
			if not fighter.lost or result.tie:
				effect.weapon(fighter.piece.special_type,fighter.origin,fighter.origin + fighter.direction * 0.96)
	var first := "AZUL" if attacker.team == GameManager.BLUE else "VERMELHO"
	var second := "VERMELHO" if attacker.team == GameManager.BLUE else "AZUL"
	$Caption.text = "%s · %s   →   %s · %s" % [first, attacker.name, second, defender.name]
	$Caption.modulate = Color.WHITE
	show()
	_frame(0.0)
	timeline = create_tween()
	timeline.tween_method(_frame,0.0,END,END)
	timeline.tween_callback(_finish)

func _frame(t: float) -> void:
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
		$Caption.text = outcome.message
		$Caption.modulate = Color("ffda85")
	for fighter in fighters:
		fighter.pose(t,IMPACT,outcome.flag_captured,outcome.bomb_disarmed)
	var survivor := fighters[0]
	if not survivor.lost:
		survivor.view.position = survivor.view.position.lerp(fighters[1].origin,smoothstep(1.46,1.95,t))
	effect.sample(t - IMPACT)
	if follow:
		_camera(t)

func _camera(t: float) -> void:
	var returning := t > 1.65
	var weight := 1.0 - smoothstep(1.65,END,t) if returning else smoothstep(0,0.55,t)
	vignette.set_shader_parameter("focus", weight)
	var camera: Camera3D = board.camera
	var rig = board.rig
	var wide := start
	if returning:
		var basis := Basis.from_euler(Vector3(-rig.angles.y,rig.angles.x,0) * PI/180)
		wide = Transform3D(basis,basis * rig.overview)
	# Interpolate the look point and distance, so both bases stay in frame throughout the orbit.
	var aim := center.lerp(fighters[1].origin + Vector3.UP*0.39,0.65*smoothstep(1.45,1.92,t) if not outcome.tie else 0.0)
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
		fighter.ring.queue_free()
		fighter.view.material_override = null
	for view in blockers:
		view.position.y = 0.0
	blockers.clear()
	fighters.clear()
	effect.queue_free()
	board.rig.stop()
	board.queue_redraw()

func _finish() -> void:
	_cleanup()
	duel_finished.emit(outcome)
