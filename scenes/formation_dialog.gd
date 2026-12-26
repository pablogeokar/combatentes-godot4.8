extends CanvasLayer

const Art := preload("res://scenes/ui_art.gd")
const GOLD := Color("#eac378")
const PAPER := Color("#f4efde")
var shade := ColorRect.new()
var panel := Panel.new()
var heading := Label.new()
var note := Label.new()
var title := LineEdit.new()
var user := LineEdit.new()
var password := LineEdit.new()
var device := Button.new()
var account := Button.new()
var cancel := Button.new()
var confirm := Button.new()
var rename_button := Button.new()
var delete_button := Button.new()
var original := Label.new()
var new_name := LineEdit.new()
enum Edit { NONE, RENAME, DELETE }
var editing := Edit.NONE
var scroll := ScrollContainer.new()
var rows := VBoxContainer.new()
var entries := {}
var saving := false
var cloud := false
var login := false
var selected := ""
var replacing := false
var revision := 0
var busy := false
var writing := false

func _place(item: Control, rect: Rect2, font_size := 21) -> void:
	panel.add_child(item)
	item.position = rect.position
	item.size = rect.size
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", PAPER)
	if item is Button:
		item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		Art.button(item, item == confirm, item == device or item == account)

func _ready() -> void:
	layer = 12
	hide()
	add_child(shade)
	shade.color = Color("#050b0cca")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(panel)
	panel.size = Vector2(600, 560)
	panel.add_theme_stylebox_override("panel", get_parent().box(Color("#142120"), GOLD))
	_place(heading, Rect2(26, 15, 548, 46), 28)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", GOLD)
	device.text = "Dispositivo"
	account.text = "Minha conta"
	device.toggle_mode = true
	account.toggle_mode = true
	_place(device, Rect2(24, 75, 270, 58))
	_place(account, Rect2(306, 75, 270, 58))
	device.pressed.connect(_source.bind(false))
	account.pressed.connect(_source.bind(true))
	_place(note, Rect2(28, 140, 544, 60), 19)
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.placeholder_text = "Nome da formação"
	title.max_length = 40
	user.placeholder_text = "Usuário"
	user.max_length = 20
	password.placeholder_text = "Senha"
	password.secret = true
	password.max_length = 128
	_place(title, Rect2(26, 208, 548, 57))
	_place(user, Rect2(26, 214, 548, 60))
	_place(password, Rect2(26, 290, 548, 60))
	title.text_changed.connect(func(_value: String) -> void:
		if replacing:
			note.text = "Digite um novo nome ou escolha um da lista."
		replacing = false
		_update()
	)
	user.text_submitted.connect(func(_value: String) -> void: password.grab_focus())
	password.text_submitted.connect(func(_value: String) -> void: _submit())
	_place(scroll, Rect2(26, 277, 548, 193))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 10
	scroll.add_child(rows)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	rename_button.text = "Renomear"
	delete_button.text = "Excluir"
	_place(rename_button, Rect2(26, 412, 268, 56))
	_place(delete_button, Rect2(306, 412, 268, 56))
	delete_button.add_theme_color_override("font_color", Color("#ffb7a4"))
	rename_button.pressed.connect(_begin_edit.bind(Edit.RENAME))
	delete_button.pressed.connect(_begin_edit.bind(Edit.DELETE))
	_place(original, Rect2(26, 210, 548, 110), 24)
	original.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	original.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	original.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	original.add_theme_color_override("font_color", GOLD)
	_place(new_name, Rect2(26, 326, 548, 58))
	new_name.placeholder_text = "Novo nome"
	new_name.max_length = title.max_length
	new_name.text_changed.connect(func(_value: String) -> void: _update())
	cancel.text = "Cancelar"
	_place(cancel, Rect2(24, 486, 218, 58))
	_place(confirm, Rect2(254, 486, 322, 58))
	cancel.pressed.connect(_cancel)
	confirm.pressed.connect(_submit)
	shade.resized.connect(_layout)
	_layout()

