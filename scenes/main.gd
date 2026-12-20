extends ColorRect

const WIN_MUSIC := preload("res://assets/sounds/comemoracao.mp3")
const LOSS_MUSIC := preload("res://assets/sounds/derrota_fim.wav")
@onready var board_music: AudioStream = $Music.stream

const GOLD := Color("#eac378")
const PAPER := Color("#f4efde")
const MUTED := Color("#b8c5bc")
const INK := Color("#152222")
const TIPS := [
	"", "Vence o Marechal se atacar primeiro.", "Avança e ataca em linha reta, sem saltar obstáculos.",
	"Desarma bombas ao atacar.", "Move uma casa na horizontal ou vertical.",
	"Move uma casa na horizontal ou vertical.", "Move uma casa na horizontal ou vertical.",
	"Move uma casa na horizontal ou vertical.", "Move uma casa na horizontal ou vertical.",
	"Supera todas as patentes abaixo de 9.", "Vulnerável ao ataque do Espião e às bombas.",
	"Imóvel. Só o Cabo Armeiro pode desarmá-la.", "Imóvel. Proteja sua bandeira para evitar a derrota."
]
var compact := false
var mobile_hud := preload("res://scenes/mobile_hud.gd").new()
var screen_button: Button
var status: Label
var blue: Label
var red: Label
var info: Label
var detail: Label
var portrait: TextureRect
var heading: Label
var levels: Array[Button] = []
var log_text: Label
var legend: Label
var action: Button
var shuffle: Button
var menu_button: Button
var toast: Label
var toast_timer: SceneTreeTimer
var leaving := false
var bold := SystemFont.new()

func box(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	return style

func label(value: String, x: int, y: int, width: int, font_size: int, tint: Color, strong := false) -> Label:
	var item := Label.new()
	$HUD.add_child(item)
	item.position = Vector2(x, y)
	item.size.x = width
	item.text = value
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", tint)
	if strong:
		item.add_theme_font_override("font", bold)
	return item

func button(value: String, y: int, primary: bool) -> Button:
	var item := Button.new()
	$HUD.add_child(item)
	item.text = value
	item.position.y = y
	item.size = Vector2(444, 54)
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.add_theme_font_override("font", bold)
	item.add_theme_font_size_override("font_size", 18)
	var fill := GOLD if primary else Color("#263533")
	for state in ["normal", "hover", "pressed", "focus"]:
		var tone := fill.lightened(0.14) if state == "hover" else fill.darkened(0.1) if state == "pressed" else fill
		item.add_theme_stylebox_override(state, box(tone, GOLD if primary or state == "hover" else MUTED))
		item.add_theme_color_override("font_" + state + "_color", INK if primary else PAPER)
	item.add_theme_color_override("font_color", INK if primary else PAPER)
	return item

func _fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

func _sync_screen_button() -> void:
	screen_button.text = "Sair da tela cheia" if _fullscreen() else "Tela cheia"

func _toggle_screen() -> void:
	var window := get_window()
	window.mode = Window.MODE_WINDOWED if _fullscreen() else Window.MODE_FULLSCREEN
	_sync_screen_button()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed) or (event.keycode == KEY_ESCAPE and _fullscreen()):
		get_viewport().set_input_as_handled()
		_toggle_screen()

