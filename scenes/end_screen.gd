extends ColorRect

const VICTORY := preload("res://assets/tela_vitoria.jpeg")
const DEFEAT := preload("res://assets/tela_derrota.jpeg")
const GOLD := Color("#eac378")
var entrance: Tween

func _ready() -> void:
	$Replay.pressed.connect(_replay)
	$Menu.pressed.connect(GameManager.reset)

func _replay() -> void:
	GameManager.reset()
	GameManager.start()

func present(won: bool, captured: bool, ply: int, difficulty: String) -> void:
	$Art.texture = VICTORY if won else DEFEAT
	$Blocked.visible = not won and not captured
	var reason := "Você capturou a bandeira." if won else "Sua bandeira foi capturada."
	if not captured:
		reason = "O adversário ficou sem movimentos." if won else "Você ficou sem movimentos."
	$Summary.text = "%s     •     Turno %02d     •     IA %s" % [reason, ceili(ply / 2.0), difficulty]
	$Summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if won else HORIZONTAL_ALIGNMENT_CENTER
	# The defeat illustration already contains both button faces.
	_configure($Replay, Rect2(760, 732, 224, 56) if won else Rect2(364, 592, 262, 77), won, true)
	_configure($Menu, Rect2(1000, 732, 248, 56) if won else Rect2(652, 592, 262, 77), won, false)
	show()
	modulate.a = 0.0
	if entrance:
		entrance.kill()
	entrance = create_tween()
	entrance.tween_property(self, "modulate:a", 1.0, 0.35)

func _configure(button: Button, area: Rect2, won: bool, primary: bool) -> void:
	button.position = area.position
	button.size = area.size
	button.add_theme_font_size_override("font_size", 18)
	var ink := Color("#142220") if primary else GOLD
	var fill := GOLD if primary else Color("#243631")
	for state in ["normal", "pressed", "hover", "focus"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		style.set_border_width_all(2)
		style.border_color = GOLD if won or state != "normal" else Color.TRANSPARENT
		style.bg_color = fill if won else Color.TRANSPARENT
		if state == "hover" or state == "pressed":
			style.bg_color = fill.lightened(0.2) if won else Color("#38ffdb8a")
		if state == "focus":
			style.bg_color = Color.TRANSPARENT
			style.border_color = Color.WHITE
		button.add_theme_stylebox_override(state, style)
		var key: String = "font_color" if state == "normal" else "font_" + state + "_color"
		button.add_theme_color_override(key, ink if won else Color.TRANSPARENT)
