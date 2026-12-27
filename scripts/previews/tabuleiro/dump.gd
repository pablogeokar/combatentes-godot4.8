extends SceneTree
func _initialize():
	DirAccess.make_dir_recursive_absolute("res://build/previews/tabuleiro")
	var board = load("res://scenes/board/three_d/board_3d.tscn").instantiate()
	board.rebuild()
	var result = {}
	for node in board.get_children():
		var a = node.mesh.surface_get_arrays(0)
		var pts = []
		var cols = []
		for v in a[0]:
			var p = v + node.position
			pts.append([p.x,-p.z,p.y])
		if a[3] != null:
			for c in a[3]:
				cols.append([c.r,c.g,c.b,1])
		result[node.name] = [pts,cols,Array(a[12])]
		print(node.name," ",a[12].size()/3)
	FileAccess.open("res://build/previews/tabuleiro/model.json",FileAccess.WRITE).store_string(JSON.stringify(result))
	board.free()
	quit()
