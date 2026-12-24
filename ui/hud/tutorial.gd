class_name Tutorial
extends Node
## Teaches one thing at a time, when it is first useful. Doing it, or enough time, ends each hint.

const PATIENCE := 14.0

var arena: Arena
var text := ""

var _steps: Array[Array] = []
var _current := -1
var _shown := 0.0
var _walked := 0.0
var _did: Dictionary[StringName, bool] = {}


func _ready() -> void:
	var player := arena.player
	var always := func() -> bool: return true
	var fighting := func() -> bool: return _enemy_within(15.0)
	# id, text, when to show it, what finishes it
	_steps = [
		[&"move", "{move} to walk.  Look around with the {look}.", always, func() -> bool: return _walked > 6.0],
		[&"jump", "{jump}  jump", always, _pressed.bind(&"jump")],
		[&"dash", "{dash}  dash. Keep holding it to sprint.", always, _pressed.bind(&"dash")],
		[&"use", "{interact}  talk to people and use things", func() -> bool: return player.nearby != null, _pressed.bind(&"interact")],
		[&"attack", "{attack}  attack.  Hold {heavy} for a heavy blow.", fighting, _pressed.bind(&"attack")],
		[&"field", "{skill_2}  lay your Tone on the ground.  Tide makes enemies wet.", fighting, _pressed.bind(&"skill_2")],
		[&"tone", "{swap_tone}  change Tone.  Volt on a Tide field makes a Chord: Live Water.", fighting, _pressed.bind(&"swap_tone")],
		[&"guard", "{guard}  guard.  Tap it just before a blow lands to parry.", fighting, _pressed.bind(&"guard")],
		[&"flask", "{flask}  drink from a flask", func() -> bool: return player.health.ratio() < 0.5, _pressed.bind(&"flask")],
		[&"lock", "{lock_on}  look at one enemy, if you want to.  Press again to let go.", func() -> bool: return _enemy_within(12.0) and GameState.level >= 2, _pressed.bind(&"lock_on")],
		[&"grow", "{character}  spend your new points", func() -> bool: return GameState.points > 0, _pressed.bind(&"character")],
	]


func _process(delta: float) -> void:
	var player := arena.player
	if not Settings.on("hints") or player.state == Player.State.TALK:
		text = ""
		return
	if player.is_on_floor():
		_walked += Vector2(player.velocity.x, player.velocity.z).length() * delta
	for action: StringName in [&"jump", &"dash", &"interact", &"attack", &"skill_2", &"swap_tone", &"guard", &"flask", &"lock_on", &"character"]:
		if Input.is_action_just_pressed(action):
			_did[action] = true
	if _current < 0:
		text = ""
		for i in _steps.size():
			if not GameState.has_flag(_flag(i)) and _steps[i][2].call():
				_current = i
				_shown = 0.0
				_did.clear()
				break
		return
	_shown += delta
	text = InputLabel.fill(_steps[_current][1])
	if (_shown > 1.5 and _steps[_current][3].call()) or _shown > PATIENCE:
		GameState.set_flag(_flag(_current))
		_current = -1


func _flag(index: int) -> StringName:
	return StringName("tut:" + _steps[index][0])


func _pressed(action: StringName) -> bool:
	return _did.has(action)


func _enemy_within(reach: float) -> bool:
	return get_tree().get_nodes_in_group(&"enemies").any(func(enemy: Enemy) -> bool:
		return enemy.global_position.distance_to(arena.player.global_position) < reach)