func _ready() -> void:
	bold.font_names = PackedStringArray(["Avenir Next", "Arial"])
	bold.font_weight = 800
	label("★   C O M A N D O    T Á T I C O", 0, 5, 444, 15, GOLD, true)
	var follow := CheckButton.new()
	follow.name = "FollowMoves"
	follow.text = "Câmera"
	follow.tooltip_text = "Acompanhar a peça durante a jogada"
	follow.position = Vector2(312, 0)
	follow.size = Vector2(132, 30)
	follow.button_pressed = $Board2D.follow_moves
	follow.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	follow.add_theme_color_override("font_color", MUTED)
	follow.add_theme_color_override("font_pressed_color", GOLD)
	follow.toggled.connect(func(active: bool) -> void: $Board2D.follow_moves = active)
	$HUD.add_child(follow)
	label("COMBATENTES", -2, 27, 450, 48, PAPER, true)
	menu_button = button("Menu", 0, false)
	menu_button.name = "MenuButton"
	menu_button.position = Vector2(244, 0)
	menu_button.size = Vector2(62, 30)
	menu_button.add_theme_font_size_override("font_size", 14)
	menu_button.pressed.connect(leave)
	status = label("", 0, 110, 288, 25, GOLD, true)
	screen_button = button("", 109, false)
	screen_button.name = "Fullscreen"
	screen_button.position.x = 293
	screen_button.add_theme_font_size_override("font_size", 15)
	screen_button.size = Vector2(151, 38)
	screen_button.tooltip_text = "F11 ou Alt + Enter para alternar. Esc para sair da tela cheia."
	screen_button.pressed.connect(_toggle_screen)
	get_window().size_changed.connect(_sync_screen_button)
	_sync_screen_button()
	blue = label("", 0, 157, 220, 18, Color("#8fc8ff"), true)
	red = label("", 218, 157, 226, 18, Color("#ff9d92"), true)
	red.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var panel := Panel.new()
	$HUD.add_child(panel)
	panel.position.y = 211
	panel.size = Vector2(444, 160)
	panel.add_theme_stylebox_override("panel", box(Color("#202f2e"), Color("#465550")))
	portrait = TextureRect.new()
	$HUD.add_child(portrait)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.position = Vector2(14, 227)
	portrait.size = Vector2(112, 128)
	info = label("", 142, 230, 292, 21, PAPER, true)
	detail = label("", 142, 269, 283, 17, MUTED)
	heading = label("", 0, 393, 444, 15, GOLD, true)
	var group := ButtonGroup.new()
	for i in OpponentAI.LABELS.size():
		var option := button(OpponentAI.LABELS[i], 427, false)
		option.position.x = i * 151
		option.size = Vector2(142, 44)
		option.toggle_mode = true
		option.button_group = group
		option.add_theme_stylebox_override("pressed", box(GOLD, GOLD))
		option.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		option.add_theme_stylebox_override("hover_pressed", box(GOLD.lightened(0.1), GOLD))
		option.add_theme_color_override("font_pressed_color", INK)
		option.add_theme_color_override("font_hover_pressed_color", INK)
		option.pressed.connect(_set_level.bind(i))
		levels.append(option)
	log_text = label("", 0, 434, 444, 16, PAPER)
	label("Clique direito em um rival para marcar suspeitas.", 0, 577, 444, 16, MUTED)
	legend = label("●   Movimento     ■   Ataque em vermelho\n\nA maior patente vence. Em caso de empate, ambas as peças saem do tabuleiro.", 0, 629, 444, 16, MUTED)
	shuffle = button("Auto-Posicionar", 636, false)
	shuffle.pressed.connect(GameManager.shuffle_blue)
	action = button("Iniciar partida", 702, true)
	action.pressed.connect(_action)
	add_child(mobile_hud)
	move_child(mobile_hud, $DuelOverlay.get_index())
	get_viewport().size_changed.connect(_layout)
	_build_toast()
	GameManager.changed.connect(refresh)
	GameManager.notice.connect(_toast.bind(4.0))
	Network.connection_changed.connect(_connection_changed)
	if GameManager.online:
		GameManager.enter_online_board()
		if not Network.connected:
			_connection_changed(false)
	else:
		GameManager.reset()
	_layout()
func _layout() -> void:
	var window_size := Vector2(get_window().size)
	var area := get_viewport_rect()
	var mobile := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	if mobile and _fullscreen():
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if safe.has_area():
			area = Rect2(safe.position / window_size * area.size, safe.size / window_size * area.size)
	# Coordinates below are local to the centered desktop canvas.
	area.position -= global_position
	var stacked := area.size.x < area.size.y
	compact = mobile or stacked or window_size.y < 640 or window_size.x < 940
	var board := $Board2D
	board.cancel_touch()
	if compact:
		var factor := minf(area.size.x / 784.0, area.size.y / 1270.0) if stacked else minf(area.size.x / 1572.0, area.size.y / 792.0)
		var height := minf(area.size.y / factor - 24.0, 1500.0) if stacked else 760.0
		var origin := area.get_center() - Vector2(380 if stacked else 770, height / 2) * factor
		board.scale = Vector2.ONE * factor
		board.position = origin + Vector2(0, 136 if stacked else 0) * factor
		mobile_hud.position = origin + Vector2(0 if stacked else 780, 0) * factor
		mobile_hud.scale = board.scale
		mobile_hud.arrange(stacked, height)
	else:
		board.scale = Vector2.ONE
		board.position = Vector2(20, 20)
	$DuelOverlay.fit_screen(area, compact)
	$EndScreen.fit_screen(area, compact, stacked)
	_update_visibility()
	queue_redraw()

