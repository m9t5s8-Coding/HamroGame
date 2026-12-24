class_name SaveGame
## One save slot as JSON. Writes to a temporary file first and keeps the previous save.

const VERSION := 1
const FOLDER := "user://saves"
const PATH := "user://saves/slot_1.json"

## Only the title screen turns this on, so tests and single scenes never touch a real save.
static var enabled := false


static func exists(path := PATH) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


static func save(path := PATH) -> bool:
	if not enabled:
		return false
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Could not write the save: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify({"version": VERSION, "state": GameState.to_dict(), "quests": Quests.to_dict()}, "\t"))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


static func load_game(path := PATH) -> bool:
	for candidate: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(candidate)) != OK or json.data is not Dictionary:
			continue
		var data: Dictionary = json.data
		if data.get("state") is Dictionary and data.get("quests") is Dictionary:
			GameState.from_dict(data.state)
			Quests.from_dict(data.quests)
			return true
	return false
