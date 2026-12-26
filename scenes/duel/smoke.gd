extends MeshInstance3D

const SMOKE := preload("res://scenes/duel/smoke.gdshader")

func _init() -> void:
	# All wisps share a single draw. UV2 encodes height and rotation phase.
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 21:
		for uv in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			batch.set_uv(uv)
			batch.set_uv2(Vector2(i / 20.0, fmod(i * 0.618034, 1.0)))
			batch.add_vertex(Vector3(uv.x - 0.5, uv.y - 0.5, 0))
	mesh = batch.commit()
	custom_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 3, 2))
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var mist := ShaderMaterial.new()
	mist.shader = SMOKE
	mist.render_priority = 1
	material_override = mist
