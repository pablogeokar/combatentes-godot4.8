@tool
extends Node3D

const COMPASS := preload("res://assets/models/compass.glb")
const SURFACE := preload("res://scenes/board/three_d/surface.gdshader")
const WATER := preload("res://scenes/board/three_d/water.gdshader")
const BANK := preload("res://scenes/board/three_d/bank.gdshader")
const SAND_COLOR := preload("res://assets/textures/terrain/coast_sand_01_color.jpg")
const SAND_NORMAL := preload("res://assets/textures/terrain/coast_sand_01_normal.jpg")
const GRASS_COLOR := preload("res://assets/textures/terrain/grass004_color.jpg")
const GRASS_NORMAL := preload("res://assets/textures/terrain/grass004_normal.jpg")
# Meia largura da água em relação ao lago; o restante vira margem de areia e grama.
const WATER_EDGE := 0.68
const STONES := ["c6b491", "b8aa8b", "aaa588", "cdbd9f", "a7a383", "beb092"]
const WOOD := Color("61341f")
const STEEL := Color("393e3c")
const BRASS := Color("c3914e")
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
			_slab(cell_center(cell), Color(STONES[rng.randi_range(0, 5)]))
	_frame()
	for i in batches.size():
		var mesh := MeshInstance3D.new()
		mesh.name = ["Stone", "Oak", "Hardware", "Banks"][i]
		batches[i].generate_normals()
		batches[i].index()
		mesh.mesh = batches[i].commit()
		add_child(mesh)
	batches.clear()

