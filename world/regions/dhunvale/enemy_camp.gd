class_name EnemyCamp
extends Node3D
## Enemies that appear as the player approaches and come back some hours after being beaten.

const REST_HOURS := 8.0

var id := ""
## Indices into Arena.ENEMIES.
var roster: Array = []
var arena: Arena
var wake_range := 30.0
var sleep_range := 58.0

var foes: Array[Enemy] = []
var _awake := false
var _beaten_for := INF


func _ready() -> void:
	EventBus.enemy_defeated.connect(_on_enemy_defeated)


func _physics_process(delta: float) -> void:
	_beaten_for += delta / WorldSky.SECONDS_PER_HOUR
	var away := arena.player.global_position.distance_to(global_position)
	if not _awake and away < wake_range and _beaten_for > REST_HOURS:
		_wake()
	elif _awake and away > sleep_range:
		sleep()


func sleep() -> void:
	_awake = false
	for foe in foes:
		if is_instance_valid(foe):
			foe.queue_free()
	foes.clear()


func _wake() -> void:
	_awake = true
	for i in roster.size():
		var angle := TAU * i / roster.size() + 0.4
		var spot := ValleyShape.ground(global_position.x + cos(angle) * 4.0, global_position.z + sin(angle) * 4.0)
		foes.append(arena.spawn_enemy(spot + Vector3.UP * 0.3, Arena.ENEMIES[roster[i]]))


func _on_enemy_defeated(enemy: Node3D) -> void:
	if not foes.has(enemy):
		return
	foes.erase(enemy)
	if foes.is_empty():
		_awake = false
		_beaten_for = 0.0
		EventBus.happened.emit("camp:" + id)
