@tool
extends Node3D

const SURFACE := preload("res://scenes/board/three_d/surface.gdshader")
const WATER := preload("res://scenes/board/three_d/water.gdshader")
const STONES := ["c6b491", "b8aa8b", "aaa588", "cdbd9f", "a7a383", "beb092"]
const WOOD := Color("76482e")
const STEEL := Color("625d54")
const BRASS := Color("be8746")
const CORNERS := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]

@export_range(0.11, 0.25) var tile_height := 0.16
@export_range(0.03, 0.1) var lake_depth := 0.075
@export_range(0.0, 1.0) var weathering := 0.85
@export var water_animation := true
@export var show_moss := true
@export var variation_seed := 1944
@export_tool_button("Regenerar tabuleiro") var regenerate = rebuild

var rng := RandomNumberGenerator.new()
var batches: Array[SurfaceTool] = []

func _ready() -> void:
	rebuild()

static func cell_center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - 4.5, 0, cell.y - 4.5)

func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	rng.seed = variation_seed
	var noise := FastNoiseLite.new()
	noise.frequency = 0.033
	noise.fractal_octaves = 6
	var image := noise.get_seamless_image(512, 512, false, false, 0.2, true)
	image.generate_mipmaps()
	var grain := ImageTexture.create_from_image(image)
	for i in 4:
		var material := ShaderMaterial.new()
		material.shader = SURFACE
		material.set_shader_parameter("grain", grain)
		material.set_shader_parameter("wear", weathering)
		material.set_shader_parameter("substrate", i)
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_smooth_group(-1)
		batch.set_material(material)
		batches.append(batch)
	var flooded := {}
	for lake: Rect2i in BoardLogic.LAKES:
		for x in range(lake.position.x, lake.end.x):
			for z in range(lake.position.y, lake.end.y):
				flooded[Vector2i(x, z)] = true
		_lake(cell_center(lake.position) + Vector3(0.5, 0, 0.5), grain)
	for z in 10:
		for x in 10:
			var cell := Vector2i(x, z)
			if cell in flooded:
				continue
			_block(0, cell_center(cell), Vector3(0.98, tile_height, 0.98), Color(STONES[rng.randi_range(0, 5)]), 0.024)
	_frame()
	for i in batches.size():
		var mesh := MeshInstance3D.new()
		mesh.name = ["Stone", "Oak", "Hardware", "Banks"][i]
		batches[i].generate_normals()
		batches[i].index()
		mesh.mesh = batches[i].commit()
		add_child(mesh)
	batches.clear()

func _face(id: int, points: Array, color: Color) -> void:
	var batch := batches[id]
	for index in ([0, 1, 2] if points.size() == 3 else [0, 1, 2, 0, 2, 3]):
		batch.set_color(color)
		batch.set_uv((CORNERS[index] + Vector2.ONE) * 0.5)
		batch.add_vertex(points[index])

# Flat tops share a common plane. Bevels and sides lie below it.
func _block(id: int, top: Vector3, size: Vector3, color: Color, bevel: float) -> void:
	var inner := []
	var rim := []
	var bottom := []
	for corner in CORNERS:
		var p := top + Vector3(corner.x * size.x, 0, corner.y * size.z) * 0.5
		inner.append(p - Vector3(corner.x, 0, corner.y) * bevel)
		rim.append(p - Vector3.UP * bevel)
		bottom.append(p - Vector3.UP * size.y)
	_face(id, inner, color)
	for i in 4:
		var j := (i + 1) % 4
		_face(id, [inner[i], rim[i], rim[j], inner[j]], color.lightened(0.11))
		_face(id, [rim[i], bottom[i], bottom[j], rim[j]], color.darkened(0.28))
	bottom.reverse()
	_face(id, bottom, color.darkened(0.35))

func _stone(id: int, center: Vector3, radius: float, height: float, color: Color) -> void:
	var lower := []
	var upper := []
	for i in 8:
		var d := Vector3(cos(i * PI/4), 0, sin(i * PI/4)) * radius
		if id == 3:
			d *= rng.randf_range(0.72, 1.0)
		lower.append(center + d)
		upper.append(center + d * 0.68 + Vector3.UP * height * 0.76)
	for i in 8:
		var j := (i + 1) % 8
		_face(id, [upper[i], lower[i], lower[j], upper[j]], color)
		_face(id, [upper[i], upper[j], center + Vector3.UP * height], color.lightened(0.08))

