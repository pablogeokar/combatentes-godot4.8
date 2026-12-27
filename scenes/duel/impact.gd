extends Node3D

const Fighter := preload("res://scenes/duel/fighter.gd")
const P := PieceData.PieceType
var sparks: Array[MeshInstance3D] = []
var light := OmniLight3D.new()
var wave := MeshInstance3D.new()
var glow := StandardMaterial3D.new()
var blast: bool
var lines: Array[MeshInstance3D] = []
var delays: Array[float] = []
var durations: Array[float] = []
var origin: Vector3

func setup(point: Vector3, explosion: bool, color: Color) -> void:
	origin = point
	blast = explosion
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
	add_child(light)
	light.position = point
	light.omni_range = 3 if blast else 1.65
	light.light_color = color
	var rim := TorusMesh.new()
	rim.inner_radius = 0.93
	rim.outer_radius = 1
	wave.mesh = rim
	wave.material_override = glow
	wave.position = Vector3(point.x,0.05,point.z)
	add_child(wave)
	var spark := BoxMesh.new()
	spark.size = Vector3(0.014,0.014,0.09)
	for i in (48 if blast else 20):
		var fleck := MeshInstance3D.new()
		fleck.mesh = spark
		fleck.material_override = glow
		add_child(fleck)
		sparks.append(fleck)

func _trail(start: Vector3, end: Vector3, delay: float, width: float, duration: float) -> void:
	var line := MeshInstance3D.new()
	var streak := CylinderMesh.new()
	streak.top_radius = 0.004
	streak.bottom_radius = width
	streak.height = start.distance_to(end)
	line.mesh = streak
	line.material_override = glow
	line.position = (start + end) / 2
	line.basis = Basis(Quaternion(Vector3.UP,(end - start).normalized()))
	add_child(line)
	lines.append(line)
	delays.append(delay)
	durations.append(duration)

func weapon(fighter: Fighter, target: Vector3, impact: float) -> void:
	var kind := fighter.piece.special_type
	var side := fighter.direction.cross(Vector3.UP)
	var hit := target + Vector3.UP * 0.53
	match kind:
		P.SCOUT, P.SERGEANT, P.COLONEL:
			for i in (3 if kind == P.SERGEANT else 1):
				var delay := i * Fighter.BURST
				fighter.pose(impact + delay, impact, false, false)
				var muzzle := fighter.tip()
				var end := hit + Vector3.UP * (0.06 - i * 0.04)
				_trail(muzzle,end,delay,0.009,0.035)
				_trail(muzzle,muzzle.lerp(end,0.31),delay,0.046,0.043)
		P.SPY, P.MINER, P.LIEUTENANT, P.MARSHAL:
			# Sample the same animated blade the shader renders, including the lunge.
			var previous := Vector3.ZERO
			for i in 13:
				var delay := -0.136 + i * 0.018
				fighter.pose(impact + delay,impact,false,false)
				var current := fighter.tip()
				if i > 0 and previous.distance_to(current) > 0.002:
					_trail(previous,current,delay + 0.029,0.015,0.038)
				previous = current
		P.CAPTAIN:
			# Radio call, then a single diagonal support strike.
			_trail(hit + Vector3.UP * 1.8 - fighter.direction * 0.7,hit,-0.037,0.023,0.054)
		P.MAJOR:
			# Two converging strikes at the coordinates on the dispatch.
			for signum in [-1,1]:
				_trail(hit + Vector3.UP * 1.5 + side * 0.85 * signum,hit,signum * 0.032,0.018,0.051)
		P.GENERAL:
			for i in 3:
				var end := hit + side * (i-1) * 0.12
				_trail(end + Vector3.UP * 1.9 - fighter.direction * 0.28,end,i * 0.073,0.029,0.045)

func sample(t: float) -> void:
	for i in lines.size():
		lines[i].visible = absf(t - delays[i]) < durations[i]
	var flash := 1.0 - smoothstep(0.0,0.34 if blast else 0.19,t)
	light.light_energy = flash * (8 if blast else 2.6) if t >= 0 else 0
	wave.visible = t > 0 and t < 0.31
	wave.scale = Vector3.ONE * (0.15 + smoothstep(0,0.31,t) * (1.15 if blast else 0.38))
	for i in sparks.size():
		var spark := sparks[i]
		var age := t - (i%5)*0.016
		spark.visible = age > 0 and age < 0.44
		if not spark.visible:
			continue
		var velocity := Vector3(cos(i*2.4),0.2+(i%7)*0.27,sin(i*2.4)) * (2.4 if blast else 1.3)
		spark.position = origin + velocity * age + Vector3.DOWN * 4.9 * age * age
		spark.basis = Basis.looking_at(velocity + Vector3.DOWN * 9.8 * age)
		spark.scale = Vector3.ONE * (1 - age/0.44) * (2.3 if blast else 1.2)
