class_name OpponentAI
extends RefCounted

enum Level { EASY, MEDIUM, HARD }
const LABELS := ["Fácil", "Médio", "Difícil"]
const MEMORY_SIZE := [2, 6, 40]
const RED := PieceData.Team.RED
const BLUE := PieceData.Team.BLUE
const P := PieceData.PieceType
const DIRECTIONS := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const NONE := Vector2i(-1, -1)

var level: Level = Level.MEDIUM
# Keys identify physical tokens, never ranks. Values are snapshots from duels.
var known: Dictionary[PieceData, PieceData] = {}
var moved: Dictionary[PieceData, bool] = {}
var recent: Array[Vector2i] = []

func deploy(board: BoardLogic) -> void:
	known.clear()
	moved.clear()
	recent.clear()
	board.deploy(RED)
	var flag := Vector2i(randi_range(0, 9), 0)
	var locked: Array[Vector2i] = []
	_place(board, flag, P.FLAG, locked)
	for direction: Vector2i in DIRECTIONS:
		var cell := flag + direction
		if board.is_in_bounds(cell):
			_place(board, cell, P.BOMB, locked)
	_place(board, flag + 2 * Vector2i.DOWN, P.COLONEL, locked)
	# Keep a scout in an open lane even when a swap displaced the last mobile unit.
	_place(board, Vector2i([0, 1, 4, 5, 8, 9].pick_random(), 3), P.SCOUT, locked)

func _place(board: BoardLogic, cell: Vector2i, kind: int, locked: Array[Vector2i]) -> void:
	for pos in board.grid:
		var unit := board.grid[pos]
		if unit.team == RED and pos not in locked and unit.special_type == kind:
			board.grid[pos] = board.grid[cell]
			board.grid[cell] = unit
			locked.append(cell)
			return

func observe(attacker: PieceData, defender: PieceData, from: Vector2i, result: Dictionary) -> void:
	if attacker.team == RED:
		recent.push_front(from)
		recent.resize(mini(6, recent.size()))
	else:
		moved[attacker] = true
	if not defender:
		return
	var blue := attacker if attacker.team == BLUE else defender
	known.erase(blue)
	if result.winner != blue:
		moved.erase(blue)
		return
	known[blue] = PieceData.new(blue.special_type, BLUE)
	if known.size() > MEMORY_SIZE[level]:
		known.erase(known.keys()[0])

func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

func choose(board: BoardLogic) -> Array[Vector2i]:
	var flag := NONE
	var enemies: Array[Vector2i] = []
	var invasion := NONE
	for pos in board.grid:
		var piece := board.grid[pos]
		if piece.team == BLUE:
			enemies.append(pos)
		elif piece.special_type == P.FLAG:
			flag = pos
	for pos in enemies:
		var memory: PieceData = known.get(board.grid[pos])
		if memory and not memory.is_movable:
			continue
		if distance(pos, flag) <= 4 and (invasion == NONE or distance(pos, flag) < distance(invasion, flag)):
			invasion = pos
	var routes := {}
	var best := -INF
	var choice: Array[Vector2i] = []
	for pos in board.grid:
		var unit := board.grid[pos]
		if unit.team != RED or not unit.is_movable:
			continue
		var moves := board.get_valid_moves(pos)
		if moves.is_empty():
			continue
		var goal := _objective(board, unit, pos, enemies, invasion, flag)
		if level == Level.HARD and not routes.has(goal):
			routes[goal] = _distances(board, goal)
		var steps: Dictionary = routes.get(goal, {})
		for dest in moves:
			var score := _score(board, unit, pos, dest, goal, flag, invasion)
			if steps.has(pos) and steps.has(dest) and (dest == goal or not board.grid.has(dest)):
				var progress: int = steps[pos] - steps[dest]
				score += 4 * signi(progress)
			if score > best:
				best = score
				choice = [pos, dest]
	return choice

