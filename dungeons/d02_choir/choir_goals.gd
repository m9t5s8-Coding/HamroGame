class_name ChoirGoals
## The optional goals of the Rootbound Choir, for the gate panel and the results.

const GOALS: Dictionary[StringName, String] = {
	&"goal:d02_quiet": "Pass the sleepers without waking one",
	&"goal:d02_rehearsal": "Find the rehearsal room",
	&"goal:d02_unbroken": "Finish without being defeated",
}


static func list() -> String:
	var lines: Array[String] = []
	for flag in GOALS:
		lines.append("%s  %s" % ["[done]" if GameState.has_flag(flag) else "[    ]", GOALS[flag]])
	return "\n".join(lines)


static func panel() -> Dictionary:
	var resuming := not GameState.has_flag(&"d02:finished") and (GameState.has_flag(&"d02:echo_1") or GameState.has_flag(&"d02:echo_2"))
	var text := "Three voices.  For level 12; you are level %d.  Quiet and Ember help here.\nReward: %s\n%s" % [
			GameState.level, "The Last Baton" if not GameState.items.has(&"last_baton") else "already yours", list()]
	return {"speaker": "The Rootbound Choir", "start": [{"go": "a"}], "nodes": {"a": {"text": text, "choices": [
			{"text": "Go on from the last Echo Bell." if resuming else "Go in and listen.", "do": "gate:choir"}, {"text": "Not yet."}]}}}
