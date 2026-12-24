class_name PullEffect
extends SkillEffect
## Drags light enemies to you. Against something too heavy, drags you to it instead.

@export var stop_distance := 2.0


func apply(player: Player, skill: SkillData, aim: SkillAim) -> void:
	var from := player.global_position + Vector3.UP * 1.1
	if aim.target == null:
		Bolt.spawn(player.get_parent(), from, aim.point + Vector3.UP * 0.8, Color("fff3c4"), 0.05)
		return
	var target := aim.target
	Bolt.spawn(player.get_parent(), from, target.hurtbox.global_position, Color("fff3c4"), 0.09)
	Sfx.play(&"swing", from, 0.0, 0.7)
	target.hurtbox.receive(player.make_hit(skill.multiplier, skill.composure, true))
	var gap := target.global_position - player.global_position
	gap.y = 0.0
	if target.is_heavy:
		player.yank(gap.normalized(), maxf(gap.length() - stop_distance - 1.0, 0.0))
	else:
		target.yank_to(player.global_position + gap.normalized() * stop_distance)
	var wide := GameState.perk(&"pull_wide")
	if wide <= 0.0:
		return
	for other: Enemy in player.get_tree().get_nodes_in_group(&"enemies"):
		if other != target and not other.is_heavy and other.global_position.distance_to(aim.point) < wide:
			var offset := other.global_position - player.global_position
			offset.y = 0.0
			other.yank_to(player.global_position + offset.normalized() * stop_distance)
