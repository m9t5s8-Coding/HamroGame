class_name ThreadEffect
extends SkillEffect
## A quick ranged hit that carries the current Tone and can set off a Chord.


func apply(player: Player, skill: SkillData, aim: SkillAim) -> void:
	var from := player.global_position + Vector3.UP * 1.1
	var to := aim.point + Vector3.UP * 0.8
	if aim.target:
		to = aim.target.hurtbox.global_position
		Tone.strike(aim.target, player.tone, player.make_hit(skill.multiplier, skill.composure, true), player.global_position)
		Burst.spawn(player.get_parent(), to, Tone.COLOURS[player.tone], 8, 5.0, 0.08)
		GameFeel.hit_stop(0.03)
	Bolt.spawn(player.get_parent(), from, to, Tone.COLOURS[player.tone], 0.07, 0.25 if player.tone == Tone.Type.VOLT else 0.0)
	Sfx.play(Tone.SOUNDS[player.tone], from, -3.0, 1.5)
	var ground := aim.target.global_position if aim.target else aim.point
	if ChordResolver.resolve_touch(ground, player.tone, player.get_parent(), player):
		player.on_chord_formed()