func _update_visibility() -> void:
	$HUD.visible = not compact and not $EndScreen.visible
	mobile_hud.visible = compact and not $EndScreen.visible

func _set_level(level: OpponentAI.Level) -> void:
	if GameManager.phase == GameManager.Phase.SETUP:
		GameManager.ai.level = level
		refresh()

func _build_toast() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	toast = Label.new()
	toast.visible = false
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_theme_font_size_override("font_size", 20)
	toast.add_theme_color_override("font_color", PAPER)
	toast.add_theme_stylebox_override("normal", box(Color("#202f2eee"), GOLD))
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.custom_minimum_size = Vector2(560, 48)
	toast.offset_left = -280
	toast.offset_right = 280
	toast.offset_top = 14
	toast.offset_bottom = 62
	layer.add_child(toast)
func _toast(text: String, seconds := 0.0) -> void:
	toast.text = text
	toast.visible = true
	toast_timer = null
	if seconds > 0.0:
		var timer := get_tree().create_timer(seconds)
		toast_timer = timer
		timer.timeout.connect(func() -> void:
			if toast_timer == timer:
				toast.visible = false
		)
func _connection_changed(connected: bool) -> void:
	if not GameManager.online:
		return
	if connected:
		_toast("Conexão restabelecida.", 2.5)
	else:
		_toast("Conexão perdida. Tentando reconectar...")
func _action() -> void:
	var game := GameManager
	if game.phase == game.Phase.SETUP:
		game.start()
	elif game.phase == game.Phase.GAME_OVER:
		if game.online:
			game.exit_to_menu()
		else:
			game.reset()
	elif game.phase == game.Phase.PLAY:
		leave()
# Sai da partida. Durante o jogo exige dois cliques, para não sair sem querer.
func leave() -> void:
	var game := GameManager
	if game.phase != game.Phase.PLAY:
		if game.online:
			Network.close_socket()
		game.exit_to_menu()
	elif leaving:
		leaving = false
		if game.online:
			game.resign()
		else:
			game.exit_to_menu()
	else:
		leaving = true
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			leaving = false
			refresh()
		)
		refresh()
