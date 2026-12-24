class_name SkillEffect
extends Resource
## What a skill does at the moment it is released. Subclass this for a new kind of skill;
## new skills that reuse an existing effect only need a new SkillData file.


func apply(_player: Player, _skill: SkillData, _aim: SkillAim) -> void:
	pass