func _layout() -> void:
	panel.scale = Vector2.ONE * minf(shade.size.x / 632, shade.size.y / 592)
	panel.position = (shade.size - panel.size * panel.scale) / 2

func open(for_save: bool) -> void:
	if not GameManager.can_edit() or (for_save and not GameManager.can_save_formation()):
		return
	saving = for_save
	title.clear()
	get_parent().toast.hide()
	show()
	_layout()
	_source(Network.has_session())

func close() -> void:
	revision += 1
	writing = false
	password.clear()
	entries.clear()
	hide()

func _input(event: InputEvent) -> void:
	if visible and not writing and event.is_action_pressed("ui_cancel"):
		_cancel()
		get_viewport().set_input_as_handled()

func _cancel() -> void:
	if editing == Edit.NONE:
		close()
	else:
		editing = Edit.NONE
		note.text = "Escolha uma formação."
		_update()

func _update() -> void:
	cancel.disabled = writing
	device.disabled = writing
	account.disabled = writing
	for row in rows.get_children():
		row.disabled = writing
	var managing := editing != Edit.NONE
	heading.text = "Salvar formação" if saving else "Carregar formação"
	var actions := not managing and not login and not selected.is_empty()
	rename_button.visible = actions
	delete_button.visible = actions
	rename_button.disabled = busy
	delete_button.disabled = busy
	scroll.size.y = (404 if actions else 470) - scroll.position.y
	original.visible = managing
	new_name.visible = editing == Edit.RENAME
	new_name.editable = not busy
	confirm.text = "Entrar" if login else "Substituir" if replacing else "Salvar" if saving else "Usar formação"
	confirm.disabled = busy or (not login and (title.text.strip_edges().is_empty() if saving else selected.is_empty()))
	if managing:
		var renaming := editing == Edit.RENAME
		heading.text = "Renomear formação" if renaming else "Excluir formação"
		confirm.text = "Renomear" if renaming else "Confirmar exclusão"
		var key := new_name.text.strip_edges()
		confirm.disabled = busy or (renaming and (key.is_empty() or key == selected))
	title.visible = saving and not login and not managing
	title.editable = not busy
	user.visible = login
	password.visible = login
	scroll.visible = not login and not managing
	device.set_pressed_no_signal(not cloud)
	account.set_pressed_no_signal(cloud)

func _source(use_account: bool) -> void:
	revision += 1
	var current := revision
	editing = Edit.NONE
	cloud = use_account
	login = cloud and not Network.has_session()
	replacing = false
	selected = ""
	entries.clear()
	for row in rows.get_children():
		rows.remove_child(row)
		row.queue_free()
	scroll.position.y = 277 if saving else 208
	scroll.size.y = 470 - scroll.position.y
	scroll.scroll_vertical = 0
	password.clear()
	user.text = Network.username
	busy = cloud and not login
	_update()
	if login:
		note.text = "Entre para usar suas formações em qualquer dispositivo."
		user.grab_focus()
		return
	if cloud:
		note.text = "Buscando formações de %s…" % Network.username
		var result := await Network.formations()
		if current != revision:
			return
		busy = false
		if not result.ok:
			login = result.get("status") == 401
			note.text = result.message
			_update()
			return
		for entry in result.entries:
			var layout := GameManager.formation.validate(entry.cells)
			if not layout.is_empty():
				entries[entry.name] = layout
	else:
		entries = GameManager.formation.list_local()
	var origin := "Conta de %s" % Network.username if cloud else "Neste dispositivo"
	note.text = origin + (" · Digite um nome ou selecione um da lista." if saving else " · Escolha uma formação.")
	if entries.is_empty() and not saving:
		note.text = origin + " · Nenhuma formação salva."
	var group := ButtonGroup.new()
	for key in entries:
		var row := Button.new()
		row.text = key
		row.tooltip_text = key
		row.clip_text = true
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.custom_minimum_size.y = 58
		row.toggle_mode = true
		row.button_group = group
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.add_theme_font_size_override("font_size", 21)
		row.add_theme_stylebox_override("normal", get_parent().box(Color("#203532"), Color("#465550")))
		row.add_theme_stylebox_override("pressed", get_parent().box(Color("#594a2c"), GOLD))
		row.pressed.connect(_select.bind(key))
		rows.add_child(row)
	_update()

