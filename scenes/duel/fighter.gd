extends RefCounted

const P := PieceData.PieceType
const SHADER := preload("res://scenes/duel/fighter.gdshader")
const GHOST := preload("res://scenes/duel/ghost.gdshader")
const Smoke := preload("res://scenes/duel/smoke.gd")
var smoke: MeshInstance3D
var ghost := ShaderMaterial.new()
var view: MeshInstance3D
var piece: PieceData
var origin: Vector3
var initial_yaw: float
var direction: Vector3
var solid := ShaderMaterial.new()
var material := solid
var yaw: float
var lost: bool
var ring := MeshInstance3D.new()

func _init(node: MeshInstance3D, data: PieceData, mesh: ArrayMesh, facing: Vector3, defeated: bool) -> void:
	view = node
	piece = data
	origin = view.position
	initial_yaw = view.rotation.y
	direction = facing
	yaw = atan2(facing.x, facing.z)
	lost = defeated
	view.mesh = mesh
	material.shader = SHADER
	material.set_shader_parameter("grain", mesh.surface_get_material(0).albedo_texture)
	material.set_shader_parameter("enemy", piece.team == PieceData.Team.RED)
	view.material_override = material
	if lost:
		ghost.shader = GHOST
		ghost.set_shader_parameter("grain", mesh.surface_get_material(0).albedo_texture)
		smoke = Smoke.new()
		view.add_child(smoke)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.36
	rim.outer_radius = 0.388
	var enamel := StandardMaterial3D.new()
	enamel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	enamel.albedo_color = Color("ff5742") if piece.team == PieceData.Team.RED else Color("49bbff")
	rim.material = enamel
	ring.mesh = rim
	view.add_child(ring)
	ring.position.y = 0.036

static func pivot(center: Vector3, degrees: Vector3) -> Transform3D:
	var rotation := Basis.from_euler(degrees * PI / 180.0)
	return Transform3D(rotation, center - rotation * center)

func pose(time: float, impact: float, capture: bool, disarm: bool) -> void:
	var kind := piece.special_type
	var prep := smoothstep(0.19, impact - 0.14, time)
	var strike := smoothstep(impact - 0.14, impact, time)
	var after := time - impact
	var spirit := lost and after >= 0.24
	material = ghost if spirit else solid
	view.material_override = material
	var hold := 1.0 - smoothstep(0.12, 0.54, after)
	var ready := prep * hold
	var action := strike * hold
	var kick := sin(clampf(after / 0.25, 0, 1) * PI)
	var fall := smoothstep(0.04, 0.55, after) if lost else 0.0
	var turn := smoothstep(0, 0.42, time)
	var left := Transform3D.IDENTITY
	var right := Transform3D.IDENTITY
	var lean := 0.0
	var twist := 0.0
	var advance := 0.0
	var side := 0.0
	match kind:
		P.SPY:
			# Sidestep, then thrust the knife across the opponent's guard.
			side = 0.19 * ready
			lean = 26 * ready
			advance = 0.26 * action
			twist = -36 * ready + 72 * action
			left = pivot(Vector3(-0.16,0.76,0), Vector3(34 * action,-46 * action,22 * ready))
		P.SCOUT, P.SERGEANT, P.COLONEL:
			var rifle := kind == P.SCOUT
			var burst := kind == P.SERGEANT
			var recoil := kick
			if burst and after >= 0:
				recoil = absf(sin(34 * after)) * hold
			var roll := -33 if rifle else (14 if burst else 23)
			twist = (-50 if rifle else 50) * ready
			lean = (15 if burst else 7) * ready - recoil * 10
			left = pivot(Vector3(0,0.65,0), Vector3(-6 * recoil,(-25 if rifle else 25) * ready,roll * ready))
			right = left
			advance = (0.09 if kind == P.COLONEL else 0.04) * ready - 0.05 * recoil
		P.MINER:
			var work := sin(time * 32) * ready if disarm else action
			lean = (32 if disarm else 16) * ready
			advance = 0.2 * ready
			left = pivot(Vector3(-0.16,0.75,0), Vector3(-31 * ready + 13 * action,0,12 * work))
			right = pivot(Vector3(0.16,0.75,0), Vector3(-42 * ready + 10 * work,0,-15 * work))
		P.LIEUTENANT, P.MARSHAL:
			var marshal := kind == P.MARSHAL
			advance = 0.19 * action
			twist = (32 if marshal else 17) * ready - 53 * action
			lean = 14 * action
			right = pivot(Vector3(0.16,0.76,0), Vector3(-35 * ready + 99 * action,0,(-34 if marshal else -10) * ready))
			if marshal:
				left = pivot(Vector3(-0.16,0.76,0), Vector3(0,0,-42 * ready))
		P.CAPTAIN:
			right = pivot(Vector3(0.17,0.85,0.17), Vector3(-22,0,18) * ready)
			left = pivot(Vector3(-0.16,0.76,0), Vector3(-65 * action,0,0))
			twist = -18 * ready
		P.MAJOR:
			left = pivot(Vector3(0,0.76,0),Vector3(-32 * ready,0,0))
			right = left
			twist = 30 * ready - 55 * action
			lean = 12 * ready
		P.GENERAL:
			right = pivot(Vector3(0.16,0.756,0), Vector3(-59,0,0) * ready)
			var optics := pivot(Vector3(0,0.757,0.128),Vector3(-90,0,0) * ready)
			optics.origin.y += 0.157 * ready
			material.set_shader_parameter("optics",optics)
			left = pivot(Vector3(-0.16,0.756,0), Vector3(-10,0,0) * (ready - action))
			twist = 18 * ready - 27 * action
		P.FLAG:
			lean = 30 * fall
		P.BOMB:
			twist = 120 * fall
	if lost and not capture and kind != P.BOMB:
		lean -= 27 * kick + 6 * fall
		advance -= 0.105 * fall
	view.position = origin + direction * advance + direction.cross(Vector3.UP) * side
	view.rotation.y = lerp_angle(initial_yaw, yaw, turn)
	material.set_shader_parameter("left_arm", left)
	material.set_shader_parameter("right_arm", right)
	material.set_shader_parameter("torso", pivot(Vector3(0,0.49,0), Vector3(lean,twist,0)))
	material.set_shader_parameter("hit", kick * 0.65 if lost else 0.0)
	if lost:
		material.set_shader_parameter("age", after)
		var rise := smoothstep(0.16,0.97,after)
		view.position.y += 0.29 * rise
		smoke.position.y = -0.29 * rise / view.scale.y
		smoke.visible = after > 0.29 and after < 1.42
		smoke.material_override.set_shader_parameter("age", after)
	ring.visible = turn > 0.3 and fall < 0.75