# Reverse breadth-first search. Occupied cells can start a route, never cross one.
func _distances(board: BoardLogic, goal: Vector2i) -> Dictionary[Vector2i, int]:
	var steps: Dictionary[Vector2i, int] = {goal: 0}
	var queue: Array[Vector2i] = [goal]
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for direction: Vector2i in DIRECTIONS:
			var cell := current + direction
			if steps.has(cell) or not board.is_in_bounds(cell) or board.is_lake(cell):
				continue
			steps[cell] = steps[current] + 1
			if not board.grid.has(cell):
				queue.append(cell)
	return steps

func _objective(board: BoardLogic, unit: PieceData, pos: Vector2i, enemies: Array[Vector2i],
		invasion: Vector2i, flag: Vector2i) -> Vector2i:
	if invasion != NONE and distance(pos, flag) <= 5:
		return invasion
	var goal := Vector2i(pos.x, 9)
	var best := -INF
	for cell in enemies:
		var token := board.grid[cell]
		var memory: PieceData = known.get(token)
		var value := -float(distance(pos, cell))
		if memory:
			if board.resolve_combat(unit, memory).winner != unit:
				continue
			value += 8 if memory.special_type == P.BOMB else 4
		elif level == Level.HARD and not moved.has(token):
			value += cell.y * 0.35
		if value > best:
			best = value
			goal = cell
	return goal

func _score(board: BoardLogic, unit: PieceData, pos: Vector2i, dest: Vector2i,
		goal: Vector2i, flag: Vector2i, invasion: Vector2i) -> float:
	var noise: float = [12.0, 3.5, 1.2][level]
	var score := randf() * noise + 1.5 * (distance(pos, goal) - distance(dest, goal))
	score += signi(dest.y - pos.y)
	score -= recent.count(dest) * 3.0
	var token: PieceData = board.grid.get(dest)
	var memory: PieceData = known.get(token) if token else null
	var survives := true
	if memory:
		var result := board.resolve_combat(unit, memory)
		survives = result.winner == unit
		if survives:
			score += 18 + maxi(0, memory.rank)
		elif result.tie:
			score += 3
		else:
			return score - 50
	elif token:
		score += 6
		if level != Level.EASY:
			# A token that has moved cannot be a bomb.
			if moved.has(token):
				score += unit.rank * 0.7
			elif unit.special_type in [P.SCOUT, P.MINER]:
				score += 5
			elif unit.rank >= 8 or unit.special_type == P.SPY:
				score -= 8
	if invasion != NONE:
		if dest == invasion:
			score += 60 if distance(dest, flag) == 1 else 12
		elif level != Level.EASY and goal == invasion:
			score += 3 * signi(distance(pos, invasion) - distance(dest, invasion))
	if level != Level.EASY:
		if distance(pos, flag) <= 2 and distance(dest, flag) > 2 and invasion == NONE:
			score -= 5
		if _exposed(board, flag, pos, dest, survives, null):
			score -= 100
	if level == Level.HARD and survives and _exposed(board, dest, pos, dest, true, unit):
		score -= 10 + unit.rank * 1.5
	return score

# Trace the first occupied cell on each ray after the candidate move.
# For the flag, also treat an unidentified neighbor as an immediate threat.
func _exposed(board: BoardLogic, center: Vector2i, origin: Vector2i, dest: Vector2i,
		survives: bool, defender: PieceData) -> bool:
	for direction: Vector2i in DIRECTIONS:
		var cell := center + direction
		while board.is_in_bounds(cell) and not board.is_lake(cell):
			if cell == dest and survives:
				break
			if cell != origin and cell != dest and board.grid.has(cell):
				var token := board.grid[cell]
				if token.team == RED:
					break
				var memory: PieceData = known.get(token)
				var adjacent := cell == center + direction
				if not memory:
					if not defender and adjacent:
						return true
					break
				if memory.is_movable and (adjacent or (board.scout_long_attack and memory.special_type == P.SCOUT)):
					if not defender or board.resolve_combat(memory, defender).winner != defender:
						return true
				break
			cell += direction
	return false
