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
	print(checks, " verificações de menu, ", failures, " falhas")
	quit(1 if failures else 0)
