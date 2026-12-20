extends Control
# Menu principal, login e lobby. A interface é montada em código (como o HUD do jogo)
# usando contêineres, então se adapta a qualquer tamanho de janela.
const MAIN := "res://scenes/main.tscn"
const GOLD := Color("#eac378")
const PAPER := Color("#f4efde")
const MUTED := Color("#b8c5bc")
const INK := Color("#152222")
const FIELD := Color("#263533")
var bold := SystemFont.new()
var screens: Dictionary[String, Control] = {}
var stack: VBoxContainer
var status: Label
var username_edit: LineEdit
var password_edit: LineEdit
var server_edit: LineEdit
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
	var fill := GOLD if primary else FIELD
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var tone := fill.lightened(0.14) if state == "hover" else fill.darkened(0.1) if state == "pressed" else fill
		if state == "disabled":
			tone = Color("#2a3433")
		item.add_theme_stylebox_override(state, _style(tone, GOLD if primary or state in ["hover", "focus"] else MUTED))
	item.add_theme_color_override("font_color", INK if primary else PAPER)
	item.add_theme_color_override("font_hover_color", INK if primary else PAPER)
	item.add_theme_color_override("font_pressed_color", INK if primary else PAPER)
	item.add_theme_color_override("font_disabled_color", Color("#7d8a85"))
	return item
func _edit(placeholder: String, secret := false) -> LineEdit:
	var item := LineEdit.new()
	item.placeholder_text = placeholder
	item.secret = secret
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
	back.color = Color(0.066, 0.095, 0.095, 1)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.name = "Card"
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", _style(Color("#202f2e"), Color("#465550")))
	center.add_child(card)
	var pad := MarginContainer.new()
	pad.name = "Pad"
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 28)
	card.add_child(pad)
	stack = VBoxContainer.new()
	stack.name = "Stack"
	stack.add_theme_constant_override("separation", 16)
	pad.add_child(stack)
	stack.add_child(_label("★   C O M A N D O    T Á T I C O", 14, GOLD, true))
	stack.add_child(_label("COMBATENTES", 44, PAPER, true))
	_build_home()
	_build_login()
	_build_lobby()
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
	GameManager.online_match_found.connect(func() -> void: get_tree().change_scene_to_file(MAIN))
	_show("lobby" if GameManager.online or (Network.wants_connection and Network.has_session()) else "home")
	if screens["lobby"].visible:
		Network.open_socket()
		_refresh_lobby()
func _show(id: String) -> void:
	for key in screens:
		screens[key].visible = key == id
	_say("")
	if id == "login":
		server_edit.text = Network.server_url
		username_edit.text = Network.username
		password_edit.text = ""
		(password_edit if username_edit.text != "" else username_edit).grab_focus()
	elif id == "lobby":
		_refresh_lobby()
func _say(text: String, good := false) -> void:
	status.text = text
	status.add_theme_color_override("font_color", Color("#9be0a4") if good else Color("#ff9d92"))
# ---------- Início ----------
func _build_home() -> void:
	var home := _screen("home")
	var offline := _button("Jogar contra a IA", true)
	offline.pressed.connect(func() -> void:
		GameManager.online = false
		get_tree().change_scene_to_file(MAIN)
	)
	home.add_child(offline)
	var online := _button("Jogar online")
	online.pressed.connect(_open_online)
	home.add_child(online)
	var quit := _button("Sair")
	quit.pressed.connect(func() -> void: get_tree().quit())
	home.add_child(quit)
func _open_online() -> void:
	if Network.has_session():
		Network.open_socket()
		_show("lobby")
	else:
		_show("login")
# ---------- Login ----------
func _build_login() -> void:
	var login := _screen("login")
	login.add_child(_label("Servidor", 14, MUTED, false, false))
	server_edit = _edit("http://localhost:3000")
	login.add_child(server_edit)
	login.add_child(_label("Conta", 14, MUTED, false, false))
	username_edit = _edit("Usuário (3 a 20: letras, números ou _)")
	username_edit.max_length = 20
	username_edit.text_submitted.connect(func(_t: String) -> void: password_edit.grab_focus())
	login.add_child(username_edit)
	password_edit = _edit("Senha (mínimo 8 caracteres)", true)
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
	_say("Conectando...", true)
	Network.set_server_url(server_edit.text)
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
