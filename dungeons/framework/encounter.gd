class_name Encounter
extends Node3D
## A fight in a room: waves of enemies, doors that seal, and a flag so it stays won.

signal cleared

var flag: StringName
## Floor area that starts the fight, centred here.
var half_size := Vector2(6, 6)
## Each wave is an Array of [scene, offset].
var waves: Array = []
## Closed until the fight is won.
var exits: Array[Portcullis] = []
## Closed only during the fight.
var entrances: Array[Portcullis] = []
var arena: Arena

var foes: Array[Enemy] = []
var running := false
var _wave := 0


func _ready() -> void:
	EventBus.enemy_defeated.connect(_on_enemy_defeated)
	var won := GameState.has_flag(flag)
	for door in exits:
		door.set_open(won, true)
	for door in entrances:
		door.set_open(true, true)


func is_won() -> bool:
	return GameState.has_flag(flag)


func _physics_process(_delta: float) -> void:
	if running or is_won():
		return
	var offset := arena.player.global_position - global_position
	if absf(offset.x) < half_size.x and absf(offset.z) < half_size.y and absf(offset.y) < 3.0:
		start()


func start() -> void:
	running = true
	_wave = 0
	for door in entrances:
		door.set_open(false)
	_send()


func _send() -> void:
	for entry: Array in waves[_wave]:
		var foe := arena.spawn_enemy(global_position + entry[1] + Vector3.UP * 0.2, entry[0])
		Burst.spawn(arena, foe.global_position + Vector3.UP * 0.6, Color("bfeaff"), 14, 5.0, 0.1)
		foes.append(foe)


func _on_enemy_defeated(enemy: Node3D) -> void:
	if not foes.has(enemy):
		return
	foes.erase(enemy)
	if not foes.is_empty():
		return
	_wave += 1
	if _wave < waves.size():
		get_tree().create_timer(0.8, false).timeout.connect(_send)
		return
	running = false
	GameState.set_flag(flag)
	for door in exits + entrances:
		door.set_open(true)
	Sfx.play(&"bell", arena.player.global_position, 2.0, 0.8)
	EventBus.happened.emit(String(flag))
	cleared.emit()
