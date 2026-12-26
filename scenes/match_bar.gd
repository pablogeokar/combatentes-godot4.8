extends Panel

const Art := preload("res://scenes/ui_art.gd")
var host: Control
var logo: TextureRect
var turn: Label
var blue: Label
var red: Label
var follow: Button
var journal: Button
var fullscreen: Button
var exit: Button
var drawer: Panel
var notes: Label
var scroll := ScrollContainer.new()
var max_height := 0.0

func _ready() -> void:
	host = get_parent()
	var background := StyleBoxFlat.new()
	background.bg_color = Color("18211f")
	background.border_color = Color("786747")
	background.border_width_bottom = 2
	add_theme_stylebox_override("panel", background)
	logo = Art.wordmark(self, Rect2())
	turn = _label(host.GOLD)
	blue = _label(Color("8fc8ff"))
	red = _label(Color("ff9d92"))
	follow = _button("Câmera", true)
	follow.tooltip_text = "Aproximar ao selecionar e acompanhar jogadas"
	follow.toggled.connect(func(active: bool) -> void:
		host.get_node("Board2D").follow_moves = active
		host.get_node("HUD/FollowMoves").set_pressed_no_signal(active)
	)
	journal = _button("Diário", true)
	journal.toggled.connect(func(open: bool) -> void: drawer.visible = open)
	fullscreen = _button("Tela cheia")
	fullscreen.pressed.connect(host._toggle_screen)
	exit = _button("Sair")
	exit.pressed.connect(host._action)
	drawer = Panel.new()
	add_child(drawer)
	drawer.add_theme_stylebox_override("panel", host.box(Color("192321fc"), host.GOLD))
	notes = Label.new()
	drawer.add_child(scroll)
	scroll.position = Vector2(18, 14)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(notes)
	notes.size_flags_horizontal = SIZE_EXPAND_FILL
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notes.add_theme_color_override("font_color", host.PAPER)
	notes.mouse_filter = MOUSE_FILTER_IGNORE
	drawer.hide()

func _label(color: Color) -> Label:
	var item := Label.new()
	add_child(item)
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.add_theme_font_override("font", host.bold)
	item.add_theme_color_override("font_color", color)
	item.clip_text = true
	return item

func _button(caption: String, toggle := false) -> Button:
	var item := Button.new()
	item.text = caption
	item.toggle_mode = toggle
	Art.button(item, false, toggle)
	add_child(item)
	return item

func _place(item: Control, x: float, y: float, w: float, h: float, font: int) -> void:
	item.add_theme_font_size_override("font_size", font)
	item.position = Vector2(x, y)
	item.size = Vector2(w, h)

func arrange(area: Rect2, compact: bool, portrait: bool) -> float:
	var narrow := compact or area.size.x < 1280
	var width := 720.0 if portrait else 1060.0 if narrow else area.size.x
	var height := 148.0 if portrait else 72.0 if narrow else 62.0
	scale = Vector2.ONE * (area.size.x / width)
	position = area.position
	size = Vector2(width, height)
	logo.visible = not narrow
	logo.position = Vector2(18, 11)
	logo.size = Vector2(185, 39)
	var left := 0.0 if narrow else 216.0
	var right := 10.0 if portrait else width - (466.0 if narrow else 508.0)
	var center := (left + (width if portrait else right)) / 2
	var top := 73.0 if portrait else 0.0
	var row := 70.0 if portrait else height
	var font := 24 if portrait else 17 if narrow else 18
	_place(turn, center - 146, 0, 292, row, font)
	_place(blue, left, 0, center - left - 134, row, font)
	_place(red, center + 134, 0, center - left - 134, row, font)
	var gap := 8.0
	var unit := (width - right - 12 - gap * 3) / 4.0
	for item: Button in [follow, journal, fullscreen, exit]:
		var w := unit
		if item == fullscreen:
			w += 20
		elif item == journal or item == exit:
			w -= 10
		_place(item, right, top + 10, w, row - 20, 23 if portrait else 16)
		right += w + gap
	drawer.position = Vector2(width - 476, height + 6)
	max_height = area.size.y / scale.y - height - 44
	notes.size.x = 410
	notes.add_theme_font_size_override("font_size", 21 if portrait else 16)
	update_notes()
	return height * scale.y

func update_notes() -> void:
	notes.text = "%s\n%s\n\n%s\n%s\n\nArraste para girar e inclinar. Para restaurar, pressione R ou toque duas vezes na margem.\nSegure ou clique com o botão direito em um rival para marcar suspeitas." % [
		host.info.text, host.detail.text, host.heading.text, host.log_text.text]
	scroll.size = Vector2(428, minf(max_height, notes.get_minimum_size().y))
	drawer.size = Vector2(464, scroll.size.y + 28)

func refresh(counts: Array) -> void:
	turn.text = host.status.text.replace("Vez do adversário", "Vez do rival")
	blue.text = "AZUL  %02d" % counts[0]
	red.text = "VERMELHO  %02d" % counts[1]
	follow.set_pressed_no_signal(host.get_node("Board2D").follow_moves)
	exit.text = "Confirmar" if host.leaving else "Desistir" if GameManager.online else "Sair"
	exit.tooltip_text = host.action.text
	fullscreen.text = "Em janela" if host._fullscreen() else "Tela cheia"
	update_notes()

func close_journal() -> void:
	journal.button_pressed = false

func _input(event: InputEvent) -> void:
	if not visible or not drawer.visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_journal()
		get_viewport().set_input_as_handled()
	elif (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		if not drawer.get_global_rect().has_point(event.position) and not get_global_rect().has_point(event.position):
			close_journal()
			get_viewport().set_input_as_handled()
