extends Control

# Both orientations use the same controls and the same game commands.
var title: Label
var camera: Button
var menu: Button
var status: Label
var score: Label
var orders: Label
var hint: Label
var journal: Label
var levels: Array[Button] = []
var shuffle: Button
var action: Button
var parent_ui: Control
var lower := 0.0
var space := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	parent_ui = get_parent()
	title = _label(39, parent_ui.PAPER, true)
	title.text = "COMBATENTES"
	camera = _button("Câmera")
	camera.toggle_mode = true
	camera.toggled.connect(func(active: bool) -> void:
		parent_ui.get_node("Board2D").follow_moves = active
		parent_ui.get_node("HUD/FollowMoves").set_pressed_no_signal(active)
		_camera_text()
	)
	menu = _button("Menu")
	menu.pressed.connect(parent_ui.leave)
	status = _label(30, parent_ui.GOLD, true)
	score = _label(26, parent_ui.PAPER, true)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	orders = _label(28, parent_ui.PAPER, true)
	hint = _label(25, parent_ui.MUTED)
	journal = _label(25, parent_ui.MUTED)
	for i in OpponentAI.LABELS.size():
		var option := _button(OpponentAI.LABELS[i])
		option.toggle_mode = true
		option.add_theme_stylebox_override("pressed", parent_ui.box(parent_ui.GOLD, parent_ui.GOLD))
		option.add_theme_stylebox_override("hover_pressed", parent_ui.box(parent_ui.GOLD, parent_ui.GOLD))
		option.add_theme_color_override("font_pressed_color", parent_ui.INK)
		option.add_theme_color_override("font_hover_pressed_color", parent_ui.INK)
		option.pressed.connect(parent_ui._set_level.bind(i))
		levels.append(option)
	shuffle = _button("Auto-posicionar")
	shuffle.pressed.connect(GameManager.shuffle_blue)
	action = _button("Iniciar partida", true)
	action.pressed.connect(parent_ui._action)

func _button(value: String, primary := false) -> Button:
	var item: Button = parent_ui.button(value, 0, primary)
	item.reparent(self, false)
	item.add_theme_font_size_override("font_size", 28)
	item.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return item

func _label(font_size: int, tint: Color, strong := false) -> Label:
	var item: Label = parent_ui.label("", 0, 0, 700, font_size, tint, strong)
	item.reparent(self, false)
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.clip_text = true
	return item

func _place(item: Control, x: float, y: float, w: float, h: float) -> void:
	item.position = Vector2(x, y)
	item.size = Vector2(w, h)

func arrange(stacked: bool, height: float) -> void:
	size = Vector2(760, height)
	_place(title, 12, 0, 300, 76)
	_place(menu, 322, 0, 176, 76)
	_place(camera, 508, 0, 240, 76)
	_place(status, 12, 78, 404, 56)
	_place(score, 416, 78, 332, 56)
	lower = 912 if stacked else 152
	space = height - lower
	refresh()

func _camera_text() -> void:
	camera.text = "Câmera ligada" if camera.button_pressed else "Câmera fixa"

func refresh() -> void:
	var setup := GameManager.phase == GameManager.Phase.SETUP
	var over := GameManager.phase == GameManager.Phase.GAME_OVER
	camera.set_pressed_no_signal(parent_ui.get_node("Board2D").follow_moves)
	_camera_text()
	status.text = parent_ui.status.text
	menu.visible = not GameManager.online
	menu.text = parent_ui.menu_button.text
	score.text = "AZUL %s   /   VERM. %s" % [parent_ui.blue.text.right(2), parent_ui.red.text.left(2)]
	orders.text = parent_ui.info.text
	hint.text = parent_ui.detail.text.replace("Clique", "Toque").replace("clique", "toque")
	if setup and GameManager.selected == GameManager.NONE:
		orders.text = "Organize suas tropas" if GameManager.online else "Dificuldade da IA"
		if not GameManager.online:
			hint.text = "Toque em duas peças azuis para trocar suas posições."
	var tall := space >= 476
	var buttons_y := lower + (155 if tall else 116)
	var button_width := 238.0
	_place(orders, 12, lower, 736, 44)
	_place(hint, 12, lower + 43, 736, 70)
	for i in levels.size():
		levels[i].visible = setup and not GameManager.online
		levels[i].set_pressed_no_signal(i == GameManager.ai.level)
		_place(levels[i], 12 + i * 249, buttons_y, button_width, 88)
	shuffle.visible = setup
	shuffle.disabled = parent_ui.shuffle.disabled
	action.visible = parent_ui.action.visible
	action.disabled = parent_ui.action.disabled
	action.text = parent_ui.action.text
	_place(shuffle, 12, buttons_y + 108, 356, 92)
	_place(action, 384, buttons_y + 108, 364, 92)
	journal.visible = not over and (not setup or tall)
	journal.text = parent_ui.log_text.text if setup else "Segure uma peça rival para marcar suspeitas.\n\n" + parent_ui.log_text.text
	var log_y := buttons_y + 216 if setup else lower + 125
	_place(journal, 12, log_y, 736, maxf(0, size.y - log_y))
