extends Control
# Menu principal, login e lobby. A interface é montada em código (como o HUD do jogo)
# usando contêineres, então se adapta a qualquer tamanho de janela.
const Art := preload("res://scenes/ui_art.gd")
var logo: TextureRect
var frame: NinePatchRect
var plate: Label
var card: Control
var content: MarginContainer

const MAIN := "res://scenes/main.tscn"
const GOLD := Color("#eac378")
const PAPER := Color("#f4efde")
const MUTED := Color("#b8c5bc")
var bold := SystemFont.new()
var screens: Dictionary[String, Control] = {}
var stack: VBoxContainer
var status: Label
var username_edit: LineEdit
var password_edit: LineEdit
var server_note: Label
var settings_edit: LineEdit
var settings_note: Label
var edit_button: Button
var reset_button: Button
var editing := false
var login_button: Button
var register_button: Button
var lobby_title: Label
var connection: Label
var queue_button: Button
var room_button: Button
var join_button: Button
var code_edit: LineEdit
var room_label: Label
var searching := false
var room_code := ""
var busy := false
func _style(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.set_content_margin_all(10)
	return style
func _label(text: String, size: int, tint: Color, strong := false, center := true) -> Label:
	var item := Label.new()
	item.text = text
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", tint)
	if center:
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if strong:
		item.add_theme_font_override("font", bold)
	return item
func _button(text: String, primary := false) -> Button:
	var item := Button.new()
	item.text = text
	item.custom_minimum_size = Vector2(0, 54)
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	item.add_theme_font_override("font", bold)
	item.add_theme_font_size_override("font_size", 18)
	Art.button(item, primary)
	return item
func _edit(placeholder: String, secret := false, autocomplete := "off") -> LineEdit:
	var item := LineEdit.new()
	item.placeholder_text = placeholder
	item.secret = secret
	# Só abre o teclado quando o usuário toca no campo, nunca por foco automático.
	item.virtual_keyboard_show_on_focus = false
	item.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD if secret else LineEdit.KEYBOARD_TYPE_DEFAULT
	WebTextInput.attach(item, autocomplete)
	item.custom_minimum_size = Vector2(0, 50)
	item.add_theme_font_size_override("font_size", 18)
	item.add_theme_color_override("font_color", PAPER)
	item.add_theme_color_override("font_placeholder_color", Color("#7d8a85"))
	item.add_theme_color_override("caret_color", GOLD)
	item.add_theme_stylebox_override("normal", _style(Color("#1a2827"), Color("#465550")))
	item.add_theme_stylebox_override("focus", _style(Color("#1a2827"), GOLD))
	return item
func _screen(id: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.visible = false
	stack.add_child(box)
	screens[id] = box
	return box
func _ready() -> void:
	bold.font_names = PackedStringArray(["Avenir Next", "Arial"])
	bold.font_weight = 800
	var back := ColorRect.new()
	var material_map := ShaderMaterial.new()
	material_map.shader = preload("res://scenes/menu/map.gdshader")
	back.material = material_map
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo = Art.image(self, Art.LOGO, Rect2())
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card = Control.new()
	card.name = "Card"
	card.oversampling_with_scale = OVERSAMPLING_WITH_SCALE_ENABLED
	add_child(card)
	var inset := ColorRect.new()
	card.add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inset.offset_left = 25
	inset.offset_right = -25
	inset.offset_top = 48
	inset.offset_bottom = -21
	inset.color = Color("#131914fa")
	frame = NinePatchRect.new()
	frame.texture = Art.FRAME
	frame.patch_margin_top = 175
	frame.patch_margin_bottom = 90
	frame.patch_margin_left = 96
	frame.patch_margin_right = 96
	frame.scale = Vector2.ONE * 0.55
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(frame)
	plate = _label("", 22, PAPER, true)
	plate.position = Vector2(80, 34)
	plate.size = Vector2(365, 42)
	plate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plate.oversampling_with_scale = OVERSAMPLING_WITH_SCALE_ENABLED
	plate.add_theme_constant_override("outline_size", 3)
	card.add_child(plate)
	content = MarginContainer.new()
	content.position = Vector2(59, 108)
	content.size.x = 407
	card.add_child(content)
	stack = VBoxContainer.new()
	stack.name = "Stack"
	stack.add_theme_constant_override("separation", 10)
	content.add_child(stack)
	resized.connect(_layout)
	content.minimum_size_changed.connect(_layout)
	_build_home()
	_build_login()
	_build_lobby()
	_build_settings()
	status = _label("", 16, Color("#ff9d92"))
	status.custom_minimum_size = Vector2(0, 24)
	stack.add_child(status)
	Network.message_received.connect(_on_message)
	Network.connection_changed.connect(func(_c: bool) -> void: _refresh_lobby())
	Network.auth_failed.connect(func() -> void:
		_show("login")
		_say("Sessão expirada. Entre novamente.")
	)
	Network.replaced.connect(func() -> void:
		_show("home")
		_say("Sua conta entrou em outro dispositivo.")
	)
	GameManager.online_match_found.connect(_open_board)
	_show("lobby" if GameManager.online or (Network.wants_connection and Network.has_session()) else "home")
	if screens["lobby"].visible:
		Network.open_socket()
		_refresh_lobby()
	if OS.has_feature("web"):
		var loading := JavaScriptBridge.get_interface("combatentesLoading")
		if loading:
			await RenderingServer.frame_post_draw
			if not opening_board:
				loading.ready()

var opening_board := false

func _open_board() -> void:
	if opening_board:
		return
	opening_board = true
	var loading := JavaScriptBridge.get_interface("combatentesLoading") if OS.has_feature("web") else null
	if loading:
		loading.board()
		# Let the browser paint the overlay before loading the 3D resources.
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
	if get_tree().change_scene_to_file(MAIN) != OK:
		opening_board = false
		if loading:
			loading.fail()
		else:
			_say("Não foi possível abrir o tabuleiro.")

# Sobe a tela quando o teclado virtual cobre o campo em edição.
var lift := 0.0
func _process(delta: float) -> void:
	var target := 0.0
	var keyboard := WebTextInput.keyboard_height()
	var focused := WebTextInput.editing(get_viewport())
	if keyboard > 0.0 and focused and focused.is_visible_in_tree():
		var stretch := get_viewport().get_final_transform().get_scale().y
		var bottom := WebTextInput.window_rect(focused).end.y + lift * stretch
		var limit := float(get_window().size.y) - keyboard - 16.0 * stretch
		target = maxf(0.0, bottom - limit) / stretch
	if not is_equal_approx(lift, target):
		lift = move_toward(lift, target, maxf(1.0, absf(target - lift)) * minf(1.0, delta * 14.0))
		position.y = -lift
func _layout() -> void:
	var area := Rect2(Vector2.ZERO, size)
	if OS.has_feature("mobile"):
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if safe.has_area():
			var ratio := size / Vector2(get_window().size)
			area = Rect2(safe.position * ratio, safe.size * ratio)
	var height := maxf(385, content.get_combined_minimum_size().y + 169)
	content.size = Vector2(407, height - 169)
	card.size = Vector2(525, height)
	frame.size = card.size / frame.scale
	var stacked := area.size.x < area.size.y
	var layout := Vector2(565, height + 404) if stacked else Vector2(1160, maxf(540, height + 46))
	var factor := minf(area.size.x / layout.x, area.size.y / layout.y)
	var origin := area.get_center() - layout * factor / 2
	logo.size = Vector2(484, 363) if stacked else Vector2(540, 405)
	logo.scale = Vector2.ONE * factor
	card.scale = logo.scale
	logo.position = origin + (Vector2(40, 10) if stacked else Vector2(26, (layout.y - 405) / 2)) * factor
	card.position = origin + (Vector2(20, 382) if stacked else Vector2(604, (layout.y - height) / 2)) * factor

func _show(id: String) -> void:
	plate.text = {"home": "MENU PRINCIPAL", "login": "ACESSO ONLINE", "lobby": "SALA DE ESPERA", "settings": "CONFIGURAÇÕES"}[id]
	for key in screens:
		screens[key].visible = key == id
	_say("")
	_layout()
	if id == "settings":
		_refresh_settings()
	elif id == "login":
		server_note.text = "Servidor: " + Network.server_url
		username_edit.text = Network.username
		password_edit.text = ""
		# Em telas de toque o foco automático não abre o teclado e só confunde.
		if not DisplayServer.is_touchscreen_available():
			(password_edit if username_edit.text != "" else username_edit).grab_focus()
	elif id == "lobby":
		_refresh_lobby()
func _say(text: String, good := false) -> void:
	status.visible = not text.is_empty()
	status.text = text
	status.add_theme_color_override("font_color", Color("#9be0a4") if good else Color("#ff9d92"))
# ---------- Início ----------
func _build_home() -> void:
	var home := _screen("home")
	home.add_theme_constant_override("separation", 14)
	var offline := _button("Jogar contra a IA", true)
	offline.pressed.connect(func() -> void:
		GameManager.online = false
		_open_board()
	)
	home.add_child(offline)
	var online := _button("Jogar online")
	online.pressed.connect(_open_online)
	home.add_child(online)
	var settings := _button("Configurações")
	settings.pressed.connect(_show.bind("settings"))
	home.add_child(settings)
	var quit := _button("Sair")
	quit.pressed.connect(func() -> void: get_tree().quit())
	home.add_child(quit)
	for item in home.get_children():
		item.custom_minimum_size.y = 66
		item.add_theme_font_size_override("font_size", 22)
func _open_online() -> void:
	if Network.has_session():
		Network.open_socket()
		_show("lobby")
	else:
		_show("login")
# ---------- Login ----------
func _build_login() -> void:
	var login := _screen("login")
	server_note = _label("", 13, MUTED, false, false)
	server_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	server_note.autowrap_mode = TextServer.AUTOWRAP_OFF
	login.add_child(server_note)
	login.add_child(_label("Conta", 14, MUTED, false, false))
	username_edit = _edit("Usuário (3 a 20: letras, números ou _)", false, "username")
	username_edit.max_length = 20
	username_edit.text_submitted.connect(func(_t: String) -> void: WebTextInput.focus(password_edit))
	login.add_child(username_edit)
	password_edit = _edit("Senha (mínimo 8 caracteres)", true, "current-password")
	password_edit.max_length = 128
	password_edit.text_submitted.connect(func(_t: String) -> void: _submit("/auth/login"))
	login.add_child(password_edit)
	login_button = _button("Entrar", true)
	login_button.pressed.connect(_submit.bind("/auth/login"))
	login.add_child(login_button)
	register_button = _button("Criar conta")
	register_button.pressed.connect(_submit.bind("/auth/register"))
	login.add_child(register_button)
	var back := _button("Voltar")
	back.pressed.connect(_show.bind("home"))
	login.add_child(back)
func _submit(path: String) -> void:
	if busy:
		return
	WebTextInput.blur_all()
	var user := username_edit.text.strip_edges().to_lower()
	var regex := RegEx.create_from_string("^[a-z0-9_]{3,20}$")
	if regex.search(user) == null:
		_say("Usuário: 3 a 20 caracteres (letras, números ou _).")
		return
	if password_edit.text.length() < 8:
		_say("A senha precisa ter ao menos 8 caracteres.")
		return
	busy = true
	login_button.disabled = true
	register_button.disabled = true
	_say("Conectando ao servidor... Na primeira vez pode levar até 1 minuto.", true)
	var result: Dictionary = await Network.authenticate(path, user, password_edit.text)
	busy = false
	login_button.disabled = false
	register_button.disabled = false
	if result.ok:
		password_edit.text = ""
		Network.open_socket()
		_show("lobby")
	else:
		_say(result.message)
# ---------- Configurações ----------
func _build_settings() -> void:
	var page := _screen("settings")
	page.add_child(_label("Servidor", 14, MUTED, false, false))
	settings_edit = _edit("https://seu-servidor.com", false, "url")
	settings_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	settings_edit.editable = false
	settings_edit.text_submitted.connect(func(_t: String) -> void: _toggle_edit())
	page.add_child(settings_edit)
	settings_note = _label("", 14, MUTED, false, false)
	page.add_child(settings_note)
	edit_button = _button("Editar", true)
	edit_button.pressed.connect(_toggle_edit)
	page.add_child(edit_button)
	reset_button = _button("Restaurar padrão")
	reset_button.pressed.connect(func() -> void:
		Network.reset_server_url()
		_refresh_settings()
		_say("Servidor padrão restaurado.", true)
	)
	page.add_child(reset_button)
	var back := _button("Voltar")
	back.pressed.connect(_show.bind("home"))
	page.add_child(back)
func _refresh_settings() -> void:
	editing = false
	settings_edit.editable = false
	settings_edit.text = Network.server_url
	edit_button.text = "Editar"
	reset_button.disabled = Network.is_default_server()
	var origin := "local (modo debug)" if AppConfig.is_debug() else "produção"
	settings_note.text = "Padrão: " + origin if Network.is_default_server() else "Endereço personalizado. O padrão é " + AppConfig.default_server_url()
func _toggle_edit() -> void:
	WebTextInput.blur_all()
	if not editing:
		editing = true
		settings_edit.editable = true
		WebTextInput.focus(settings_edit)
		settings_edit.caret_column = settings_edit.text.length()
		edit_button.text = "Salvar"
		_say("")
		return
	if not Network.set_server_url(settings_edit.text):
		_say("Endereço inválido. Use http:// ou https://.")
		return
	_refresh_settings()
	_say("Servidor salvo. Entre novamente na sua conta.", true)
# ---------- Lobby ----------
func _build_lobby() -> void:
	var lobby := _screen("lobby")
	lobby_title = _label("", 22, GOLD, true)
	lobby.add_child(lobby_title)
	connection = _label("", 15, MUTED)
	lobby.add_child(connection)
	queue_button = _button("Buscar partida", true)
	queue_button.pressed.connect(_toggle_queue)
	lobby.add_child(queue_button)
	room_button = _button("Criar sala para um amigo")
	room_button.pressed.connect(_toggle_room)
	lobby.add_child(room_button)
	room_label = _label("", 26, PAPER, true)
	room_label.visible = false
	lobby.add_child(room_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	code_edit = _edit("Código da sala")
	code_edit.max_length = 10
	code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_edit.text_submitted.connect(func(_t: String) -> void: _join_room())
	row.add_child(code_edit)
	join_button = _button("Entrar")
	join_button.custom_minimum_size = Vector2(110, 50)
	join_button.pressed.connect(_join_room)
	row.add_child(join_button)
	lobby.add_child(row)
	var leave := _button("Voltar")
	leave.pressed.connect(_leave_lobby)
	lobby.add_child(leave)
	var logout := _button("Sair da conta")
	logout.pressed.connect(func() -> void:
		Network.logout()
		searching = false
		room_code = ""
		_show("home")
	)
	lobby.add_child(logout)
func _refresh_lobby() -> void:
	if not is_inside_tree() or lobby_title == null:
		return
	lobby_title.text = "Olá, %s" % Network.username
	var up := Network.connected
	connection.text = "Conectado ao servidor." if up else "Conectando ao servidor..."
	queue_button.disabled = not up or room_code != ""
	room_button.disabled = not up or searching
	join_button.disabled = not up or searching or room_code != ""
	code_edit.editable = not searching and room_code == ""
	queue_button.text = "Cancelar busca" if searching else "Buscar partida"
	room_button.text = "Cancelar sala" if room_code != "" else "Criar sala para um amigo"
	room_label.visible = room_code != ""
	room_label.text = "Código: %s\nAguardando seu amigo..." % room_code
func _toggle_queue() -> void:
	Network.send({"type": "queue_leave" if searching else "queue_join"})
func _toggle_room() -> void:
	Network.send({"type": "room_cancel" if room_code != "" else "room_create"})
func _join_room() -> void:
	WebTextInput.blur_all()
	var code := code_edit.text.strip_edges().to_upper()
	if code == "":
		_say("Digite o código da sala.")
	else:
		_say("")
		Network.send({"type": "room_join", "code": code})
func _leave_lobby() -> void:
	Network.send({"type": "queue_leave"})
	Network.send({"type": "room_cancel"})
	Network.close_socket()
	searching = false
	room_code = ""
	_show("home")
func _on_message(msg: Dictionary) -> void:
	match msg.get("type", ""):
		"queue":
			searching = msg.status == "waiting"
			_say("Procurando um adversário..." if searching else "", true)
			_refresh_lobby()
		"room":
			room_code = "" if msg.code == null else str(msg.code)
			_say("")
			_refresh_lobby()
		"error":
			_say(str(msg.get("message", "Erro.")))
