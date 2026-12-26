extends Node
# Autoload "WebTextInput": teclado nativo para campos de texto na versão Web em telas de toque.
#
# Navegadores móveis (principalmente o Safari do iOS) só abrem o teclado quando um <input>
# recebe foco dentro do próprio toque do usuário. O Godot trata o toque no quadro seguinte,
# fora desse gesto, e ainda devolve o foco ao canvas a cada toque. Por isso o teclado virtual
# do Godot falha em algumas telas. A solução aqui é posicionar um <input> HTML invisível
# exatamente sobre cada LineEdit registrado: o toque acerta o elemento HTML, o navegador
# abre o teclado nativo e o texto digitado é copiado para o LineEdit.
const SETUP_JS := """
(function () {
	if (window.godotTextInputs) return;
	const style = document.createElement('style');
	style.textContent = '.godot-text-input{position:fixed;z-index:10;box-sizing:border-box;margin:0;padding:0 8px;border:0;outline:none;' +
		'background:transparent;color:transparent;caret-color:transparent;font-size:16px;' +
		'-webkit-appearance:none;appearance:none;-webkit-tap-highlight-color:transparent;}' +
		'.godot-text-input::selection{background:transparent;}';
	document.head.appendChild(style);
	const canvas_scale = function () {
		const canvas = document.getElementById('canvas');
		return canvas.getBoundingClientRect().width / Math.max(1, canvas.width);
	};
	window.godotTextInputs = {
		ratio: function () {
			const canvas = document.getElementById('canvas');
			const rect = canvas.getBoundingClientRect();
			return rect.left + ',' + rect.top + ',' + (rect.width / Math.max(1, canvas.width));
		},
		keyboardHeight: function () {
			const vv = window.visualViewport;
			if (!vv) return 0;
			return Math.max(0, window.innerHeight - vv.height - vv.offsetTop) / (canvas_scale());
		},
	};
	// O cursor nativo é invisível: depois de cada toque, manda para o fim do texto.
	const toEnd = function (evt) {
		const e = evt.target;
		if (!e.classList || !e.classList.contains('godot-text-input')) return;
		setTimeout(function () { const n = e.value.length; e.setSelectionRange(n, n); }, 0);
	};
	['focus', 'click', 'touchend', 'mouseup'].forEach(function (name) { document.addEventListener(name, toEnd, true); });
	// O Safari rola a página para mostrar o campo focado; o canvas é fixo, então desfaz a rolagem.
	window.addEventListener('scroll', function () { window.scrollTo(0, 0); });
})();
"""
var enabled := false
var _fields: Array[Dictionary] = []
var _next_id := 0
# Campo HTML em edição (na Web o LineEdit não recebe foco: o Godot ativaria o IME e
# roubaria o foco do <input>). Fora da Web, use o foco normal do Godot.
var active: LineEdit
func _ready() -> void:
	if OS.has_feature("web"):
		enabled = bool(JavaScriptBridge.eval("('ontouchstart' in window) || navigator.maxTouchPoints > 0", true))
	if enabled:
		JavaScriptBridge.eval(SETUP_JS, true)
	process_mode = Node.PROCESS_MODE_ALWAYS
# Liga o LineEdit a um <input> nativo. Use autocomplete "username", "current-password" etc.
func attach(edit: LineEdit, autocomplete := "off") -> void:
	if not enabled:
		return
	# O teclado do Godot disputaria o foco com o elemento HTML.
	edit.virtual_keyboard_enabled = false
	var id := "godot-text-%d" % _next_id
	_next_id += 1
	var element: JavaScriptObject = JavaScriptBridge.get_interface("document").createElement("input")
	element.id = id
	element.className = "godot-text-input"
	element.type = "password" if edit.secret else "text"
	element.setAttribute("autocomplete", autocomplete)
	element.setAttribute("autocapitalize", "off")
	element.setAttribute("autocorrect", "off")
	element.setAttribute("spellcheck", "false")
	element.setAttribute("enterkeyhint", "go" if edit.secret else "next")
	if edit.max_length > 0:
		element.maxLength = edit.max_length
	element.style.display = "none"
	JavaScriptBridge.get_interface("document").body.appendChild(element)
	var field := {"edit": edit, "element": element, "rect": Rect2(), "shown": false, "text": edit.text, "editable": true}
	field.on_input = JavaScriptBridge.create_callback(func(_args: Array) -> void:
		if not is_instance_valid(edit):
			return
		edit.text = str(element.value)
		edit.caret_column = edit.text.length()
		field.text = edit.text
		edit.text_changed.emit(edit.text)
	)
	field.on_key = JavaScriptBridge.create_callback(func(args: Array) -> void:
		var event: JavaScriptObject = args[0]
		if str(event.key) == "Enter" and is_instance_valid(edit):
			event.preventDefault()
			element.blur()
			edit.text_submitted.emit(edit.text)
	)
	field.on_focus = JavaScriptBridge.create_callback(func(_args: Array) -> void:
		if is_instance_valid(edit):
			active = edit
			_paint(edit, true)
	)
	field.on_blur = JavaScriptBridge.create_callback(func(_args: Array) -> void:
		if active == edit:
			active = null
		if is_instance_valid(edit):
			_paint(edit, false)
	)
	element.addEventListener("input", field.on_input)
	element.addEventListener("keydown", field.on_key)
	element.addEventListener("focus", field.on_focus)
	element.addEventListener("blur", field.on_blur)
	_fields.append(field)
	edit.tree_exiting.connect(_detach.bind(edit))
