# SaveManager.gd
# Serializes all runtime state to a JSON file in user://save.json.
extends Node

const SAVE_PATH := "user://save.json"

func save_game() -> bool:
	var data: Dictionary = {
		"aether": AetherManager.to_dict(),
		"game_state": GameState.to_dict(),
		"book": BookManager.to_dict(),
		"dialogue": DialogueManager.to_dict(),
		"paths": PathManager.to_dict(),
	}
	var json := JSON.stringify(data, "\t")
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not open save file for writing.")
		return false
	file.store_string(json)
	file.close()
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var json := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(json)
	if parsed == null:
		push_error("Save file is corrupt.")
		return false
	AetherManager.from_dict(parsed.get("aether", {}))
	GameState.from_dict(parsed.get("game_state", {}))
	BookManager.from_dict(parsed.get("book", {}))
	DialogueManager.from_dict(parsed.get("dialogue", {}))
	PathManager.from_dict(parsed.get("paths", {}))
	return true

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
