extends RefCounted

# Build each casting once per board. All copies share one indexed mesh and material.
const SENTINEL := preload("res://assets/models/sentinel.glb")
const P := PieceData.PieceType
const INK := Color("171923")
const LEATHER := Color("513526")
const BRONZE := Color("b27c3f")
const GOLD := Color("ffce69")
const STEEL := Color("9ba7ac")
const BLUE := Color("2a547b")
const RED := Color("993c31")
const SKIN := Color("d59666")
const WHITE := Color("f1dfb5")

var cache := {}
var material := StandardMaterial3D.new()
var ball := SphereMesh.new()
var box := BoxMesh.new()
var cylinder := CylinderMesh.new()
var rod := CylinderMesh.new()
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

func _init() -> void:
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.52
	material.metallic = 0.14
	ball.radial_segments = 12
	ball.rings = 6
	cylinder.radial_segments = 20
	cylinder.height = 1.0
	rod.radial_segments = 8
	rod.height = 1.0

func model(piece: PieceData) -> ArrayMesh:
	var kind := 0 if piece.team == PieceData.Team.RED else int(piece.special_type)
	if cache.has(kind):
		return cache[kind]
	# Never use a hidden unit's rank or special type to choose its silhouette.
	if kind == 0:
		var scene := SENTINEL.instantiate()
		var statue := scene.get_node("Sentinela") as MeshInstance3D
		cache[kind] = statue.mesh
		scene.free()
		return cache[kind]
	_disc(0.035, 0.39, 0.07, INK)
	_disc(0.076, 0.38, 0.026, BRONZE)
	_disc(0.103, 0.36, 0.04, BLUE)
	_disc(0.126, 0.3, 0.018, INK.lightened(0.08))
	match kind:
		P.BOMB: _bomb()
		P.FLAG: _flag()
		_: _soldier(kind, BLUE)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	mesh.resource_name = PieceData.NAMES[kind]
	cache[kind] = mesh
	vertices = PackedVector3Array()
	normals = PackedVector3Array()
	colors = PackedColorArray()
	indices = PackedInt32Array()
	return mesh

