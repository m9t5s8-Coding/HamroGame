extends Node
## Follows the quests in data/quests/quests.json. A step finishes when its event has
## happened, even if that was before the quest reached it, so order never traps a player.

signal updated

const FILE := "res://data/quests/quests.json"

## Quest id to current step.
var active: Dictionary[String, int] = {}
var tracked := ""

var _all: Dictionary = {}


func _ready() -> void:
	_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	EventBus.happened.connect(_on_happened)
	EventBus.dialogue_action.connect(_on_dialogue_action)


func reset() -> void:
	active.clear()
	tracked = ""


func start(id: String) -> void:
	if active.has(id) or is_done(id) or not _all.has(id):
		return
	active[id] = 0
	tracked = id
	EventBus.notice.emit(_all[id].title)
	_advance(id)


func is_done(id: String) -> bool:
	return GameState.has_flag(StringName("done:" + id))


func title() -> String:
	return _all[tracked].title if active.has(tracked) else ""


## The region the tracked quest happens in.
func region() -> StringName:
	return StringName(_all[tracked].get("region", "dhunvale")) if active.has(tracked) else &""


func objective() -> String:
	if not active.has(tracked):
		return ""
	var step := _step(tracked)
	var need: int = int(step.get("count", 1))
	return step.text + ("  %d/%d" % [_seen(step.event), need] if need > 1 else "")


## Map position of the current step, "npc:id", or null.
func target() -> Variant:
	return _step(tracked).get("at") if active.has(tracked) else null


## Conditions used by dialogue: flags, "done:x", "quest:x:step", "rain", "night".
## Join with " & "; put ! in front to negate.
func check(condition: String) -> bool:
	for part in condition.split("&"):
		var term := part.strip_edges()
		var wanted := not term.begins_with("!")
		if _holds(term.trim_prefix("!")) != wanted:
			return false
	return true


func to_dict() -> Dictionary:
	return {"active": active, "tracked": tracked}


func from_dict(data: Dictionary) -> void:
	reset()
	for id: String in data.get("active", {}):
		if _all.has(id):
			active[id] = clampi(int(data.active[id]), 0, _all[id].steps.size() - 1)
	tracked = str(data.get("tracked", ""))
	updated.emit()


func _holds(term: String) -> bool:
	match term:
		"rain": return WorldSky.raining_here
		"night": return GameState.hour >= 20.0 or GameState.hour < 5.5
	if term.begins_with("quest:"):
		var bits := term.split(":")
		return active.get(bits[1], -1) == int(bits[2])
	return GameState.has_flag(StringName(term))


func _step(id: String) -> Dictionary:
	return _all[id].steps[active[id]]


## An event ending in * counts how many different matching things happened.
func _seen(event: String) -> int:
	if event.ends_with("*"):
		return GameState.count_flags("did:" + event.trim_suffix("*"))
	return 1 if GameState.has_flag(StringName("did:" + event)) else 0


func _on_happened(event: String) -> void:
	GameState.set_flag(StringName("did:" + event))
	for id: String in active.keys():
		_advance(id)
	SaveGame.save()


func _advance(id: String) -> void:
	while active.has(id) and _seen(_step(id).event) >= int(_step(id).get("count", 1)):
		tracked = id
		if active[id] + 1 < _all[id].steps.size():
			active[id] += 1
		else:
			_finish(id)
	updated.emit()


func _finish(id: String) -> void:
	var quest: Dictionary = _all[id]
	active.erase(id)
	GameState.set_flag(StringName("done:" + id))
	GameState.add_xp_share(quest.get("xp", 0.5))
	GameState.add_chimes(40 + 10 * GameState.level)
	for item: String in quest.get("items", []):
		GameState.add_item(StringName(item))
	EventBus.notice.emit("Finished: " + quest.title)
	if quest.has("next"):
		start(quest.next)
	elif not active.is_empty():
		tracked = active.keys()[0]


func _on_dialogue_action(action: String) -> void:
	if action.begins_with("event:"):
		EventBus.happened.emit(action.trim_prefix("event:"))
	elif action.begins_with("quest:"):
		start(action.trim_prefix("quest:"))
