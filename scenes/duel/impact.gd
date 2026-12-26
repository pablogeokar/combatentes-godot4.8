extends Node3D

const P := PieceData.PieceType
var sparks: Array[MeshInstance3D] = []
var light := OmniLight3D.new()
var wave := MeshInstance3D.new()
var glow := StandardMaterial3D.new()
var blast: bool
var lines: Array[MeshInstance3D] = []
var delays: Array[float] = []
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

func _trail(start: Vector3, end: Vector3, delay: float) -> void:
	var line := MeshInstance3D.new()
	var streak := CylinderMesh.new()
	streak.top_radius = 0.004
	streak.bottom_radius = 0.022
	streak.height = start.distance_to(end)
	line.mesh = streak
	line.material_override = glow
	line.position = (start + end) / 2
	line.basis = Basis(Quaternion(Vector3.UP,(end - start).normalized()))
	add_child(line)
	lines.append(line)
	delays.append(delay)

func weapon(kind: int, start: Vector3, target: Vector3) -> void:
	var up := Vector3.UP
	var side := (target - start).normalized().cross(up)
	match kind:
		P.SCOUT, P.SERGEANT, P.COLONEL:
			for i in (3 if kind == P.SERGEANT else 1):
				_trail(start.lerp(target,0.34) + up * 0.57, target + up * (0.61 - 0.06 * i), i * 0.094)
		P.CAPTAIN, P.MAJOR, P.GENERAL:
			# Radio, field map and binoculars call in supporting fire.
			for i in (3 if kind == P.GENERAL else 1):
				var offset := side * (i - 1) * 0.13
				_trail(target + up * 1.9 + offset + (start-target)*0.45, target + up*0.44 + offset, i*0.07)
		P.SPY, P.LIEUTENANT, P.MARSHAL:
			var arc := target.lerp(start,0.35)
			for i in 9:
				var a := i * 0.21
				var b := a + 0.21
				var axis := side if kind == P.SPY else up
				var forward := (target-start).normalized()
				_trail(arc + (axis*cos(a)+forward*sin(a))*0.32 + up*0.52,
					arc + (axis*cos(b)+forward*sin(b))*0.32 + up*0.52, (i-6)*0.013)

func sample(t: float) -> void:
	for i in lines.size():
		lines[i].visible = absf(t - delays[i]) < 0.065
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
