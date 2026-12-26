extends RefCounted

# Row-major order, from the player's front line to the back row.
const VERSION := 2
const DEFAULT_NAME := "Minha formação"
var path := "user://formation.json"
var recovered := false

func validate(cells: Variant) -> Array[int]:
	var layout: Array[int] = []
	if not cells is Array or cells.size() != 40:
		return layout
	var counts := PieceData.COUNTS.duplicate()
	for value in cells:
		if not (value is float or value is int) or value < 1 or value >= counts.size() or value != int(value):
			return []
		var kind := int(value)
		counts[kind] -= 1
		if counts[kind] < 0:
			return []
		layout.append(kind)
	return layout

func _read(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_path)) != OK:
		return {}
	var data = json.data
	if not data is Dictionary or not data.get("version") is float:
		return {}
	if data.version == 1:
		data = {"version": VERSION, "formations": {DEFAULT_NAME: data.get("cells")}}
	if data.version != VERSION or not data.get("formations") is Dictionary:
		return {}
	var result := {}
	for title in data.formations:
		var layout := validate(data.formations[title])
		if layout.is_empty() or title.strip_edges().is_empty():
			return {}
		result[title] = layout
	return result

func list_local() -> Dictionary:
	recovered = false
	var entries := _read(path)
	if entries.is_empty():
		entries = _read(path + ".bak")
		recovered = not entries.is_empty()
	return entries

func read(title := DEFAULT_NAME) -> Array[int]:
	var entries := list_local()
	if entries.has(title):
		return entries[title]
	return []

func save(layout: Array[int], title := DEFAULT_NAME) -> bool:
	title = title.strip_edges()
	if title.is_empty() or title.length() > 40 or validate(layout).is_empty():
		return false
	var entries := list_local()
	if entries.is_empty() and FileAccess.file_exists(path):
		return false
	entries[title] = layout
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify({"version": VERSION, "formations": entries}))
	file.close()
	if _read(temp) != entries:
		DirAccess.remove_absolute(temp)
		return false
	if not recovered and FileAccess.file_exists(path):
		if DirAccess.rename_absolute(path, path + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(temp, path) == OK
