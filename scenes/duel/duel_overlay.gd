extends ColorRect

signal duel_finished(result: Dictionary)

func _ready() -> void:
	GameManager.duel_started.connect(play)
	duel_finished.connect(GameManager.duel_finished)

func play(attacker: PieceData, defender: PieceData, result: Dictionary) -> void:
	show()
	var blue: PieceView = $Arena/Blue
	var red: PieceView = $Arena/Red
	# Render large numerals at the duel resolution.
	for view: PieceView in [blue, red]:
		var badge := view.get_node("Badge") as Label
		badge.add_theme_font_size_override("font_size", 60)
		badge.scale = Vector2.ONE / 4.0
		badge.size = Vector2(92, 84)
	var first := attacker.team == PieceData.Team.BLUE
	blue.setup(attacker if first else defender, true)
	red.setup(defender if first else attacker)
	blue.scale = Vector2.ONE * 4
	red.scale = blue.scale
	blue.position = Vector2(202, 282)
	red.position = Vector2(854, 282)
	$Arena/Names.text = "%s    %s    %s" % [blue.data.name, "→" if first else "←", red.data.name]
	$Arena/Result.text = ""
	red.flip_reveal(true)
	var tween := create_tween()
	tween.tween_interval(0.4)
	tween.tween_property(blue, "position:x", 401.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(red, "position:x", 655.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		if result.bomb_disarmed:
			$Disarm.play()
		elif defender.special_type == PieceData.PieceType.BOMB:
			$Explosion.play()
		else:
			$Shot.play()
		$Arena/Sparks.restart()
		$Flash.color.a = 0.68
		$Arena/Result.text = result.message
	)
	tween.tween_property($Flash, "color:a", 0.0, 0.18)
	tween.parallel().tween_property(blue, "position:x", 202.0, 0.24)
	tween.parallel().tween_property(red, "position:x", 854.0, 0.24)
	tween.parallel().tween_method(_shake, 1.0, 0.0, 0.24)
	tween.tween_interval(1.1)
	await tween.finished
	hide()
	duel_finished.emit(result)

func _shake(power: float) -> void:
	$Arena.position = Vector2(80, 85) + Vector2(randf_range(-9, 9), randf_range(-7, 7)) * power
