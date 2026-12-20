extends RefCounted

const LOGO := preload("res://assets/logo.png")
const FRAME := preload("res://assets/moldura_1.png")
const STRIP := preload("res://assets/moldura_2.png")
const BUTTONS := preload("res://assets/botoes.png")

static func image(parent: Node, texture: Texture2D, bounds: Rect2) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.position = bounds.position
	art.size = bounds.size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	return art

static func wordmark(parent: Node, bounds: Rect2) -> TextureRect:
	var crop := AtlasTexture.new()
	crop.atlas = LOGO
	crop.region = Rect2(0, 388, 1448, 308)
	crop.filter_clip = true
	return image(parent, crop, bounds)

static func button(item: Button, primary := false, choice := false) -> void:
	# The center strip is stretchable. Keep the end caps and rivets intact.
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var column := 1 if primary else 0
		var pressed: bool = state in ["pressed", "hover_pressed"]
		if state == "hover":
			column = 1
		elif pressed:
			column = 1 if choice else 2
		elif state == "disabled":
			column = 3
		var style := StyleBoxTexture.new()
		style.texture = BUTTONS
		style.region_rect = Rect2([51, 370, 689, 1009][column], 477, 284, 66)
		style.texture_margin_left = 19
		style.texture_margin_right = 19
		style.set_content_margin_all(0)
		if state == "hover" or state == "hover_pressed":
			style.modulate_color = Color(1.18, 1.16, 1.08)
		elif column == 0:
			style.modulate_color = Color(0.85, 0.9, 0.94)
		elif state == "disabled":
			style.modulate_color = Color(0.66, 0.66, 0.66)
		item.add_theme_stylebox_override(state, style)
		var key: String = "font_color" if state == "normal" else "font_" + state + "_color"
		item.add_theme_color_override(key, Color("#b4b1a5") if state == "disabled" else Color("#fff7dc"))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_corner_radius_all(7)
	focus.set_border_width_all(2)
	focus.border_color = Color("#ffe097")
	item.add_theme_stylebox_override("focus", focus)
	item.add_theme_color_override("font_focus_color", Color("#fff7dc"))
	item.add_theme_color_override("font_outline_color", Color("#15150ee0"))
	item.add_theme_constant_override("outline_size", 4)
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
