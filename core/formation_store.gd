extends RefCounted

# Row-major order, from the player's front line to the back row.
const VERSION := 1
const SIZE := 40
var path := "user://formation.json"
var recovered := false

func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")

func _read(file_path: String) -> Array[int]:
	var layout: Array[int] = []
	if not FileAccess.file_exists(file_path):
		return layout
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_path)) != OK:
		return layout
	var data = json.data
	if not data is Dictionary or not data.get("version") is float or data.version != VERSION:
		return layout
	var cells = data.get("cells")
	if not cells is Array or cells.size() != SIZE:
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

func read() -> Array[int]:
	recovered = false
	var layout := _read(path)
	if layout.is_empty():
		layout = _read(path + ".bak")
		recovered = not layout.is_empty()
	return layout

func save(layout: Array[int]) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify({"version": VERSION, "cells": layout}))
	file.close()
	if _read(temp) != layout or layout.is_empty():
		DirAccess.remove_absolute(temp)
		return false
	if not _read(path).is_empty():
		if DirAccess.rename_absolute(path, path + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(temp, path) == OK
