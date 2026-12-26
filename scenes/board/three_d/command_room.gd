extends Node3D

const PROPS := preload("res://assets/room/sala.glb")
const PROP_SHADER := preload("res://scenes/board/three_d/room_props.gdshader")
const DESK := preload("res://assets/room/desk.png")
const FLOOR := preload("res://assets/room/room.png")
const WALL := preload("res://assets/room/wall.png")
const FLOOR_SHADER := preload("res://scenes/board/three_d/room_floor.gdshader")
const GLOW := preload("res://scenes/board/three_d/lamp_glow.gdshader")
const FLAME := preload("res://scenes/board/three_d/lamp_flame.gdshader")
const LIGHT_ENERGY := 2.1
const WIDTH := 14.2
const DEPTH := 13.2
const FLOOR_Y := -3.2

var lights: Array[OmniLight3D] = []
# Por luminária: materiais que oscilam junto com a luz (vidro, chama e halos).
var lamps: Array[Dictionary] = []
var time := 0.0

func _ready() -> void:
	var scene := get_parent()
	position.y = -scene.get_node("Board").tile_height - 0.38
	var sun: DirectionalLight3D = scene.get_node("Sun")
	sun.light_energy = 0.49
	sun.light_color = Color("ffe4bd")
	var world: WorldEnvironment = scene.get_node("Environment")
	world.environment = world.environment.duplicate()
	world.environment.ambient_light_color = Color("c9dbf8")
	world.environment.ambient_light_energy = 0.34

	var room := ShaderMaterial.new()
	room.shader = FLOOR_SHADER
	room.set_shader_parameter("room", FLOOR)
	_plane(self, Vector2(120, 120), Vector3.UP * FLOOR_Y, room)
	_walls()

	var wood := _finish(Color("684737"))
	wood.albedo_texture = DESK
	wood.uv1_scale = Vector3(0.62, 0.15, 1)
	wood.uv1_offset = Vector3(0.2, 0.4, 0)
	var trim := _finish(Color("825535"))
	_box(Vector3(WIDTH, 0.32, DEPTH), Vector3.DOWN * 0.17, wood)
	_box(Vector3(WIDTH + 0.03, 0.055, DEPTH + 0.03), Vector3.DOWN * 0.08, trim)
	_box(Vector3(WIDTH - 0.3, 0.43, DEPTH - 0.3), Vector3.DOWN * 0.5, wood)
	for x in [-1, 1]:
		for z in [-1, 1]:
			_box(Vector3(0.56, -FLOOR_Y - 0.32, 0.56), Vector3(x * 6.42, FLOOR_Y / 2 - 0.16, z * 5.92), wood)
	var surface := _finish(Color("c3b7a9"))
	surface.albedo_texture = DESK
	# Sample bare wood only. The instruments and papers now have volume.
	surface.uv1_scale = Vector3(0.64, 0.62, 1)
	surface.uv1_offset = Vector3(0.18, 0.19, 0)
	surface.metallic_specular = 0.15
	_plane(self, Vector2(WIDTH, DEPTH), Vector3.ZERO, surface)
	var props := PROPS.instantiate()
	var finish := ShaderMaterial.new()
	finish.shader = PROP_SHADER
	finish.set_shader_parameter("atlas", WALL)
	finish.set_shader_parameter("oak", DESK)
	for part: MeshInstance3D in props.get_children():
		part.material_override = finish
	add_child(props)
	_lantern(Vector3(-6.04, 0, -1.56))
	_lantern(Vector3(6.04, 0, 1.56))