func _part(shape: PrimitiveMesh, center: Vector3, dimensions: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	var source := shape.get_mesh_arrays()
	var offset := vertices.size()
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var directions: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	for i in points.size():
		vertices.append(center + basis * (points[i] * dimensions))
		normals.append((basis * (directions[i] / dimensions)).normalized())
		colors.append(color)
	for index in source[Mesh.ARRAY_INDEX]:
		indices.append(offset + index)

func _disc(y: float, radius: float, height: float, color: Color) -> void:
	_part(cylinder, Vector3.UP * y, Vector3(radius * 2, height, radius * 2), color)

func _rod(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var basis := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	_part(rod, (a + b) / 2, Vector3(width, a.distance_to(b), width), color, basis)

func _bomb() -> void:
	_part(ball, Vector3.UP * 0.39, Vector3.ONE * 0.53, INK.lightened(0.05))
	_disc(0.4, 0.269, 0.047, BRONZE)
	_disc(0.65, 0.092, 0.09, BRONZE)
	_rod(Vector3.UP * 0.68, Vector3(0.12, 0.79, 0), 0.042, LEATHER)
	_part(ball, Vector3(0.12, 0.79, 0), Vector3.ONE * 0.09, Color("ff6524"))

func _flag() -> void:
	_disc(0.19, 0.21, 0.12, BRONZE)
	_disc(0.28, 0.13, 0.08, GOLD)
	var foot := Vector3(-0.17, 0.19, 0)
	_rod(foot, foot + Vector3.UP * 0.85, 0.047, GOLD)
	_part(ball, foot + Vector3.UP * 0.86, Vector3.ONE * 0.1, GOLD)
	for i in 10:
		var center := Vector3(-0.14 + i * 0.054, 0.8 - i * 0.006, 0.07 * sin(i * 0.66))
		var turn := Basis(Vector3.UP, -0.7 * cos(i * 0.66))
		_part(box, center, Vector3(0.076, 0.34, 0.035), BLUE, turn)
		_part(box, center, Vector3(0.076, 0.069, 0.046), WHITE, turn)
		_part(box, center - Vector3.UP * 0.16, Vector3(0.076, 0.03, 0.041), GOLD, turn)

func _soldier(kind: int, team: Color) -> void:
	var hood := kind == P.SPY
	var officer := kind >= P.LIEUTENANT
	var coat := team.darkened(0.45) if hood or officer else team
	if kind >= P.GENERAL:
		coat = INK
	if kind >= P.MAJOR:
		var cape := Color("753336") if kind == P.MARSHAL else coat
		_part(ball, Vector3(0, 0.415, -0.124), Vector3(0.46, 0.575, 0.192), cape)
	for side in [-1, 1]:
		var boot := Vector3(side * 0.105, 0.18, side * 0.04)
		_part(ball, boot + Vector3.BACK * 0.04, Vector3(0.134, 0.108, 0.215), INK)
		_rod(boot, Vector3(side * 0.075, 0.42, 0), 0.12, coat)
		_rod(boot, boot + Vector3.UP * 0.105, 0.137, LEATHER)
	_part(ball, Vector3.UP * 0.496, Vector3(0.367, 0.396, 0.26), coat)
	_part(cylinder, Vector3.UP * 0.437, Vector3(0.36, 0.067, 0.27), LEATHER)
	_part(box, Vector3(0, 0.44, 0.14), Vector3(0.074, 0.05, 0.02), GOLD)
	var sash := WHITE if officer else BRONZE
	if kind in [P.CAPTAIN, P.COLONEL, P.GENERAL]:
		sash = GOLD
	elif kind == P.MARSHAL:
		sash = RED
	_rod(Vector3(-0.134, 0.63, 0.09), Vector3(0.103, 0.45, 0.12), 0.052, sash)
	for side in [-1, 1]:
		var shoulder := Vector3(side * 0.173, 0.605, 0)
		var elbow := Vector3(side * 0.214, 0.46, 0.063)
		var hand := Vector3(side * 0.154, 0.54 + side * 0.05, 0.172)
		_part(ball, shoulder, Vector3.ONE * 0.142, sash if officer else coat)
		_rod(shoulder, elbow, 0.124, coat)
		_rod(elbow, hand, 0.095, team)
		_part(ball, hand, Vector3.ONE * 0.1, LEATHER)
	var first_vertex := vertices.size()
	_part(ball, Vector3(0, 0.756, 0.027), Vector3(0.29, 0.315, 0.28), INK if hood else SKIN)
	if hood:
		_part(ball, Vector3(0, 0.792, -0.04), Vector3(0.388, 0.426, 0.367), coat)
		_part(ball, Vector3(0, 0.798, 0.109), Vector3(0.287, 0.273, 0.145), INK)
		_part(box, Vector3(0, 0.81, 0.181), Vector3(0.144, 0.023, 0.011), GOLD)
		_part(ball, Vector3(0, 0.484, -0.111), Vector3(0.483, 0.614, 0.217), coat)
		_disc(0.67, 0.192, 0.074, team)
		_rod(Vector3(0.144, 0.575, 0.2), Vector3(0.323, 0.81, 0.2), 0.033, STEEL)
		return
	for side in [-1, 1]:
		_part(ball, Vector3(side * 0.056, 0.767, 0.156), Vector3.ONE * 0.034, INK)
	_part(ball, Vector3(0, 0.705, 0.155), Vector3(0.13, 0.038, 0.039), WHITE if kind >= P.GENERAL else LEATHER)
	if officer:
		_part(cylinder, Vector3(0, 0.837, 0.066), Vector3(0.365, 0.031, 0.363), INK)
		_disc(0.862, 0.179, 0.049, GOLD if kind >= P.COLONEL else team)
		_disc(0.919, 0.18, 0.072, team if kind < P.GENERAL else INK)
		for i in 1 + (kind - P.LIEUTENANT) % 3:
			_part(box, Vector3(0, 0.959, -0.077 + 0.067 * i), Vector3(0.15, 0.012, 0.03), GOLD)
		if kind >= P.COLONEL:
			_part(ball, Vector3(0, 0.905, 0.18), Vector3(0.066, 0.078, 0.022), GOLD)
		if kind == P.MARSHAL:
			_part(ball, Vector3(-0.125, 1.008, -0.012), Vector3(0.096, 0.178, 0.1), RED)
			_part(ball, Vector3(-0.125, 1.071, -0.012), Vector3(0.079, 0.074, 0.082), WHITE)
		_raise_chin(first_vertex)
		_rod(Vector3(0.14, 0.51, 0.18), Vector3(0.321, 0.941, 0.13), 0.035, STEEL)
		_rod(Vector3(0.09, 0.654, 0.15), Vector3(0.28, 0.56, 0.15), 0.033, GOLD)
	else:
		var helmet := Color("67734c") if kind == P.SCOUT else BRONZE if kind == P.MINER else BLUE
		_disc(0.849, 0.216, 0.036, helmet.darkened(0.25))
		_part(ball, Vector3.UP * 0.851, Vector3(0.385, 0.254, 0.385), helmet)
		if kind == P.MINER:
			_part(ball, Vector3(0, 0.896, 0.185), Vector3.ONE * 0.103, WHITE)
		_raise_chin(first_vertex)
		if kind == P.MINER:
			_rod(Vector3(-0.18, 0.414, 0.2), Vector3(0.241, 0.72, 0.189), 0.048, LEATHER)
			_rod(Vector3(0.163, 0.82, 0.189), Vector3(0.321, 0.62, 0.189), 0.057, STEEL)
		else:
			_rod(Vector3(-0.236, 0.398, 0.19), Vector3(0.184, 0.623, 0.19), 0.078, LEATHER)
			_rod(Vector3(0.158, 0.61, 0.19), Vector3(0.35, 0.713, 0.19), 0.037, INK)

# Tilt head and headgear together so faces read from the elevated camera.
func _raise_chin(first_vertex: int) -> void:
	var pivot := Vector3(0, 0.756, 0.027)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-24))
	for i in range(first_vertex, vertices.size()):
		vertices[i] = pivot + tilt * (vertices[i] - pivot)
		normals[i] = tilt * normals[i]