func refresh() -> void:
	var game := GameManager
	var setup := game.phase == game.Phase.SETUP
	var over := game.phase == game.Phase.GAME_OVER
	if over and game.winner != BoardLogic.DRAW:
		if not $EndScreen.visible:
			var won := game.winner == game.BLUE
			mobile_hud.hide()
			$HUD.hide()
			$Music.stream = WIN_MUSIC if won else LOSS_MUSIC
			$Music.play()
			if game.online:
				$EndScreen.present(won, game.flag_captured, game.ply, "", _online_summary(won))
			else:
				$EndScreen.present(won, game.flag_captured, game.ply, OpponentAI.LABELS[game.ai.level])
		return
	if $EndScreen.visible:
		$EndScreen.hide()
		_update_visibility()
		$Music.stream = board_music
		$Music.play()
	var counts := [0, 0]
	for unit in game.board.grid.values():
		counts[unit.team] += 1
	blue.text = "■  AZUL    %02d" % counts[0]
	red.text = "%02d    VERMELHO  ■" % counts[1]
	legend.visible = not setup and not over
	var online := game.online
	menu_button.visible = not online
	menu_button.text = "Sair?" if leaving and not over and not setup else "Menu"
	shuffle.visible = setup
	shuffle.disabled = online and game.ready_self
	action.visible = true
	action.disabled = setup and (not game.board.can_move(game.BLUE) or (online and game.ready_self))
	if over:
		action.text = "Voltar ao menu" if online else "Nova partida"
	elif setup:
		action.text = "Libere uma saída" if not game.board.can_move(game.BLUE) else "Aguardando adversário..." if online and game.ready_self else "Iniciar partida"
	elif leaving:
		action.text = "Clique para confirmar"
	else:
		action.text = "Desistir" if online else "Abandonar partida"
	var opponent := "ADVERSÁRIO" if not online else game.opponent_name.to_upper()
	var turn_label := "Vez do adversário" if online else "Vez da IA"
	status.text = "Posicionamento" if setup else "Turno %02d  /  %s" % [1 + floori(game.ply / 2.0), "Sua vez" if game.turn == game.BLUE else turn_label]
	if online:
		heading.text = "ADVERSÁRIO    /    " + opponent if setup else "DIÁRIO DE CAMPO    /    " + opponent
	else:
		heading.text = "DIFICULDADE DA IA" if setup else "DIÁRIO DE CAMPO    /    IA " + OpponentAI.LABELS[game.ai.level].to_upper()
	for i in levels.size():
		levels[i].visible = setup and not online
		levels[i].set_pressed_no_signal(i == game.ai.level)
	log_text.position.y = 484 if setup and not online else 434
	log_text.text = "\n".join(game.history) if game.history else "Capture a bandeira vermelha ou deixe o rival sem movimentos. Os lagos bloqueiam a passagem."
	if setup and online:
		log_text.text = "Você enfrentará %s. Organize suas tropas e confirme o posicionamento. A partida começa quando os dois estiverem prontos." % game.opponent_name
	elif setup:
		log_text.text = [
			"Lembra 2 peças reveladas e arrisca mais nos ataques.",
			"Lembra 6 peças reveladas e intercepta ameaças à bandeira.",
			"Lembra todas as peças reveladas e antecipa contra-ataques."
		][game.ai.level]
	var piece: PieceData = game.board.grid.get(game.selected)
	portrait.texture = preload("res://assets/carta.png")
	info.text = "Organize suas tropas" if setup else "Ordens de marcha"
	detail.text = "Clique em duas peças azuis para trocar suas posições." if setup else "Selecione uma peça azul e clique em um destino marcado."
	if setup and online and game.ready_self:
		detail.text = "Posição confirmada. Aguardando o adversário."
	elif setup and online and game.ready_opponent:
		detail.text = "O adversário já está pronto. Clique em duas peças azuis para trocar posições."
	elif online and not setup and game.turn == game.RED:
		detail.text = "Aguardando a jogada de %s." % game.opponent_name
	if over:
		status.text = ["Vitória azul", "Vitória vermelha", "Empate"][game.winner]
		info.text = "Fim da partida"
		detail.text = "Bandeira capturada." if game.flag_captured else "Não há mais jogadas disponíveis."
		if online and game.end_reason in ["resign", "abandon"]:
			detail.text = "Desistência." if game.end_reason == "resign" else "Abandono da partida."
	elif piece:
		portrait.texture = PieceView.portrait(piece)
		info.text = piece.badge + "   " + piece.name
		detail.text = TIPS[piece.special_type]
	elif not setup and game.turn == game.RED:
		detail.text = "O adversário está escolhendo sua jogada."

	if compact:
		mobile_hud.refresh()

func _online_summary(won: bool) -> String:
	var game := GameManager
	var reason := ""
	match game.end_reason:
		"flag":
			reason = "Você capturou a bandeira." if won else "Sua bandeira foi capturada."
		"no_moves":
			reason = "O adversário ficou sem movimentos." if won else "Você ficou sem movimentos."
		"resign":
			reason = "O adversário desistiu." if won else "Você desistiu."
		_:
			reason = "O adversário abandonou a partida." if won else "Você ficou desconectado por tempo demais."
	return "%s     •     Turno %02d     •     vs %s" % [reason, ceili(game.ply / 2.0), game.opponent_name]
func _draw() -> void:
	if compact:
		return
	for y in [114, 215, 578]:
		draw_line(Vector2(808, y), Vector2(1252, y), Color("#465550"), 1)
