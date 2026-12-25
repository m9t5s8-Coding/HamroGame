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
	else:
		var singer := _singer_near(player, aim.point, skill.max_range)
		if singer:
			to = singer.global_position + Vector3.UP * 1.6
			singer.interrupt()
	Bolt.spawn(player.get_parent(), from, to, Tone.COLOURS[player.tone], 0.07, 0.25 if player.tone == Tone.Type.VOLT else 0.0)
	Sfx.play(Tone.SOUNDS[player.tone], from, -3.0, 1.5)
	var ground := aim.target.global_position if aim.target else aim.point
	if ChordResolver.resolve_touch(ground, player.tone, player.get_parent(), player):
		player.on_chord_formed()


## A thread can touch a singer in roughly the direction it is thrown.
static func _singer_near(player: Player, point: Vector3, reach: float) -> RootSinger:
	var ahead := point - player.global_position
	ahead.y = 0.0
	for singer: RootSinger in player.get_tree().get_nodes_in_group(&"singers"):
		var offset := singer.global_position - player.global_position
		offset.y = 0.0
		if singer.calling and offset.length() < reach + 3.0 and ahead.angle_to(offset) < 0.22:
			return singer
	return null
