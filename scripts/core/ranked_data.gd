extends RefCounted

const SAVE_PATH := "user://math_plane_ranking.cfg"
const DURATION := 90.0
const MENU := "res://scenes/ui/ranked_menu.tscn"
const GAME := "res://scenes/gameplay/ranked.tscn"
const MODES := {1: "Explorador", 2: "Piloto", 3: "Comandante"}

static var difficulty: int = 1
static var pending_score: int = -1


static func get_entries() -> Array[Dictionary]:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	var entries: Array[Dictionary] = []
	for entry in config.get_value("ranking", "entries", []):
		if entry is Dictionary and entry.has_all(["name", "score", "difficulty"]):
			entries.append(entry)
	return entries


static func get_entries_for_difficulty(mode: int) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for entry in get_entries():
		if int(entry["difficulty"]) == mode:
			entries.append(entry)
	return entries


static func save_result(player_name: String) -> Error:
	var clean_name := player_name.strip_edges()
	if pending_score < 0 or clean_name.is_empty() or clean_name.length() > 24:
		return ERR_INVALID_PARAMETER

	var entries := get_entries()
	var insertion_index := entries.size()
	for index in range(entries.size()):
		if int(entries[index]["score"]) < pending_score:
			insertion_index = index
			break
	entries.insert(insertion_index, {
		"name": clean_name,
		"score": pending_score,
		"difficulty": difficulty,
	})

	var config := ConfigFile.new()
	config.set_value("ranking", "entries", entries)
	var error := config.save(SAVE_PATH)
	if error == OK:
		pending_score = -1
	return error