# Mostra o estilo de foco sem dar foco real ao LineEdit.
func _paint(edit: LineEdit, focused: bool) -> void:
	if focused:
		edit.set_meta("web_normal_style", edit.get_theme_stylebox("normal"))
		edit.add_theme_stylebox_override("normal", edit.get_theme_stylebox("focus"))
	elif edit.has_meta("web_normal_style"):
		edit.add_theme_stylebox_override("normal", edit.get_meta("web_normal_style"))
		edit.remove_meta("web_normal_style")
# Campo em edição: o <input> ativo na Web, ou o LineEdit com foco nas outras plataformas.
func editing(viewport: Viewport) -> LineEdit:
	if enabled:
		return active if is_instance_valid(active) else null
	return viewport.gui_get_focus_owner() as LineEdit
func _detach(edit: LineEdit) -> void:
	for field in _fields.duplicate():
		if field.edit == edit:
			field.element.remove()
			_fields.erase(field)
# Retângulo do controle em pixels da janela (inclui a escala do stretch "canvas_items").
static func window_rect(control: Control) -> Rect2:
	var final := control.get_viewport().get_final_transform()
	return final * control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
# Altura do teclado em pixels da janela (0 se fechado).
func keyboard_height() -> float:
	if enabled:
		return float(JavaScriptBridge.eval("window.godotTextInputs.keyboardHeight()", true))
	if OS.has_feature("mobile"):
		return float(DisplayServer.virtual_keyboard_get_height())
	return 0.0
# Foca o campo (na Web, o <input> nativo). Chamado dentro de um evento do teclado,
# como o Enter do campo anterior, o navegador mantém o teclado aberto.
func focus(edit: LineEdit) -> void:
	if not enabled:
		edit.grab_focus()
	else:
		for field in _fields:
			if field.edit == edit:
				field.element.style.display = "block"
				field.shown = true
				field.element.focus()
func is_editing(edit: LineEdit) -> bool:
	if not enabled:
		return edit.has_focus()
	for field in _fields:
		if field.edit == edit:
			return JavaScriptBridge.eval("document.activeElement && document.activeElement.id === '%s'" % field.element.id, true)
	return false
func blur_all() -> void:
	if enabled:
		JavaScriptBridge.eval("document.activeElement && document.activeElement.blur && document.activeElement.blur()", true)
func _process(_delta: float) -> void:
	if not enabled or _fields.is_empty():
		return
	# JavaScriptBridge.eval só converte tipos simples; por isso o retorno vem como texto.
	var origin := str(JavaScriptBridge.eval("window.godotTextInputs.ratio()", true)).split(",")
	if origin.size() != 3:
		return
	var offset := Vector2(origin[0].to_float(), origin[1].to_float())
	var scale := origin[2].to_float()
	# Em tela cheia só o canvas aparece; os campos HTML ficariam escondidos atrás dele.
	var any_visible := false
	for field in _fields:
		if is_instance_valid(field.edit) and field.edit.is_visible_in_tree() and field.edit.editable:
			any_visible = true
	if any_visible:
		JavaScriptBridge.eval("document.fullscreenElement && document.exitFullscreen && document.exitFullscreen()", true)
	for field in _fields:
		var edit: LineEdit = field.edit
		var element: JavaScriptObject = field.element
		var show := is_instance_valid(edit) and edit.is_visible_in_tree() and edit.editable
		if show != field.shown:
			field.shown = show
			element.style.display = "block" if show else "none"
			if not show:
				element.blur()
		if not show:
			continue
		var box := window_rect(edit)
		var css := Rect2(offset + box.position * scale, box.size * scale)
		if not css.is_equal_approx(field.rect):
			field.rect = css
			element.style.left = "%fpx" % css.position.x
			element.style.top = "%fpx" % css.position.y
			element.style.width = "%fpx" % css.size.x
			element.style.height = "%fpx" % css.size.y
		# O jogo também altera o texto (ex.: limpar a senha); mantém o <input> igual.
		if edit.text != field.text:
			field.text = edit.text
			element.value = edit.text
