extends ColorRect

const VICTORY := preload("res://assets/tela_vitoria.jpeg")
const DEFEAT := preload("res://assets/tela_derrota.jpeg")
const GOLD := Color("#eac378")
var entrance: Tween
var safe_rect := Rect2(0, 0, 1280, 800)
var small := false
var portrait_mode := false
var won := false
var online := false

func fit_screen(area: Rect2, compact: bool, stacked: bool) -> void:
	position = -get_parent().global_position
	size = get_viewport_rect().size
	safe_rect = Rect2(area.position - position, area.size)
	small = compact
	portrait_mode = stacked
	if visible:
		_arrange()

func _ready() -> void:
	$Replay.pressed.connect(_replay)
	$Menu.pressed.connect(_menu)

func _menu() -> void:
	if GameManager.online:
		GameManager.exit_to_menu()
	else:
		GameManager.reset()
func _replay() -> void:
	GameManager.reset()
	GameManager.start()

func present(victory: bool, captured: bool, ply: int, difficulty: String, summary := "") -> void:
	won = victory
	online = summary != ""
	$Blocked.visible = not won and not captured and (not online or GameManager.end_reason == "no_moves")
	var reason := "Você capturou a bandeira." if won else "Sua bandeira foi capturada."
	if not captured:
		reason = "O adversário ficou sem movimentos." if won else "Você ficou sem movimentos."
	$Summary.text = summary if online else "%s     •     Turno %02d     •     IA %s" % [reason, ceili(ply / 2.0), difficulty]
	$Menu.text = "VOLTAR AO MENU" if online else "MENU PRINCIPAL"
	_arrange()
	$Replay.visible = not online
	show()
	modulate.a = 0.0
	if entrance:
		entrance.kill()
	entrance = create_tween()
	entrance.tween_property(self, "modulate:a", 1.0, 0.35)

func _arrange() -> void:
	$Art.texture = VICTORY if won else DEFEAT
	$Art.size = Vector2(1280, 720)
	if (small or online) and not won:
		# Leave out the illustration's printed controls on touch screens.
		var crop := AtlasTexture.new()
		crop.atlas = DEFEAT
		crop.region = Rect2(0, 0, 1344, 600)
		$Art.texture = crop
		$Art.size.y = 720.0 * 600 / 756
	var factor := 1.0
	var footer := 80.0
	if small:
		footer = 380 if portrait_mode else 150
		factor = minf(safe_rect.size.x / 1280, safe_rect.size.y / (720 + footer))
	var image_height: float = $Art.size.y
	var start := safe_rect.get_center() - Vector2(640, (image_height + footer) / 2) * factor
	$Art.position = start
	$Art.scale = Vector2.ONE * factor
	$Blocked.position = start + Vector2(478, 194) * factor
	$Blocked.scale = $Art.scale
	$Summary.scale = $Art.scale
	$Summary.position = start + Vector2(32, image_height) * factor
	$Summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if small or not won else HORIZONTAL_ALIGNMENT_LEFT
	$Summary.add_theme_font_size_override("font_size", (43 if portrait_mode else 30) if small else 21)
	$Summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	$Summary.size = Vector2(1216 if small or not won else 710, (180 if portrait_mode else 60) if small else 80)
	var replay := Rect2(760, 732, 224, 56) if won else Rect2(364, 592, 262, 77)
	var menu := Rect2(1000, 732, 248, 56) if won else Rect2(652, 592, 262, 77)
	if small:
		var y := image_height + (194 if portrait_mode else 66)
		var h := 155 if portrait_mode else 82
		replay = Rect2(32, y, 590, h)
		menu = Rect2(658, y, 590, h)
	if online and not small:
		menu = Rect2(948, image_height + 12, 300, 56)
	elif online:
		menu.position.x = (1280 - menu.size.x) / 2
	for button: Button in [$Replay, $Menu]:
		var area := replay if button == $Replay else menu
		button.scale = $Art.scale
		area.position = start + area.position * factor
		_configure(button, area, won or small or online, button == $Replay)
		if small:
			button.add_theme_font_size_override("font_size", 46 if portrait_mode else 32)

func _configure(button: Button, area: Rect2, use_art: bool, primary: bool) -> void:
	button.position = area.position
	button.add_theme_font_size_override("font_size", 18)
	button.size = area.size
	if use_art:
		preload("res://scenes/ui_art.gd").button(button, primary)
		return
	button.add_theme_constant_override("outline_size", 0)
	# On desktop defeat the labels are part of the supplied illustration.
	for state in ["normal", "pressed", "hover", "hover_pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		style.set_border_width_all(2)
		style.border_color = GOLD if state != "normal" else Color.TRANSPARENT
		style.bg_color = Color.TRANSPARENT
		if state == "hover" or state == "pressed":
			style.bg_color = Color("#38ffdb8a")
		if state == "focus":
			style.bg_color = Color.TRANSPARENT
			style.border_color = Color.WHITE
		button.add_theme_stylebox_override(state, style)
		var key: String = "font_color" if state == "normal" else "font_" + state + "_color"
		button.add_theme_color_override(key, Color.TRANSPARENT)