func _frame() -> void:
	_block(1, Vector3.DOWN * tile_height, Vector3(10.74, 0.38, 10.74), WOOD.darkened(0.45), 0.028)
	for i in 4:
		var out := Vector3.RIGHT.rotated(Vector3.UP, PI / 2 * i).round()
		var along := out.cross(Vector3.UP)
		for rail in [[5.195, 0.39, 0.012, WOOD, 1], [5.049, 0.098, 0.042, STEEL, 2], [5.326, 0.126, 0.052, STEEL, 2]]:
			var size := out.abs() * float(rail[1]) + along.abs() * 10 + Vector3.UP * (tile_height + float(rail[2]))
			_block(rail[4], out * float(rail[0]) + Vector3.UP * float(rail[2]), size, rail[3], 0.013)
		_block(2, out * 5.365 - Vector3.UP * (tile_height + 0.21),
			out.abs() * 0.044 + along.abs() * 10.74 + Vector3.UP * 0.075, STEEL, 0.009)
		for k in range(-6, 7):
			var pos := out * 5.325 + along * k * 0.74
			if k % 4 == 0:
				_block(2, pos + Vector3.UP * 0.074, out.abs() * 0.15 + along.abs() * 0.38 + Vector3.UP * 0.11, BRASS, 0.01)
				for side in [-1, 1]:
					_stone(2, pos + along * side * 0.12 + Vector3.UP * 0.074, 0.035, 0.026, STEEL)
			else:
				_stone(2, pos + Vector3.UP * 0.052, 0.037, 0.028, BRASS)
		var corner := (out + along) * 5.195
		_block(2, corner + Vector3.UP * 0.09, Vector3(0.41, 0.33, 0.41), BRASS, 0.024)
		_stone(2, corner + Vector3.UP * 0.09, 0.104, 0.033, STEEL)
		_stone(2, corner + Vector3.UP * 0.123, 0.065, 0.028, BRASS)
		for axis in [along, out]:
			_block(2, corner - axis * 0.38 + Vector3.UP * 0.09, Vector3(0.39, 0.086, 0.39) - axis.abs() * 0.04, BRASS, 0.014)
			_stone(2, corner - axis * 0.46 + Vector3.UP * 0.09, 0.042, 0.029, STEEL)

func _lake(center: Vector3, grain: Texture2D) -> void:
	var lake := MeshInstance3D.new()
	lake.name = "LeftLake" if center.x < 0 else "RightLake"
	lake.mesh = PlaneMesh.new()
	var water := ShaderMaterial.new()
	water.shader = WATER
	water.set_shader_parameter("grain", grain)
	water.set_shader_parameter("speed", 1.0 if water_animation else 0.0)
	lake.material_override = water
	lake.position = center + Vector3.DOWN * lake_depth
	add_child(lake)
	for i in 4:
		var out := Vector3.RIGHT.rotated(Vector3.UP, PI / 2 * i).round()
		var along := out.cross(Vector3.UP)
		for k in range(-6, 7):
			var r := rng.randf_range(0.066, 0.158)
			var p := center + out * (1.0 - r - 0.085 * pow(absf(k / 6.0), 5)) + along * k * 0.135
			_stone(3, p + Vector3.DOWN * 0.104, r, rng.randf_range(0.103, 0.166), Color(STONES[rng.randi_range(0, 5)]).darkened(0.37))
			if show_moss and rng.randf() < 0.29:
				_stone(3, p - out * 0.055, r * 0.71, 0.048, Color("687037"))
				for blade in 7:
					var base := p + along * rng.randf_range(-0.05, 0.05)
					var tip := base + Vector3.UP * rng.randf_range(0.12, 0.28) - out * rng.randf_range(0.02, 0.15)
					var side := along * 0.016
					for signum in [-1, 1]:
						_face(3, [base - side * signum, base + side * signum, tip], Color("92934a"))
