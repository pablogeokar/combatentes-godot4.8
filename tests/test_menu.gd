extends SceneTree
var failures := 0
var checks := 0
func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHOU: ", description)
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var menu := load("res://scenes/menu/menu.tscn").instantiate() as Control
	root.add_child(menu)
	await process_frame
	check(menu.screens["home"].visible and not menu.screens["login"].visible, "abre no início")
	menu._open_online()
	check(menu.screens["login"].visible or menu.screens["lobby"].visible, "online pede login ou abre lobby")
	menu._show("login")
	menu.username_edit.text = "ab"
	menu.password_edit.text = "12345678"
	menu._submit("/auth/login")
	check(menu.status.text.contains("3 a 20"), "valida usuário")
	menu.username_edit.text = "abc"
	menu.password_edit.text = "123"
	menu._submit("/auth/login")
	check(menu.status.text.contains("8 caracteres"), "valida senha")
	menu._show("lobby")
	check(menu.screens["lobby"].visible and menu.queue_button.disabled, "lobby bloqueado sem conexão")
	menu._on_message({"type": "room", "code": "ABCDE"})
	check(menu.room_label.visible and menu.room_label.text.contains("ABCDE"), "mostra código da sala")
	menu._on_message({"type": "queue", "status": "waiting"})
	check(menu.searching, "fila")
	check(AppConfig.normalize_url(" https://x.com/ ") == "https://x.com" and AppConfig.normalize_url("x.com") == "", "valida endereço")
	check(root.get_node("Network").server_url == AppConfig.default_server_url() and root.get_node("Network").is_default_server(), "servidor padrão")
	menu._show("settings")
	check(not menu.settings_edit.editable and menu.settings_edit.text == root.get_node("Network").server_url, "servidor só leitura")
	menu._toggle_edit()
	check(menu.settings_edit.editable, "editar libera o campo")
	menu.settings_edit.text = "isso não é url"
	menu._toggle_edit()
	check(menu.editing and menu.status.text.contains("inválido"), "rejeita endereço inválido")
	menu.settings_edit.text = "http://192.168.0.10:3000/"
	menu._toggle_edit()
	check(root.get_node("Network").server_url == "http://192.168.0.10:3000" and not menu.editing and not menu.settings_edit.editable, "salva endereço")
	check(root.get_node("Network").websocket_url().begins_with("ws://192.168.0.10:3000/ws?token="), "ws para http")
	menu.reset_button.pressed.emit()
	check(root.get_node("Network").server_url == AppConfig.default_server_url() and root.get_node("Network").is_default_server(), "restaura padrão")
	root.get_node("Network").server_url = "https://combatentes.onrender.com"
	check(root.get_node("Network").websocket_url().begins_with("wss://combatentes.onrender.com/ws"), "wss para https")
	root.get_node("Network").server_url = AppConfig.default_server_url()
	for dims in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 800)]:
		root.size = dims
		for page in ["home", "login", "lobby", "settings"]:
			menu._show(page)
			await process_frame
			await process_frame
			var screen := root.get_visible_rect().grow(1)
			check(screen.encloses(menu.card.get_global_rect()), "moldura dentro da tela " + page)
			check(not menu.card.get_global_rect().intersects(menu.logo.get_global_rect()), "logo separada do painel " + page)
			check(menu.card.get_global_rect().encloses(menu.stack.get_global_rect()), "controles dentro da moldura " + page)
	print(checks, " verificações de menu, ", failures, " falhas")
	quit(1 if failures else 0)
