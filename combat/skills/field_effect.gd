class_name FieldEffect
extends SkillEffect
## Lays the current Tone on the ground and strikes whatever is inside.

@export var radius := 3.5
@export var duration := 8.0


func apply(player: Player, skill: SkillData, aim: SkillAim) -> void:
	var field := ToneField.spawn(player.get_parent(), aim.point, player.tone, radius * (1.0 + GameState.perk(&"field_radius")),
			INF if GameState.perk(&"field_keep") > 0.0 else duration * (1.0 + GameState.perk(&"field_time")))
	Sfx.play(Tone.SOUNDS[player.tone], field.global_position)
	Burst.spawn(player.get_parent(), field.global_position, Tone.COLOURS[player.tone].lightened(0.6), 24, 7.0, 0.12)
	for enemy: Enemy in player.get_tree().get_nodes_in_group(&"enemies"):
		if field.contains(enemy.global_position):
			Tone.strike(enemy, player.tone, player.make_hit(skill.multiplier, skill.composure, true), field.global_position)
	if ChordResolver.resolve_field(field, player):
		player.on_chord_formed()