func _walls() -> void:
	# Only the inside faces render, so the camera can orbit outside the room.
	var wall := QuadMesh.new()
	wall.size = Vector2(22.01, 10)
	var panel := _finish(Color("88817a"))
	panel.albedo_texture = WALL
	panel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var upper := QuadMesh.new()
	upper.size = Vector2(22.01, 24)
	var plaster := _finish(Color("38332d"))
	for i in 4:
		var angle := i * PI / 2
		var base := Vector3.FORWARD.rotated(Vector3.UP, angle) * 11 + Vector3.UP * FLOOR_Y
		var lower := _place(self, wall, base + Vector3.UP * 5, panel)
		var higher := _place(self, upper, base + Vector3.UP * 22, plaster)
		for face in [lower, higher]:
			face.rotation.y = angle
			face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _finish(color: Color, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = 0.82 - metal * 0.51
	return mat

func _place(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = at
	parent.add_child(part)
	return part

func _plane(parent: Node3D, dimensions: Vector2, at: Vector3, mat: Material) -> void:
	var plane := PlaneMesh.new()
	plane.size = dimensions
	var part := _place(parent, plane, at, mat)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _box(dimensions: Vector3, at: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = dimensions
	_place(self, box, at, mat)

func _lathe(parent: Node3D, at: Vector3, bottom: float, top: float, height: float, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 18
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	_place(parent, mesh, at, mat)

func _lantern(at: Vector3) -> void:
	var lamp := Node3D.new()
	lamp.position = at
	add_child(lamp)
	var iron := _finish(Color("43362c"), 0.58)
	var brass := _finish(Color("c48d47"), 0.52)
	_lathe(lamp, Vector3.UP * 0.06, 0.41, 0.38, 0.12, iron)
	_lathe(lamp, Vector3.UP * 0.14, 0.385, 0.385, 0.045, brass)
	_lathe(lamp, Vector3.UP * 0.23, 0.38, 0.26, 0.14, iron)
	_lathe(lamp, Vector3.UP * 0.32, 0.32, 0.32, 0.06, brass)
	# Vidro fosco aceso: emissão forte e um pouco translúcido para a chama aparecer.
	var glass := _finish(Color("ffd9a0"))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.28
	glass.roughness = 0.25
	glass.rim_enabled = true
	glass.rim = 0.35
	glass.emission_enabled = true
	glass.emission = Color("ff9438")
	glass.emission_energy_multiplier = 0.7
	var globe := SphereMesh.new()
	globe.radius = 0.29
	globe.height = 0.81
	globe.radial_segments = 24
	globe.rings = 12
	_place(lamp, globe, Vector3.UP * 0.63, glass)
	for i in 6:
		var offset := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6) * 0.30
		_lathe(lamp, offset + Vector3.UP * 0.64, 0.018, 0.018, 0.64, iron)
	_lathe(lamp, Vector3.UP * 0.95, 0.34, 0.31, 0.065, brass)
	_lathe(lamp, Vector3.UP * 1.04, 0.36, 0.18, 0.14, iron)
	_lathe(lamp, Vector3.UP * 1.15, 0.16, 0.16, 0.1, brass)
	_lathe(lamp, Vector3.UP * 1.22, 0.19, 0.14, 0.055, iron)
	var handle := TorusMesh.new()
	handle.inner_radius = 0.119
	handle.outer_radius = 0.155
	handle.rings = 16
	handle.ring_segments = 8
	_place(lamp, handle, Vector3.UP * 1.34, iron).rotation.x = PI / 2

	var light := OmniLight3D.new()
	light.position = Vector3.UP * 0.72
	light.light_color = Color("ffa24a")
	light.light_energy = LIGHT_ENERGY
	light.omni_range = 5.6
	light.omni_attenuation = 1.6
	light.light_specular = 0.6
	lamp.add_child(light)
	lights.append(light)
	var flame := ShaderMaterial.new()
	flame.shader = FLAME
	flame.set_shader_parameter("seed", at.x * 1.7)
	# Desenha depois do vidro translúcido para a chama não sumir atrás dele.
	flame.render_priority = 1
	var wick := QuadMesh.new()
	wick.size = Vector2(0.2, 0.38)
	_place(lamp, wick, Vector3.UP * 0.6, flame).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Núcleo quente pequeno e halo amplo; os dois somam luz (blend_add).
	var auras: Array[ShaderMaterial] = []
	for layer in [[0.75, Color("ffa04a"), 0.7, 2.0], [3.6, Color("ff8a2a"), 0.42, 2.4]]:
		var aura := ShaderMaterial.new()
		aura.shader = GLOW
		aura.render_priority = 2
		aura.set_shader_parameter("tint", layer[1])
		aura.set_shader_parameter("strength", layer[2])
		aura.set_shader_parameter("falloff", layer[3])
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(layer[0])
		_place(lamp, quad, light.position, aura).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		auras.append(aura)
	lamps.append({"glass": glass, "flame": flame, "auras": auras})

func _process(delta: float) -> void:
	time += delta
	for i in lights.size():
		var t := time + i * 3.7
		# Soma de senos em frequências não múltiplas: tremula sem padrão visível.
		var wave := 0.055 * sin(t * 5.2) + 0.035 * sin(t * 11.3) + 0.025 * sin(t * 17.9 + 1.3)
		var flicker := 1.0 + wave
		lights[i].light_energy = LIGHT_ENERGY * flicker
		var lamp: Dictionary = lamps[i]
		lamp.glass.emission_energy_multiplier = 0.7 * (1.0 + wave * 1.6)
		lamp.flame.set_shader_parameter("flicker", 1.0 + wave * 2.0)
		for aura: ShaderMaterial in lamp.auras:
			aura.set_shader_parameter("flicker", 1.0 + wave * 1.4)
