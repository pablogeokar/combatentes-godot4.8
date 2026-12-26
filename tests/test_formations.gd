extends SceneTree

# Run with a disposable local API on port 3100 and an isolated Godot user directory.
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
	var game := root.get_node("GameManager")
	var net := root.get_node("Network")
	net.server_url = "http://127.0.0.1:3100"
	var username := "layout_" + str(randi() % 10000000)
	var password := "formation-test-123"
	var auth: Dictionary = await net.authenticate("/auth/register", username, password)
	check(auth.ok, "registro")
	if not auth.ok:
		quit(1)
		return
	var main := load("res://scenes/main.tscn").instantiate() as Control
	root.add_child(main)
	await process_frame
	var dialog = main.formations
	game.shuffle_blue()
	var first: Array = game.current_formation()
	for title in ["Defesa sul", "Avanço"]:
		dialog.open(true)
		while dialog.busy:
			await process_frame
		check(dialog.cloud and not dialog.login, "conta selecionada")
		dialog.title.text = title
		dialog.title.text_changed.emit(title)
		await dialog._submit()
		check(not dialog.visible, "salva na conta")
		game.shuffle_blue()
	net.logout()
	game.reset()
	dialog.open(false)
	check(not dialog.cloud and dialog.rows.get_child_count() == 0, "não grava cópia da conta no dispositivo")
	dialog.account.pressed.emit()
	dialog.user.text = username
	dialog.password.text = password
	await dialog._submit()
	while dialog.busy:
		await process_frame
	check(dialog.entries.size() == 2 and dialog.entries.has("Defesa sul"), "login restaura lista da conta")
	if dialog.entries.has("Defesa sul"):
		dialog._select("Defesa sul")
		await dialog._submit()
		check(game.current_formation() == first, "recupera todas as casas")
		check(game.phase == game.Phase.SETUP, "permite ajustes antes de iniciar")
	dialog.open(false)
	while dialog.busy:
		await process_frame
	dialog._select("Defesa sul")
	dialog.rename_button.pressed.emit()
	dialog.new_name.text = "Avanço"
	dialog.new_name.text_changed.emit(dialog.new_name.text)
	await dialog._submit()
	check(dialog.entries.size() == 2 and "existe" in dialog.note.text, "impede nome repetido")
	dialog.new_name.text = "Defesa norte"
	dialog.new_name.text_changed.emit(dialog.new_name.text)
	await dialog._submit()
	check(dialog.entries.get("Defesa norte") == first and not dialog.entries.has("Defesa sul"), "renomeia na conta")
	dialog._select("Avanço")
	dialog.delete_button.pressed.emit()
	dialog.cancel.pressed.emit()
	check(dialog.visible and dialog.entries.has("Avanço"), "cancelar preserva a formação")
	dialog.delete_button.pressed.emit()
	await dialog._submit()
	check(dialog.entries.size() == 1 and dialog.entries.has("Defesa norte"), "exclui na conta")
	check(game.current_formation() == first, "gerenciar não altera o tabuleiro")
	net.logout()
	main.queue_free()
	await create_timer(0.25).timeout
	print(checks, " verificações de formações online, ", failures, " falhas")
	quit(1 if failures else 0)
