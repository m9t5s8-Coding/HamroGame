class_name TalentTree
## The Weaver's nine nodes: three threads of three. Each node needs the one above it.
## Nodes change how skills behave; their effects are read through GameState.perk().

const BRANCHES: Array[String] = ["Loom", "Shuttle", "Tangle"]
## id: [branch, row, name, cost, perk, amount, description]
const NODES: Dictionary[StringName, Array] = {
	&"wide_warp": [0, 0, "Wide Warp", 1, &"field_radius", 0.2, "Cast Field covers a wider circle."],
	&"long_thread": [0, 1, "Long Thread", 1, &"field_time", 0.5, "Fields last half as long again."],
	&"kept_cloth": [0, 2, "Kept Cloth", 2, &"field_keep", 1.0, "Fields stay until you replace them, but you may only have two."],
	&"quick_step": [1, 0, "Quick Step", 1, &"loom_quick", 1.5, "Loom Step is ready again sooner."],
	&"both_ends": [1, 1, "Both Ends", 1, &"loom_twin", 1.0, "Loom Step leaves a field where you land as well."],
	&"slipknot": [1, 2, "Slipknot", 2, &"slipknot", 1.0, "A Clear Moment makes every skill ready at once."],
	&"snag": [2, 0, "Snag", 1, &"snag", 0.3, "Enemies standing in your fields lose Composure faster."],
	&"knot": [2, 1, "Knot", 1, &"pull_wide", 3.5, "Pull Thread also drags light enemies near your target."],
	&"last_stitch": [2, 2, "Last Stitch", 2, &"finisher_field", 1.0, "The fourth hit of a combo lays your current Tone."],
}


static func needs(id: StringName) -> StringName:
	for other in NODES:
		if NODES[other][0] == NODES[id][0] and NODES[other][1] == NODES[id][1] - 1:
			return other
	return &""


static func cost(id: StringName) -> int:
	return NODES[id][3]
