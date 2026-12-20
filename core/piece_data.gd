class_name PieceData
extends Resource

enum Team { BLUE, RED }
enum PieceType { SPY = 1, SCOUT, MINER, SERGEANT, LIEUTENANT, CAPTAIN, MAJOR,
	COLONEL, GENERAL, MARSHAL, BOMB, FLAG }

const NAMES := ["", "Espião", "Soldado", "Cabo Armeiro", "Sargento", "Tenente",
	"Capitão", "Major", "Coronel", "General", "Marechal", "Bomba", "Bandeira"]
const COUNTS := [0, 1, 8, 5, 4, 4, 4, 3, 2, 1, 1, 6, 1]
const MARKS := ["", "?", "Bomba", "Alto", "Baixo"]

@export var id: int
@export var team: Team
@export var special_type: PieceType = PieceType.SPY
@export var is_revealed := false
var suspicion := 0
var name: String:
	get: return NAMES[special_type]
var rank: int:
	get: return -1 if special_type == PieceType.BOMB else 0 if special_type == PieceType.FLAG else special_type
var is_movable: bool:
	get: return rank > 0
var badge: String:
	get: return "B" if rank < 0 else "⚑" if rank == 0 else str(rank)

func _init(kind: PieceType = PieceType.SPY, side: Team = Team.BLUE, serial := 0) -> void:
	special_type = kind
	team = side
	id = serial