func _select(key: String) -> void:
	if busy or editing != Edit.NONE:
		return
	selected = key
	replacing = false
	if saving:
		title.text = key
	elif GameManager.reserve.size() < 40:
		note.text = "Ao usar esta formação, você substitui as peças no tabuleiro."
	_update()

func _begin_edit(mode: Edit) -> void:
	if busy or not entries.has(selected):
		return
	editing = mode
	replacing = false
	original.text = selected
	new_name.text = selected
	var source := "da conta de %s" % Network.username if cloud else "deste dispositivo"
	note.text = "Digite o novo nome da formação." if mode == Edit.RENAME else "Excluir esta formação %s? Esta ação é permanente." % source
	_update()
	if mode == Edit.RENAME:
		new_name.grab_focus()
		new_name.select_all()

func _commit_edit() -> void:
	var renaming := editing == Edit.RENAME
	var key := new_name.text.strip_edges()
	if renaming and entries.has(key):
		note.text = "Já existe uma formação com este nome."
		return
	var source := selected
	if cloud:
		var current := revision
		var payload := {"name": source, "cells": entries[source], "action": "rename" if renaming else "delete"}
		if renaming:
			payload.newName = key
		busy = true
		writing = true
		_update()
		var result := await Network.formations(payload)
		if not _active(current):
			return
		writing = false
		busy = false
		if not result.ok:
			if result.get("status") == 401:
				editing = Edit.NONE
				login = true
			note.text = result.message
			_update()
			return
	elif not GameManager.formation.edit_local(source, entries[source], key if renaming else null):
		note.text = "Não foi possível alterar a formação. Atualize a lista."
		return
	if saving and title.text == source:
		title.text = key if renaming else ""
	GameManager.notice.emit("Formação renomeada." if renaming else "Formação excluída.")
	await _source(cloud)

func _active(request: int) -> bool:
	return visible and revision == request

func _submit() -> void:
	if busy or confirm.disabled or not GameManager.can_edit():
		return
	if editing != Edit.NONE:
		await _commit_edit()
		return
	var current := revision
	if login:
		busy = true
		note.text = "Entrando…"
		_update()
		var auth := await Network.authenticate("/auth/login", user.text.strip_edges(), password.text, _active.bind(current))
		if current != revision:
			return
		password.clear()
		if auth.ok:
			_source(true)
		else:
			busy = false
			note.text = auth.message
			_update()
		return
	if not saving:
		if GameManager.apply_formation(entries[selected], not cloud and GameManager.formation.recovered):
			close()
		return
	var key := title.text.strip_edges()
	if entries.has(key) and not replacing:
		note.text = "Já existe uma formação com este nome. Deseja substituí-la?"
		replacing = true
		_update()
		return
	if cloud:
		var layout := GameManager.current_formation()
		if layout.is_empty():
			return
		busy = true
		writing = true
		note.text = "Salvando na conta de %s…" % Network.username
		_update()
		var result := await Network.formations({"name": key, "cells": layout, "replace": replacing})
		if current != revision:
			return
		writing = false
		if not result.ok:
			busy = false
			login = result.get("status") == 401
			replacing = result.get("status") == 409
			note.text = result.message
			_update()
			return
		GameManager.notice.emit("Formação salva na conta de %s." % Network.username)
	elif not GameManager.save_formation(key):
		return
	close()
