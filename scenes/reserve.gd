extends Control

var choices: Dictionary[int, Button] = {}
var hint := Label.new()
var edit := Button.new()
var save_button := Button.new()
var load_button := Button.new()
var pending: Button

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for kind in range(1, PieceData.COUNTS.size()):
		var piece := PieceData.new(kind)
		var button := Button.new()
		button.icon = PieceView.portrait(piece)
		button.expand_icon = true
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.tooltip_text = piece.name
		button.focus_mode = FOCUS_NONE
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		button.toggle_mode = true
		button.add_theme_color_override("font_color", Color("f4efde"))
		button.add_theme_color_override("font_pressed_color", Color("ffdb69"))
		button.add_theme_color_override("font_hover_pressed_color", Color("ffdb69"))
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var active: bool = state in ["pressed", "hover_pressed"]
			var style := StyleBoxFlat.new()
			style.bg_color = Color("493e23") if active else Color("20322f") if state == "hover" else Color("152322")
			style.border_color = Color("ffdb69") if active else Color("96805a") if state == "hover" else Color("405651")
			style.set_border_width_all(2 if active else 1)
			style.set_corner_radius_all(5)
			style.set_content_margin_all(4)
			button.add_theme_stylebox_override(state, style)
		button.pressed.connect(GameManager.choose.bind(kind))
		choices[kind] = button
		add_child(button)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color("f4efde"))
	add_child(hint)
	edit.pressed.connect(func() -> void:
		if GameManager.selected != GameManager.NONE:
			GameManager.remove_selected()
		else:
			GameManager.clear_setup()
	)
	preload("res://scenes/ui_art.gd").button(edit)
	add_child(edit)
	for button in [save_button, load_button]:
		preload("res://scenes/ui_art.gd").button(button)
		button.pressed.connect(_formation_pressed.bind(button))
		add_child(button)
	save_button.tooltip_text = "Salve as 40 peças depois de liberar uma saída."
	load_button.tooltip_text = "Use a formação salva neste dispositivo."

func _formation_pressed(button: Button) -> void:
	if pending != null and pending != button:
		refresh()
		return
	var saving := button == save_button
	var replaces := GameManager.formation.exists() if saving else GameManager.reserve.size() < 40
	if replaces and pending != button:
		pending = button
		hint.text = "Substituir a formação salva?" if saving else "Substituir as peças no tabuleiro?"
		button.text = "Confirmar"
		var cancel := load_button if saving else save_button
		cancel.text = "Cancelar"
		cancel.disabled = false
		return
	refresh()
	if saving:
		GameManager.save_formation()
	else:
		GameManager.load_formation()

func arrange(width: float, cards_height: float, instructions_y: float, row_height: float) -> void:
	var mobile := width > 500
	var buttons_y := instructions_y + row_height + 8
	var button_height := 66 if mobile else 46
	size = Vector2(width, buttons_y + button_height)
	for button in [save_button, load_button]:
		button.add_theme_font_size_override("font_size", 25 if mobile else 16)
		button.position = Vector2(0 if button == save_button else width / 2 + 5, buttons_y)
		button.size = Vector2(width / 2 - 5, button_height)
	var gap := 4.0
	var cell := Vector2((width - gap * 2) / 3, (cards_height - gap * 3) / 4)
	for kind in choices:
		var item := choices[kind]
		item.add_theme_font_size_override("font_size", 22 if width > 500 else 14)
		item.position = Vector2((kind - 1) % 3, floori((kind - 1) / 3.0)) * (cell + Vector2.ONE * gap)
		item.size = cell
	hint.add_theme_font_size_override("font_size", 23 if width > 500 else 16)
	hint.position = Vector2(0, instructions_y)
	hint.size = Vector2(width * 0.71, row_height)
	edit.position = Vector2(width * 0.73, instructions_y)
	edit.add_theme_font_size_override("font_size", 23 if width > 500 else 16)
	edit.size = Vector2(width * 0.27, row_height)

func refresh() -> void:
	var game := GameManager
	pending = null
	save_button.text = "Salvar formação"
	load_button.text = "Carregar formação"
	save_button.disabled = not game.can_save_formation()
	load_button.disabled = not game.can_edit() or not game.formation.exists()
	for kind in choices:
		var item := choices[kind]
		var count := game.remaining(kind)
		var title: String = "Armeiro" if kind == PieceData.PieceType.MINER else PieceData.NAMES[kind]
		item.text = "%s ×%d" % [title, count]
		item.disabled = not game.can_edit() or count == 0
		item.modulate.a = 0.45 if item.disabled else 1.0
		item.set_pressed_no_signal(game.placing == kind)
	edit.text = "Retirar" if game.selected != game.NONE else "Limpar"
	edit.disabled = not game.can_edit() or game.reserve.size() == 40
	if game.ready_self:
		hint.text = "Formação confirmada. Aguardando o adversário."
	elif game.selected != game.NONE:
		hint.text = "%s · Escolha uma casa para mover ou trocar." % game.board.grid[game.selected].name
	elif game.placing:
		hint.text = "%s · Escolha uma casa destacada." % PieceData.NAMES[game.placing]
	elif game.reserve.is_empty():
		hint.text = "Selecione uma peça para trocar ou retirar." if game.board.can_move(game.BLUE) else "Coloque uma peça móvel na frente de uma saída."
	else:
		hint.text = "Escolha uma peça e depois uma casa nas suas quatro fileiras."
