class_name PieceView
extends Panel

const SHEET := preload("res://assets/peças.png")
const BLUE := Color("#387ec0")
const RED := Color("#bd4439")
var data: PieceData

static func portrait(piece: PieceData) -> AtlasTexture:
	var index := 10 - piece.special_type if piece.rank > 0 else piece.special_type - 1
	var atlas := AtlasTexture.new()
	atlas.atlas = SHEET
	atlas.region = Rect2(34 + index % 4 * 242, [48, 391, 724][floori(index / 4.0)], 228, 260)
	atlas.filter_clip = true
	return atlas

func setup(piece: PieceData, show_face := false) -> void:
	data = piece
	var color := BLUE if piece.team == PieceData.Team.BLUE else RED
	var frame := StyleBoxFlat.new()
	frame.bg_color = color.darkened(0.48)
	frame.set_corner_radius_all(6)
	frame.set_border_width_all(3)
	frame.border_color = color.lightened(0.15)
	frame.shadow_size = 3
	frame.shadow_offset = Vector2(0, 2)
	add_theme_stylebox_override("panel", frame)
	$Portrait.texture = portrait(piece)
	$Badge.text = piece.badge
	var badge := StyleBoxFlat.new()
	badge.bg_color = color.darkened(0.32)
	badge.set_corner_radius_all(4)
	$Badge.add_theme_stylebox_override("normal", badge)
	$Marker.add_theme_stylebox_override("normal", badge)
	$Marker.text = PieceData.MARKS[piece.suspicion]
	_face(show_face or piece.team == PieceData.Team.BLUE or piece.is_revealed)

func _face(front: bool) -> void:
	$Portrait.visible = front
	$Badge.visible = front
	$Fog.visible = not front
	$Marker.visible = not front and data.suspicion != 0

func flip_reveal(revealed: bool) -> void:
	var width := scale.x
	var tween := create_tween()
	tween.tween_property(self, "scale:x", 0.0, 0.1)
	tween.tween_callback(_face.bind(revealed))
	tween.tween_property(self, "scale:x", width, 0.1)
