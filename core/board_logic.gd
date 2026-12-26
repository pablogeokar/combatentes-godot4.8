class_name BoardLogic
extends RefCounted

const P := PieceData.PieceType
const BLUE := PieceData.Team.BLUE
const RED := PieceData.Team.RED
const ONGOING := -1
const DRAW := 2
const LAKES := [Rect2i(2, 4, 2, 2), Rect2i(6, 4, 2, 2)]
var grid: Dictionary[Vector2i, PieceData] = {}
var scout_long_attack := true

func is_lake(pos: Vector2i) -> bool:
	for lake: Rect2i in LAKES:
		if lake.has_point(pos):
			return true
	return false

func is_in_bounds(pos: Vector2i) -> bool:
	return Rect2i(0, 0, 10, 10).has_point(pos)

static func make_army(team: PieceData.Team) -> Array[PieceData]:
	var army: Array[PieceData] = []
	for kind in range(1, 13):
		for i in PieceData.COUNTS[kind]:
			army.append(PieceData.new(kind, team, team * 40 + army.size()))
	return army

func deploy(team: PieceData.Team) -> void:
	var army := make_army(team)
	var first := 6 if team == BLUE else 0
	# Keep at least one open approach for each side.
	while true:
		army.shuffle()
		for i in army.size():
			grid[Vector2i(i % 10, first + floori(i / 10.0))] = army[i]
		if can_move(team):
			return

func get_valid_moves(from: Vector2i) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	var piece: PieceData = grid.get(from)
	if not piece or not piece.is_movable or not is_in_bounds(from) or is_lake(from):
		return moves
	for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var pos := from + direction
		while is_in_bounds(pos) and not is_lake(pos):
			if grid.has(pos):
				if grid[pos].team != piece.team and (scout_long_attack or pos == from + direction):
					moves.append(pos)
				break
			moves.append(pos)
			if piece.special_type != P.SCOUT:
				break
			pos += direction
	return moves

func resolve_combat(attacker: PieceData, defender: PieceData) -> Dictionary:
	var flag := defender.special_type == P.FLAG
	var bomb := defender.special_type == P.BOMB
	var disarm := bomb and attacker.special_type == P.MINER
	var ambush := attacker.special_type == P.SPY and defender.special_type == P.MARSHAL
	var tie := attacker.rank == defender.rank
	var won := disarm or ambush or (not bomb and attacker.rank > defender.rank)
	var winner := attacker if won else defender
	var message := winner.name.to_upper() + " VENCEU"
	if flag:
		message = "BANDEIRA CAPTURADA!"
	elif bomb:
		message = "BOMBA DESARMADA!" if disarm else "BOMBA EXPLODIU!"
	elif ambush:
		message = "ESPIÃO EMBOSCOU O MARECHAL!"
	elif tie:
		message = "EMPATE • AMBOS CAÍRAM"
	return {"winner": null if tie else winner, "loser": null if tie else (defender if won else attacker),
		"tie": tie, "flag_captured": flag, "bomb_disarmed": disarm, "message": message}

# Called only after validation. Combat previews do not mutate the board.
func apply_move(from: Vector2i, to: Vector2i, result: Dictionary) -> void:
	var attacker := grid[from]
	grid.erase(from)
	if result.is_empty():
		grid[to] = attacker
		return
	grid.erase(to)
	if not result.tie:
		var survivor: PieceData = result.winner
		grid[to] = survivor

func can_move(side: int) -> bool:
	for pos in grid:
		if grid[pos].team == side and not get_valid_moves(pos).is_empty():
			return true
	return false

func check_game_over() -> int:
	var flags := [false, false]
	for piece in grid.values():
		if piece.special_type == P.FLAG:
			flags[piece.team] = true
	if not flags[BLUE] or not flags[RED]:
		return BLUE if flags[BLUE] else RED if flags[RED] else DRAW
	var blue := can_move(BLUE)
	var red := can_move(RED)
	if blue and red:
		return ONGOING
	return BLUE if blue else RED if red else DRAW
