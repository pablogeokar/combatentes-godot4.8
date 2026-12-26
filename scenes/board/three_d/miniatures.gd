extends RefCounted

const SENTINEL := preload("res://assets/models/sentinel.glb")
const ARMY := preload("res://assets/models/army.glb")
const P := PieceData.PieceType
const MODELS := {
	P.SPY: "Espiao", P.SCOUT: "Soldado", P.MINER: "CaboArmeiro",
	P.SERGEANT: "Sargento", P.LIEUTENANT: "Tenente", P.CAPTAIN: "Capitao",
	P.MAJOR: "Major", P.COLONEL: "Coronel", P.GENERAL: "General",
	P.MARSHAL: "Marechal", P.BOMB: "Bomba", P.FLAG: "Bandeira"
}

var hidden: ArrayMesh
var castings: Dictionary[int, ArrayMesh] = {}

func _init() -> void:
	# The GLB gallery positions are for preview only. Each mesh has its own foot origin.
	var army := ARMY.instantiate()
	for kind in MODELS:
		var piece := army.get_node(MODELS[kind]) as MeshInstance3D
		castings[kind] = piece.mesh
	army.free()
	var sentinel := SENTINEL.instantiate()
	hidden = sentinel.get_node("Sentinela").mesh
	sentinel.free()

func model(piece: PieceData) -> ArrayMesh:
	# A hidden piece must have the same silhouette regardless of rank.
	return hidden if piece.team == PieceData.Team.RED else castings[piece.special_type]
