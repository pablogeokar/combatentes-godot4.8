extends SceneTree
const Fighter = preload("res://scenes/duel/fighter.gd")
func _initialize():
	DirAccess.make_dir_recursive_absolute("res://build/previews/vitorias")
	var models = load("res://scenes/board/three_d/miniatures.gd").new()
	var result = []
	for rank in range(1,12):
		var node = MeshInstance3D.new()
		var f = Fighter.new(node,PieceData.new(rank),models.castings[rank],Vector3.BACK,false)
		f.victory_turn = -1.351
		f.incoming = [2,4,5,8,10,7,9,10,10,1,3,2][rank-1]
		var frames = []
		for i in range(45):
			var t = 1.33 + i/45.0
			f.pose(t,.79,false,rank==3)
			var row = [[node.position.x,node.position.y,node.position.z],node.rotation.y]
			for key in ["left_arm","right_arm","grip","optics","head","torso"]:
				var m: Transform3D = f.material.get_shader_parameter(key)
				row.append([m.basis.x.x,m.basis.x.y,m.basis.x.z,m.basis.y.x,m.basis.y.y,m.basis.y.z,m.basis.z.x,m.basis.z.y,m.basis.z.z,m.origin.x,m.origin.y,m.origin.z])
			frames.append(row)
		result.append(frames)
		node.free()
	FileAccess.open("res://build/previews/vitorias/poses.json",FileAccess.WRITE).store_string(JSON.stringify(result))
	quit()
