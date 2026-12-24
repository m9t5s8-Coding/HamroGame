class_name GreyCistern
extends Arena
## Training ground under the Ringers' Hall. Jorun offers three trials.

## Enemy indices into Arena.ENEMIES: 0 Puddlekin, 1 Bellhusk, 2 Reedback.
const TRIALS: Array[Array] = [[0, 0, 0], [1, 0, 0], [1, 2, 0, 0]]

@export var gate: Stillgate

var trial := 0

var _foes: Array[Enemy] = []


func _ready() -> void:
	Music.play(&"cistern", 2)
	super()
	EventBus.dialogue_action.connect(_on_dialogue_action)
	EventBus.enemy_defeated.connect(_on_enemy_defeated)
	gate.entered.connect(func() -> void: travel(gate.destination, &"hall"))
	gate.set_open(true)


func start_trial(number: int) -> void:
	_clear_foes()
	trial = number
	EventBus.notice.emit("Trial %d" % number)
	Sfx.play(&"bell", player.global_position, 0.0, 0.8)
	await get_tree().create_timer(1.2, false).timeout
	if not is_inside_tree() or trial != number:
		return
	var roster: Array = TRIALS[number - 1]
	for i in roster.size():
		var along := (i - (roster.size() - 1) * 0.5) * 3.2
		var foe := spawn_enemy(Vector3(along, 0.3, -9.0 + absf(along) * 0.4), ENEMIES[roster[i]])
		Burst.spawn(self, foe.global_position + Vector3.UP * 0.5, Color("bfeaff"), 16, 5.0, 0.1)
		_foes.append(foe)


func _on_enemy_defeated(enemy: Node3D) -> void:
	if not _foes.has(enemy):
		return
	_foes.erase(enemy)
	if not _foes.is_empty() or trial == 0:
		return
	var done := trial
	trial = 0
	var flag := StringName("trial_%d" % done)
	# The first clear teaches a full level; repeats still pay a little.
	GameState.add_xp_share(0.2 if GameState.has_flag(flag) else 1.0)
	GameState.set_flag(flag)
	EventBus.notice.emit("Trial %d complete" % done)


func _on_dialogue_action(action: String) -> void:
	if action.begins_with("trial:"):
		start_trial(int(action.trim_prefix("trial:")))
	elif action == "refill":
		player.refill()


func _clear_foes() -> void:
	for foe in _foes:
		if is_instance_valid(foe):
			foe.queue_free()
	_foes.clear()


func _after_defeat() -> void:
	trial = 0
	_clear_foes()
	player.revive()
