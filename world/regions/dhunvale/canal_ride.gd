class_name CanalRide
extends Node3D
## After Ondru lets go, the water carries the player home on an old sluice door.

signal finished

const SPEED := 7.5
const LAST_Z := -9.0

var arena: Arena

var _body: Node3D
var _points: Array[Vector3] = []
var _along := 0.0
var _done := false


func _ready() -> void:
	for point in ValleyShape.CANAL:
		if point.y < LAST_Z:
			_points.append(Vector3(point.x, point.z + ValleyShape.CANAL_WATER, point.y))
	var from := _points.back() as Vector3
	var next := ValleyShape.CANAL[_points.size()]
	_points.append(from.lerp(Vector3(next.x, next.z + ValleyShape.CANAL_WATER, next.y), inverse_lerp(from.z, next.y, LAST_Z)))
	_body = Node3D.new()
	add_child(_body)
	for i in 5:
		Toon.part(_body, Props.box_mesh(Vector3(2.3, 0.22, 0.62)), Color("9a6c42") if i % 2 else Color("a97a4c"), Vector3(0, -0.05, (i - 2) * 0.68))
	for side: float in [-0.85, 0.85]:
		Toon.part(_body, Props.box_mesh(Vector3(0.18, 0.1, 3.4)), Props.BRONZE, Vector3(side, 0.09, 0))
	_body.position = _points[0]
	arena.player.set_talking(true)
	arena.camera_rig.yaw = PI
	arena.player.facing = PI


func _physics_process(delta: float) -> void:
	if _done:
		return
	_along += SPEED * delta
	var left := _along
	for i in _points.size() - 1:
		var length := _points[i].distance_to(_points[i + 1])
		if left > length:
			left -= length
			continue
		var slope := (_points[i + 1] - _points[i]).normalized()
		_body.position = _points[i].lerp(_points[i + 1], left / length) + Vector3.UP * 0.07 * sin(_along * 0.9)
		_body.basis = _body.basis.slerp(Basis.looking_at(slope), 1.0 - exp(-4.0 * delta)).orthonormalized()
		arena.player.global_position = _body.position + Vector3.UP * 0.12
		arena.player.velocity = Vector3.ZERO
		arena.player.facing = lerp_angle(arena.player.facing, atan2(-slope.x, -slope.z), 1.0 - exp(-3.0 * delta))
		if fmod(_along, 2.6) < SPEED * delta:
			Burst.spawn(arena, _body.position + slope * 1.6, Color("d8f4f5"), 8, 3.0, 0.1)
			Sfx.play(&"splash", _body.position, -12.0, 1.2)
		return
	finish()


func finish() -> void:
	if _done:
		return
	_done = true
	arena.player.place_at(ValleyShape.ground(-10.2, -3.0) + Vector3.UP * 0.1, -PI * 0.5)
	arena.camera_rig.yaw = -PI * 0.5
	arena.player.set_talking(false)
	finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"jump"):
		finish()
