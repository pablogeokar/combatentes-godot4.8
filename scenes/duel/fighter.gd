extends RefCounted

const BURST := 0.094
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
var attacking := true
var incoming: P = P.SCOUT
var cheer := 0.0
var victory_turn := 0.0
var team_color: Color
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
	team_color = enamel.albedo_color
	rim.material = enamel
	ring.mesh = rim
	view.add_child(ring)
	ring.position.y = 0.036

static func pivot(center: Vector3, degrees: Vector3) -> Transform3D:
	var rotation := Basis.from_euler(degrees * PI / 180.0)
	return Transform3D(rotation, center - rotation * center)

static func pulse(t: float, delay: float, duration: float) -> float:
	var phase := clampf((t - delay) / duration, 0, 1)
	return smoothstep(0,0.25,phase) * (1.0 - smoothstep(0.25,1,phase))

static func wrist(arm: Transform3D, hand: Vector3, angles: Vector3) -> Transform3D:
	var result := pivot(hand,angles)
	result.origin += arm * hand - hand
	return result

# Reaction is sampled from the duel clock so skipped frames and repeated poses agree.
func shock(after: float) -> float:
	match incoming:
		P.SERGEANT:
			return pulse(after,0,0.125) + 0.8 * pulse(after,BURST,0.125) + pulse(after,2*BURST,0.125)
		P.GENERAL:
			return pulse(after,0,0.11) + pulse(after,0.073,0.11) + pulse(after,0.146,0.13)
		P.BOMB:
			return 1.36 * pulse(after,0,0.32)
		P.SPY, P.MINER, P.LIEUTENANT, P.MARSHAL:
			return pulse(after,0,0.28)
		_:
			return pulse(after,0,0.18)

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
	var action := strike * hold if attacking else 0.0
	var kick := shock(after) if lost else 0.0
	var fall := smoothstep(0.04, 0.55, after) if lost else 0.0
	var turn := smoothstep(0, 0.42, time)
	var left := Transform3D.IDENTITY
	var right := Transform3D.IDENTITY
	var lean := 0.0
	var twist := 0.0
	var advance := 0.0
	var side := 0.0
	var look := 0.0
	var grip := Transform3D.IDENTITY
	var optics := Transform3D.IDENTITY
	var load_up := ready - action
	var finish := smoothstep(0.0,0.12,after) * hold if attacking else 0.0
	var l := Vector3(-0.162,0.756,0)
	var r := Vector3(0.162,0.756,0)
	# Keep the guard through contact, then let the arms follow the shoulders.
	var guard := smoothstep(0.23,impact-0.05,time) * (1.0-smoothstep(0.06,0.38,after))
	var yield_arm := pulse(after,0.026,0.32)
	var slump := smoothstep(0.09,0.31,after) * (1.0-smoothstep(0.33,0.74,after))
	var roll_body := 0.0
	var pitch := 0.0
	var defending := not attacking and not capture
	match kind:
		P.SPY when defending:
			roll_body = 14 * yield_arm
			side = 0.088 * guard
			twist = -39 * guard + 22 * yield_arm
			lean = 21 * guard
			left = pivot(l,Vector3(-31*guard,12*guard,-13*yield_arm))
			grip = wrist(left,Vector3(0.016,0.63,0.18),Vector3(0,15*guard,31*guard-55*yield_arm))
			right = pivot(r,Vector3(-51*guard,0,-19*guard))
		P.SCOUT, P.SERGEANT, P.COLONEL when defending:
			# Keep both hands locked on the gun as it lifts across the chest.
			var rifle := kind == P.SCOUT
			var smg := kind == P.SERGEANT
			var center := Vector3(0,0.64,0.181) if rifle else (Vector3(0,0.682,0.189) if smg else Vector3(0,0.593,0.196))
			var angle := -29 if rifle else (18 if smg else -27)
			left = pivot(center,Vector3(-12*yield_arm,0,angle*guard-19*yield_arm))
			left.origin += Vector3(0,(0.133 if rifle else (0.076 if smg else 0.17))*guard-0.063*yield_arm,0.034*guard)
			right = left
			twist = (-19 if rifle else (12 if smg else 31))*guard
			lean = (11 if rifle else (23 if smg else 4))*guard
			roll_body = (-9 if smg else 6)*guard + (11 if rifle else (-12 if smg else -7))*yield_arm
		P.MINER when defending:
			roll_body = -15 * yield_arm
			lean = 18*guard
			twist = 15*guard
			left = pivot(l,Vector3(-35*guard,21*guard,-26*yield_arm))
			right = pivot(r,Vector3(-46*guard,-25*guard,23*yield_arm))
			grip = wrist(left,Vector3(-0.158,0.58,0.17),Vector3(12*guard,0,-39*guard+58*yield_arm))
		P.LIEUTENANT, P.MARSHAL when defending:
			var high := kind == P.MARSHAL
			roll_body = (-6 if high else 11) * yield_arm
			var hand := Vector3(0.236,0.587,0.132) if high else Vector3(0.193,0.575,0.128)
			right = pivot(r,Vector3((-62 if high else -34)*guard,-11*guard,29*yield_arm))
			grip = wrist(right,hand,Vector3(10*guard,-9*guard,(92 if high else 51)*guard-48*yield_arm))
			left = pivot(l,Vector3(-26*guard,0,-20*yield_arm))
			twist = (-13 if high else -26)*guard
			lean = (4 if high else 12)*guard
		P.CAPTAIN when defending:
			right = pivot(r,Vector3(-9,-12,6)*guard)
			left = pivot(l,Vector3(-68*guard,31*guard,-28*yield_arm))
			twist = 33*guard - 29*yield_arm
			lean = 15*guard
		P.MAJOR when defending:
			left = pivot(Vector3(0,0.756,0),Vector3(-53*guard+34*yield_arm,0,15*guard))
			right = left
			twist = -21*guard + 24*yield_arm
			lean = 12*guard
		P.GENERAL when defending:
			twist = 24*guard
			roll_body = -18 * yield_arm
			left = pivot(l,Vector3(-47*guard,11*guard,-20*yield_arm))
			grip = wrist(left,Vector3(-0.175,0.562,0.144),Vector3(-12*guard,0,40*guard-47*yield_arm))
			right = pivot(r,Vector3(-37*guard,-17*guard,0))
		P.FLAG:
			roll_body = 5 * kick - 37 * fall
			lean = -9 * fall
		P.BOMB:
			if disarm:
				twist = -32 * smoothstep(-0.13,0.08,after) + 7*kick
				lean = 9 * kick
			else:
				lean = 5 * sin(time * 68) * load_up - 13 * pulse(after,0,0.22)
		_ when capture:
			pass
		P.SPY:
			# Draw the dagger back, sidestep and drive the point straight ahead.
			side = 0.115 * load_up - 0.035 * action
			lean = 8 * ready + 15 * action
			twist = -28 * load_up + 22 * action
			advance = 0.225 * action - 0.04 * load_up
			left = pivot(l, Vector3(-32 * action, 18 * load_up - 19 * action, -19 * load_up))
			right = pivot(r, Vector3(-24 * load_up + 22 * action,0,19 * ready))
			grip = wrist(left, Vector3(0.016,0.63,0.18), Vector3(0,-22 * load_up - 111 * action,-41 * action))
		P.SCOUT, P.SERGEANT, P.COLONEL:
			var rifle := kind == P.SCOUT
			var burst := kind == P.SERGEANT
			var aim := smoothstep(0.19,0.56 if rifle else 0.63,time) * (1.0 - smoothstep(0.24,0.54,after))
			var recoil := pulse(after, 0.0, 0.083 if burst else 0.18)
			if burst:
				recoil += pulse(after, BURST, 0.083) + pulse(after, 2 * BURST, 0.083)
			var angle := -90.0 if rifle else 90.0
			var roll := -33.5 if rifle else (13.9 if burst else 24.0)
			twist = angle * 0.54 * aim
			lean = (6 if rifle else (14 if burst else 9)) * aim - recoil * 4
			advance = (0.035 if rifle else (0.065 if burst else 0.105)) * aim - 0.028 * recoil
			var center := Vector3(0,0.64,0.181) if rifle else (Vector3(0,0.682,0.189) if burst else Vector3(0,0.593,0.196))
			var height := 0.777 if rifle else (0.696 if burst else 0.746)
			look = -twist * 0.91
			var mount := center.lerp(Vector3(signf(angle) * 0.122,height,0.266),aim)
			mount.z -= recoil * (0.033 if burst else 0.055)
			# Both gloves and the stock move together. Cancel the torso turn at the sights.
			var rotation := Basis(Vector3.RIGHT,deg_to_rad(-recoil * (5 if burst else 9)))
			rotation *= Basis(Vector3.UP,deg_to_rad(angle * aim)) * Basis(Vector3.BACK,deg_to_rad(roll * aim))
			left = pivot(Vector3(0,0.49,0),Vector3(lean,twist,0)).affine_inverse() * Transform3D(rotation,mount-rotation*center)
			right = left
		P.MINER:
			var work := sin((time-impact)*39) * ready if disarm else 0.0
			lean = (31 if disarm else 18) * ready
			twist = 9 * load_up - 11 * action
			advance = (0.226 if disarm else 0.165) * action + 0.032 * ready
			left = pivot(l,Vector3(-47 * ready,20 * ready,9 * work))
			right = pivot(r,Vector3(-42 * ready + 12 * work,-18 * ready,-12 * ready))
			grip = wrist(left,Vector3(-0.158,0.58,0.17),Vector3(-38 * load_up + 70 * action,0,14 * work))
		P.LIEUTENANT, P.MARSHAL:
			var marshal := kind == P.MARSHAL
			var hand := Vector3(0.236,0.587,0.132) if marshal else Vector3(0.193,0.575,0.128)
			advance = (0.17 if marshal else 0.206) * action - 0.036 * load_up
			lean = -7 * load_up + (19 if marshal else 12) * action
			twist = (34 if marshal else 21) * load_up - (19 if marshal else 24) * action
			if marshal:
				# High guard, descending cut, then let the blade carry through.
				right = pivot(r,Vector3(-107 * load_up - 43 * action + 18 * finish,0,16 * load_up))
				grip = wrist(right,hand,Vector3(9 * load_up + 74 * action + 29 * finish,-12 * action,18 * load_up))
				left = pivot(l,Vector3(-26 * load_up,0,-33 * ready))
			else:
				# A flatter, faster sabre sweep across the chest.
				right = pivot(r,Vector3(-54 * ready,26 * load_up - 22 * finish,27 * load_up))
				grip = wrist(right,hand,Vector3(62 * load_up + 86 * action,52 * load_up - 14 * action - 49 * finish,0))
				left = pivot(l,Vector3(25 * action,0,-22 * ready))
		P.CAPTAIN:
			# Bring the handset to the ear and signal the strike with the free arm.
			right = pivot(r,Vector3(-12,-19,9)*ready)
			left = pivot(l,Vector3(-36 * ready - 42 * action,16 * action,-26 * load_up))
			twist = -17 * load_up + 12 * action
			lean = 8 * action
		P.MAJOR:
			var consult := smoothstep(0.17,0.52,time) * hold
			left = pivot(Vector3(0,0.756,0),Vector3(-43 * consult + 26 * action,0,13 * load_up))
			right = left
			twist = 23 * load_up - 18 * action
			lean = 14 * load_up - 4 * action
			look = -twist * 0.7
		P.GENERAL:
			var scan := smoothstep(0.14,0.49,time) * (1.0 - smoothstep(impact-0.06,impact+0.21,time))
			optics = pivot(Vector3(0,0.757,0.128),Vector3(-90*scan,0,0))
			optics.origin.y += 0.157 * scan
			right = pivot(r,Vector3(-69 * scan,-7 * scan,0))
			left = pivot(l,Vector3(-36 * action,0,-16 * action))
			grip = wrist(left,Vector3(-0.175,0.562,0.144),Vector3(-69 * action,0,0))
			twist = 14 * sin((time-0.58)*10) * scan + 13 * action
	if defending and kind != P.BOMB:
		look = -0.78 * twist
		pitch = 9 * guard
	if lost and kind not in [P.BOMB,P.FLAG]:
		# A slash turns the shoulders, overhead fire compresses the stance.
		var overhead := incoming in [P.CAPTAIN,P.MAJOR,P.GENERAL,P.MARSHAL]
		var lateral := incoming in [P.LIEUTENANT,P.MINER]
		lean += (12 if overhead else -23) * kick + 16 * slump
		twist += (26 if lateral else -12) * kick
		roll_body += (-15 if lateral else 8) * kick - 9 * slump
		pitch += (9 if overhead else -11) * pulse(after,0.018,0.19) + 22 * slump
		advance -= (0.145 if incoming == P.BOMB else 0.065) * smoothstep(0,0.14,after)
	# Begin after the weapon settles. The winner can move to the captured square
	# while celebrating, with the original pose restored before the camera exits.
	cheer = 0.0
	if not lost and after >= 0.54:
		cheer = smoothstep(0.54,0.81,after) * (1.0 - smoothstep(1.04,1.42,after))
		var accent := pulse(after,0.70,0.28)
		var nod := pulse(after,0.86,0.36)
		var lift := cheer + 0.12 * accent
		lean = -7 * lift
		pitch = -6 * cheer + 11 * nod
		match kind:
			P.SPY:
				# Quiet bow with the dagger tucked across the chest.
				twist = -23 * cheer
				lean = 14 * nod
				pitch = 15 * nod
				left = pivot(l,Vector3(-18,0,12)*lift)
				grip = wrist(left,Vector3(0.016,0.63,0.18),Vector3(0,0,-37)*lift)
				right = pivot(r,Vector3(12,0,10)*cheer)
			P.SCOUT:
				# Present the rifle vertically, both hands on the stock.
				left = pivot(Vector3(0,0.64,0.181),Vector3(0,0,49)*lift)
				left.origin += Vector3(0.17,0.137,0.022)*lift
				right = left
				look = 18 * cheer
			P.MINER:
				# Two triumphant pumps of the wrench.
				var pump := lift - 0.42 * pulse(after,0.84,0.22) + 0.12 * pulse(after,1.0,0.18)
				left = pivot(l,Vector3(-85,0,-26)*pump)
				grip = wrist(left,Vector3(-0.158,0.58,0.17),Vector3(0,0,17)*pump)
				right = pivot(r,Vector3(-20,0,21)*cheer)
				roll_body = -9 * pump
			P.SERGEANT:
				# Raise the gun broadside above the helmet.
				left = pivot(Vector3(0,0.756,0),Vector3(-80,0,12)*lift)
				left.origin += Vector3(0,0.176,0.104)*lift
				right = left
				lean = -12 * lift
			P.LIEUTENANT:
				right = pivot(r,Vector3(-54,0,14)*lift)
				grip = wrist(right,Vector3(0.193,0.575,0.128),Vector3(0,0,-53*lift+41*nod))
				left = pivot(l,Vector3(19,0,-11)*cheer)
				twist = -18 * cheer
			P.CAPTAIN:
				# Keep the radio at the ear and raise the free fist.
				right = pivot(r,Vector3(-10,-12,6)*cheer)
				left = pivot(l,Vector3(-126,0,-28)*(lift-0.21*nod))
				roll_body = -8 * lift
			P.MAJOR:
				left = pivot(Vector3(0,0.756,0),Vector3(-58,0,-12)*lift)
				right = left
				twist = 24 * cheer - 18 * nod
				pitch = 16 * nod
			P.COLONEL:
				left = pivot(Vector3(0,0.593,0.196),Vector3(0,0,-32)*lift)
				left.origin += Vector3(-0.066,0.106,0.015)*lift
				right = left
				twist = -25 * cheer
				look = 33 * cheer
				pitch = -12 * lift
			P.GENERAL:
				# Salute with the free hand, keeping the cane planted.
				right = pivot(r,Vector3(-81,16,0)*lift)
				lean = 0
				pitch = -4 * cheer + 14 * nod
			P.MARSHAL:
				right = pivot(r,Vector3(-105,0,21)*lift)
				grip = wrist(right,Vector3(0.236,0.587,0.132),Vector3(16,0,-23)*lift)
				left = pivot(l,Vector3(-18,22,0)*cheer)
				twist = 12 * cheer
				pitch = -15 * lift + 12 * nod
			P.BOMB:
				# A mechanical double rock while the pedestal stays grounded.
				lean = 0
				twist = 39 * cheer - 31 * nod
				roll_body = 13 * accent - 11 * nod
	# Keep both bases inside their rings even during a simultaneous lunge.
	var step := minf(advance,0.095)
	var hinge := Vector3(-0.156,0.38,0) if kind == P.FLAG else Vector3(0,0.49,0)
	var body := pivot(hinge, Vector3(lean,twist,roll_body))
	body.origin.z += advance - step
	view.position = origin + direction * step + direction.cross(Vector3.UP) * side
	view.rotation.y = lerp_angle(initial_yaw, yaw, turn) + victory_turn * cheer
	if not lost:
		var enamel := ring.mesh.material as StandardMaterial3D
		enamel.albedo_color = team_color.lerp(Color("ffda62"),cheer)
		ring.scale = Vector3.ONE * (1.0 + 0.09 * cheer)
	material.set_shader_parameter("head",pivot(Vector3(0,0.84,0),Vector3(pitch,look,0)))
	material.set_shader_parameter("grip", grip)
	material.set_shader_parameter("optics", optics)
	material.set_shader_parameter("left_arm", left)
	material.set_shader_parameter("right_arm", right)
	material.set_shader_parameter("torso", body)
	material.set_shader_parameter("hit", 0.0 if capture or disarm else kick * 0.22)
	if lost:
		material.set_shader_parameter("age", after)
		var rise := smoothstep(0.16,0.97,after)
		view.position.y += 0.29 * rise
		smoke.position.y = -0.29 * rise / view.scale.y
		smoke.visible = after > 0.29 and after < 1.42
		smoke.material_override.set_shader_parameter("age", after)
	ring.visible = turn > 0.3 and fall < 0.75

# Match the rigid weapon transform in pose.gdshaderinc, in board coordinates.
func tip() -> Vector3:
	var point: Vector3
	var joint := "grip"
	match piece.special_type:
		P.SPY: point = Vector3(0.263,0.853,0.208)
		P.MINER: point = Vector3(-0.164,0.806,0.19)
		P.LIEUTENANT: point = Vector3(0.26,1.042,0.11)
		P.MARSHAL: point = Vector3(0.307,1.042,0.11)
		P.SCOUT, P.SERGEANT, P.COLONEL:
			joint = "right_arm"
			if piece.special_type == P.SCOUT:
				point = Vector3(0.305,0.859,0.184)
			elif piece.special_type == P.SERGEANT:
				point = Vector3(-0.314,0.76,0.189)
			else:
				point = Vector3(-0.311,0.729,0.197)
		_: return view.position
	var hand: Transform3D = material.get_shader_parameter(joint)
	var torso: Transform3D = material.get_shader_parameter("torso")
	return view.transform * (torso * (hand * point))
