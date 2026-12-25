class_name Hearing
## Noise in the world. Anything in the "listeners" group is told where it came from.
## Rain hides sound and pollen carries it further. A field cast far away is a lure.

const RUN := 8.0
const SPRINT := 15.0
const WALK := 2.0
const SWING := 7.0
const BLOW := 14.0
const SPELL := 13.0
const CHORD := 20.0

## How loud the player was just now, for the HUD. Fades there.
static var last_level := 0.0


## by_player also applies quiet gear and shows on the HUD.
static func noise(from: Node, at: Vector3, reach: float, by_player := true) -> void:
	if by_player:
		reach *= 1.0 - minf(GameState.perk(&"quiet"), 0.8)
	if WorldSky.raining_here:
		reach *= 0.5
	for drift: PollenDrift in from.get_tree().get_nodes_in_group(&"pollen"):
		if drift.contains(at):
			reach *= PollenDrift.CARRY
			drift.stir()
			break
	if by_player:
		last_level = maxf(last_level, reach)
	from.get_tree().call_group(&"listeners", &"hear", at, reach)
