class_name FirstBellGoals
## The optional goals of Cistern of the First Bell, for the gate panel and the results.

const GOALS: Dictionary[StringName, String] = {
	&"goal:d01_school": "Find the drowned schoolroom",
	&"goal:d01_rang_back": "Ring Ondru back three times in one visit",
	&"goal:d01_unbroken": "Finish without being defeated",
}


static func list() -> String:
	var lines: Array[String] = []
	for flag in GOALS:
		lines.append("%s  %s" % ["[done]" if GameState.has_flag(flag) else "[    ]", GOALS[flag]])
	return "\n".join(lines)


static func panel() -> Dictionary:
	var resuming := range(1, 5).any(func(i: int) -> bool: return GameState.has_flag("d01:echo_%d" % i)) and not GameState.has_flag(&"kite_cloak")
	var text := "One toll.  For level 6; you are level %d.  Tide and Volt help here.\nReward: %s\n%s" % [
			GameState.level, "Kite-cloak, Clapper Charm" if not GameState.has_flag(&"kite_cloak") else "already yours", list()]
	return {"speaker": "Cistern of the First Bell", "start": [{"go": "a"}], "nodes": {"a": {"text": text, "choices": [
			{"text": "Go on from the last Echo Bell." if resuming else "Strike the gate.", "do": "gate:enter"}, {"text": "Not yet."}]}}}
