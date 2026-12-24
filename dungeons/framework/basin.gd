class_name Basin
extends Node3D
## A rectangular body of water that moves between set levels, carrying anything that floats.

signal settled

## Water heights in world space, lowest first.
var levels: Array[float] = [0.0, 1.0]
var bottom := 0.0
var size := Vector2(4, 4)
var speed := 1.6
var level := 0

var pool: WaterPool
var _height := 0.0


func _ready() -> void:
	_height = levels[level]
	pool = WaterPool.new()
	pool.half_size = size * 0.5
	pool.depth = _height - bottom
	add_child(pool)
	pool.global_position = Vector3(global_position.x, bottom, global_position.z)


func surface_height() -> float:
	return _height


func is_moving() -> bool:
	return _height != levels[level]


func set_level(next: int, at_once := false) -> void:
	level = clampi(next, 0, levels.size() - 1)
	if at_once:
		_height = levels[level]
		pool.depth = _height - bottom
	elif is_moving():
		Sfx.play(&"splash", global_position, 2.0, 0.6)


func _physics_process(delta: float) -> void:
	if not is_moving():
		return
	_height = move_toward(_height, levels[level], speed * delta)
	pool.depth = _height - bottom
	if not is_moving():
		settled.emit()
