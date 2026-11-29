extends RefCounted

const ProgressData = preload("res://scripts/core/progress_data.gd")

const SAVE_PATH := "user://math_plane_plane.cfg"
const DEFAULT_ITEM := "padrao"
const DEFAULT_PILOT := "girl"
const SEASON_KEYS := {
	"verao": "summer",
	"outono": "autumn",
	"inverno": "winter",
	"primavera": "spring",
}
const DIFFICULTY_KEYS := {
	"parts": "explorer",
	"body": "pilot",
	"skin": "commander",
}


static func is_unlocked(category: String, item: String) -> bool:
	if not DIFFICULTY_KEYS.has(category):
		return false
	if item == DEFAULT_ITEM:
		return true
	if not SEASON_KEYS.has(item):
		return false
	return ProgressData.get_best_stars(SEASON_KEYS[item], DIFFICULTY_KEYS[category]) == 3


static func read_selection() -> Dictionary:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	var selection := {}
	for category in DIFFICULTY_KEYS:
		var item := str(config.get_value("plane", category, DEFAULT_ITEM))
		selection[category] = item if is_unlocked(category, item) else DEFAULT_ITEM

	var pilot := str(config.get_value("plane", "pilot", DEFAULT_PILOT))
	selection["pilot"] = pilot if pilot in ["boy", "girl"] else DEFAULT_PILOT
	return selection


static func save_selection(selection: Dictionary) -> Error:
	var config := ConfigFile.new()
	for key in selection:
		config.set_value("plane", key, selection[key])
	return config.save(SAVE_PATH)