# Chamfered limestone with continuous top UVs for the engraved border.
func _slab(center: Vector3, color: Color) -> void:
	var rim: Array[Vector3] = []
	for i in 4:
		var corner: Vector2 = CORNERS[i]
		var cut := 0.059 + 0.012 * sin(center.x * 9 + center.z * 12 + i)
		for neighbor in [(i + 3) % 4, (i + 1) % 4]:
			var v := corner.lerp(CORNERS[neighbor], cut)
			rim.append(Vector3(v.x, 0, v.y) * 0.49)
	for i in 8:
		var a := rim[i]
		var b := rim[(i + 1) % 8]
		for v in [Vector3.ZERO, a * 0.944, b * 0.944]:
			batches[0].set_color(color)
			batches[0].set_uv(Vector2(v.x, v.z) / (0.98 * 0.944) + Vector2.ONE * 0.5)
			batches[0].add_vertex(center + v)
		var lo := center + Vector3.DOWN * 0.026
		_face(0, [center + a * 0.944, lo + a, lo + b, center + b * 0.944], color.lightened(0.14))
		var foot := center + Vector3.DOWN * tile_height
		_face(0, [lo + a, foot + a, foot + b, lo + b], color.darkened(0.35))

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
	# Batch the four Blender inlays with the other hardware.
	var ornament := COMPASS.instantiate()
	var rose := (ornament.get_child(0) as MeshInstance3D).mesh.surface_get_arrays(0)
	var positions: PackedVector3Array = rose[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = rose[Mesh.ARRAY_COLOR]
	ornament.free()
	_block(1, Vector3.DOWN * tile_height, Vector3(10.74, 0.38, 10.74), WOOD.darkened(0.45), 0.028)
	for i in 4:
		var out := Vector3.RIGHT.rotated(Vector3.UP, PI / 2 * i).round()
		var along := out.cross(Vector3.UP)
		for rail in [[5.195, 0.39, 0.012, WOOD, 1], [5.049, 0.098, 0.042, STEEL, 2], [5.326, 0.126, 0.052, STEEL, 2]]:
			var size := out.abs() * float(rail[1]) + along.abs() * 10 + Vector3.UP * (tile_height + float(rail[2]))
			_block(rail[4], out * float(rail[0]) + Vector3.UP * float(rail[2]), size, rail[3], 0.013)
		_block(2, out * 5.365 - Vector3.UP * (tile_height + 0.21),
			out.abs() * 0.044 + along.abs() * 10.74 + Vector3.UP * 0.075, STEEL, 0.009)
		# Thin brass stringers and cell-aligned markers set into the walnut.
		for radius in [5.027, 5.118, 5.244, 5.36]:
			var height := 0.057 if radius > 5.3 else (0.047 if radius < 5.1 else 0.017)
			_block(2, out * radius + Vector3.UP * height,
				out.abs() * 0.018 + along.abs() * 9.35 + Vector3.UP * 0.01, BRASS, 0.003)
		for k in range(-4, 5):
			var point := out * 5.18 + along * k + Vector3.UP * 0.016
			var width := 0.16 if k == 0 else 0.083
			_face(2, [point - out * 0.06, point - along * width, point + out * 0.06, point + along * width], BRASS)
			_stone(2, point, 0.027, 0.013, STEEL)
		for k in range(-4, 5, 2):
			var pos := out * 5.325 + along * k
			_block(2, pos + Vector3.UP * 0.074, out.abs() * 0.15 + along.abs() * 0.38 + Vector3.UP * 0.11, BRASS, 0.01)
			_block(2, pos - out * 0.006 + Vector3.UP * 0.058,
				out.abs() * 0.165 + along.abs() * 0.15 + Vector3.UP * (tile_height + 0.36), STEEL, 0.01)
			for side in [-1, 1]:
				_stone(2, pos + along * side * 0.12 + Vector3.UP * 0.074, 0.035, 0.026, STEEL)
				_stone(2, pos + along * side * 0.5 + Vector3.UP * 0.052, 0.032, 0.02, BRASS)
		var corner := (out + along) * 5.195
		_block(2, corner + Vector3.UP * 0.09, Vector3(0.41, 0.33, 0.41), BRASS, 0.024)
		for idx in rose[Mesh.ARRAY_INDEX]:
			batches[2].set_color(colors[idx])
			batches[2].set_uv(Vector2.ZERO)
			batches[2].add_vertex(corner + Vector3.UP * 0.09 + positions[idx])
		for axis in [along, out]:
			_block(2, corner - axis * 0.37 + Vector3.UP * 0.09, Vector3(0.39, 0.086, 0.39) - axis.abs() * 0.06, BRASS, 0.014)
			_stone(2, corner - axis * 0.46 + Vector3.UP * 0.09, 0.042, 0.029, STEEL)

func _lake(center: Vector3, grain: Texture2D) -> void:
	var lake := MeshInstance3D.new()
	lake.name = "LeftLake" if center.x < 0 else "RightLake"
	var surface := PlaneMesh.new()
	surface.size = Vector2.ONE * 2.0 * WATER_EDGE
	lake.mesh = surface
	var water := ShaderMaterial.new()
	water.shader = WATER
	water.set_shader_parameter("grain", grain)
	water.set_shader_parameter("speed", 1.0 if water_animation else 0.0)
	lake.material_override = water
	lake.position = center + Vector3.DOWN * lake_depth
	add_child(lake)
	_bank(center, grain)
	for i in 4:
		var out := Vector3.RIGHT.rotated(Vector3.UP, PI / 2 * i).round()
		var along := out.cross(Vector3.UP)
		for k in range(-6, 7):
			var r := rng.randf_range(0.066, 0.158)
			# Pedras na linha d'água, deixando à mostra a areia e a grama atrás delas.
			var p := center + out * (WATER_EDGE + 0.45 * r - 0.085 * pow(absf(k / 6.0), 5)) + along * k * 0.108
			_stone(3, p + Vector3.DOWN * 0.104, r, rng.randf_range(0.103, 0.166), Color(STONES[rng.randi_range(0, 5)]).darkened(0.37))
			if show_moss and rng.randf() < 0.29:
				_stone(3, p - out * 0.055, r * 0.71, 0.048, Color("687037"))
				for blade in 7:
					var base := p + along * rng.randf_range(-0.05, 0.05)
					var tip := base + Vector3.UP * rng.randf_range(0.12, 0.28) - out * rng.randf_range(0.02, 0.15)
					var side := along * 0.016
					for signum in [-1, 1]:
						_face(3, [base - side * signum, base + side * signum, tip], Color("92934a"))
	# Use a separate seed so shoreline details do not change the paving.
	var previous_state := rng.state
	rng.seed = variation_seed + int(center.x) + 29
	for corner: Vector2 in CORNERS:
		var dir := Vector3(corner.x, 0, corner.y)
		var bank := lake.position + Vector3.UP * 0.005
		var x := Vector3.RIGHT * corner.x
		var z := Vector3.BACK * corner.y
		var rim := [bank + dir, bank + dir - x * 0.36, bank + dir - z * 0.36]
		if corner.x != corner.y:
			rim.reverse()
		_face(3, rim, Color("635d43"))
		var rock := center + dir * (WATER_EDGE + 0.1) + Vector3.DOWN * 0.113
		_stone(3, rock, 0.14, 0.205, Color("68624f"))
		_stone(3, rock - dir * 0.097, 0.12, 0.142, Color("887960"))
		if show_moss and corner.x * corner.y == signf(center.x):
			var pool := lake.position + Vector3.UP * 0.008
			var side := dir.cross(Vector3.UP)
			_lily(pool + dir * 0.45, 0.12, true)
			_lily(pool + dir * 0.4 + side * 0.14, 0.08, false)
			_lily(pool + dir * 0.44 - side * 0.13, 0.062, false)
			for k in range(-1, 2):
				var base: Vector3 = rock - dir * 0.093 + side * k * 0.057 + Vector3.UP * 0.083
				var tip := base + Vector3.UP * (0.25 - 0.048 * k) - dir * 0.046
				for axis in [Vector3.RIGHT, Vector3.BACK]:
					for face in [-1, 1]:
						var w: Vector3 = axis * 0.009 * face
						_face(3, [base - w, base + w, tip + w, tip - w], Color("647339"))
						var head := tip + Vector3.UP * 0.076
						_face(3, [tip - 2*w, tip + 2*w, head + w, head - w], Color("884320"))
	rng.state = previous_state

# Rampa entre a água e as casas vizinhas, com areia embaixo e grama em cima.
func _bank(center: Vector3, grain: Texture2D) -> void:
	var material := ShaderMaterial.new()
	material.shader = BANK
	material.set_shader_parameter("sand_color", SAND_COLOR)
	material.set_shader_parameter("sand_normal", SAND_NORMAL)
	material.set_shader_parameter("grass_color", GRASS_COLOR)
	material.set_shader_parameter("grass_normal", GRASS_NORMAL)
	material.set_shader_parameter("grain", grain)
	material.set_shader_parameter("water_edge", WATER_EDGE)
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(material)
	const STEPS := 32
	var inner := WATER_EDGE - 0.05
	for i in STEPS:
		for j in STEPS:
			var quad: Array[Vector2] = []
			for corner in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				quad.append(corner / STEPS * 2.0 - Vector2.ONE)
			# Só a faixa da margem; o fundo fica escondido pela água.
			if quad.all(func(q: Vector2) -> bool: return maxf(absf(q.x), absf(q.y)) < inner):
				continue
			for index in [0, 1, 2, 0, 2, 3]:
				var q: Vector2 = quad[index]
				var d := maxf(absf(q.x), absf(q.y))
				var rise := smoothstep(WATER_EDGE - 0.03, 0.985, d)
				var ripple := 0.004 * sin(q.x * 17.0 + center.x) * sin(q.y * 13.0) * rise
				var height := -lake_depth - 0.016 + (lake_depth - 0.002) * rise + ripple
				batch.set_uv(q)
				batch.add_vertex(center + Vector3(q.x, height, q.y))
	batch.generate_normals()
	batch.index()
	var bank := MeshInstance3D.new()
	bank.name = "LeftBank" if center.x < 0 else "RightBank"
	bank.mesh = batch.commit()
	add_child(bank)

func _lily(p: Vector3, radius: float, flower: bool) -> void:
	for i in 13:
		var a := Vector3.RIGHT.rotated(Vector3.DOWN, i * TAU / 14)
		var b := Vector3.RIGHT.rotated(Vector3.DOWN, (i + 1) * TAU / 14)
		_face(3, [p, p + a * radius, p + b * radius], Color("54723e") if i % 2 else Color("617e42"))
	if flower:
		for i in 8:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8)
			var mid := p + axis * 0.043 + Vector3.UP * 0.02
			var edge := axis.cross(Vector3.UP) * 0.023
			var tip := p + axis * 0.073 + Vector3.UP * (0.046 + 0.015 * (i % 2))
			_face(3, [p, mid - edge, tip, mid + edge], Color("fff3d3"))
		_stone(3, p, 0.029, 0.038, Color("ecab30"))
