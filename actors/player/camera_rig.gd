class_name CameraRig
extends Node3D
## Third-person camera: orbit, wall collision, lock-on and shake.
## Player input always wins; automatic framing waits after manual movement.

const PITCH_MIN := -1.2
const PITCH_MAX := 0.6
const LOCK_RANGE := 18.0
const LOCK_BREAK_RANGE := 24.0
const MANUAL_PAUSE := 1.5
const FLICK_PIXELS := 160.0

@export var player: Player
@export var mouse_sensitivity := 0.0025
@export var stick_speed := 2.8
@export_range(0.0, 1.0) var shake_scale := 1.0

@export_group("Framing")
@export var explore_distance := 5.0
@export var sprint_distance := 5.6
@export var combat_distance := 6.0
@export var explore_fov := 65.0
@export var sprint_fov := 70.0
@export var combat_fov := 68.0
@export var pivot_height := 1.45
## Sideways and downward shift while locked on, so the player never hides the target.
@export var lock_shoulder := 1.15
@export var lock_pitch := -0.4

var yaw := 0.0
var pitch := -0.28
var lock_target: Enemy

var _distance := 5.0
var _wanted_distance := 5.0
var _manual_wait := 0.0
var _shoulder := 0.0
var _shake := 0.0
var _flick := 0.0

@onready var arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arm.add_excluded_object(player.get_rid())
	GameFeel.shake_requested.connect(func(amount: float) -> void: _shake = maxf(_shake, amount))
	global_position = _pivot()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: Vector2 = event.screen_relative
		if lock_target:
			_flick += motion.x
			if absf(_flick) > FLICK_PIXELS:
				_switch_target(signf(_flick))
				_flick = 0.0
		else:
			_orbit(-motion * mouse_sensitivity * _look_scale())
	elif event.is_action_pressed(&"lock_on"):
		lock_target = null if lock_target else _find_target()


func _process(delta: float) -> void:
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if stick != Vector2.ZERO and lock_target == null:
		_orbit(-stick * stick_speed * delta * _look_scale())
	_manual_wait = maxf(_manual_wait - delta, 0.0)
	_flick = move_toward(_flick, 0.0, 400.0 * delta)
	_update_lock(delta)

	global_position = global_position.lerp(_pivot(), 1.0 - exp(-18.0 * delta))
	rotation = Vector3(pitch, yaw, 0.0)

	_shoulder = lerpf(_shoulder, _shoulder_room(lock_shoulder) if lock_target else 0.0, 1.0 - exp(-8.0 * delta))
	arm.position.x = _shoulder

	var fighting := lock_target != null or _enemy_near()
	_wanted_distance = combat_distance if fighting else (sprint_distance if player.is_sprinting else explore_distance)
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy.is_boss and enemy.global_position.distance_to(player.global_position) < 16.0:
			_wanted_distance = enemy.camera_distance
	arm.spring_length = lerpf(arm.spring_length, _wanted_distance, 1.0 - exp(-4.0 * delta))
	# Come in quickly when something blocks the view, ease back out slowly.
	var clear := arm.get_hit_length()
	_distance = lerpf(_distance, clear, 1.0 - exp(-(30.0 if clear < _distance else 6.0) * delta))
	var fov := combat_fov if fighting else (sprint_fov if player.is_sprinting else explore_fov)
	camera.fov = lerpf(camera.fov, fov, 1.0 - exp(-5.0 * delta))

	_shake = maxf(_shake - delta * 2.2, 0.0)
	var jolt := minf(_shake, 1.0) ** 2 * 0.35 * shake_scale * Settings.num("shake")
	camera.position = Vector3(_shoulder + randf_range(-jolt, jolt), randf_range(-jolt, jolt), _distance)
	player.model.visible = _distance > 0.9


## Point on the ground the camera is looking at, capped at max_range from the player.
func aim_point(max_range: float) -> Vector3:
	var direction := -global_basis.z
	var flat := Vector3(direction.x, 0.0, direction.z).normalized()
	var distance := max_range
	if direction.y < -0.05:
		distance = (camera.global_position.y - player.global_position.y) / -direction.y
		distance = distance * Vector2(direction.x, direction.z).length() - _distance * cos(pitch)
	return player.global_position + flat * clampf(distance, 2.0, max_range)


func _look_scale() -> Vector2:
	var speed := Settings.num("look_speed")
	return Vector2(speed, -speed if Settings.on("invert_y") else speed)


func _orbit(amount: Vector2) -> void:
	yaw = wrapf(yaw + amount.x, -PI, PI)
	pitch = clampf(pitch + amount.y, PITCH_MIN, PITCH_MAX)
	_manual_wait = MANUAL_PAUSE


func _pivot() -> Vector3:
	return player.get_global_transform_interpolated().origin + Vector3.UP * pivot_height


func _update_lock(delta: float) -> void:
	if not is_instance_valid(lock_target):
		lock_target = null
		return
	if not lock_target.is_in_group(&"enemies"):
		lock_target = _find_target()
		return
	var offset := lock_target.get_global_transform_interpolated().origin - player.get_global_transform_interpolated().origin
	if offset.length() > LOCK_BREAK_RANGE:
		lock_target = null
		return
	var flat := Vector2(offset.x, offset.z).length()
	# Hold the angle when almost on top of the target, so the view never spins.
	if flat < 0.8:
		return
	var blend := 1.0 - exp(-7.0 * delta)
	# Up close, sliding sideways is not enough to uncover the target, so also turn a little.
	var side_turn := clampf(0.7 / flat, 0.0, 0.3)
	yaw = lerp_angle(yaw, atan2(-offset.x, -offset.z) + side_turn, blend)
	var wanted_pitch := clampf(atan2(offset.y, flat) * 0.5 + lock_pitch, -0.9, 0.35)
	pitch = lerpf(pitch, wanted_pitch, blend)


## How far the camera can shift sideways before touching a wall.
func _shoulder_room(wanted: float) -> float:
	var from := _pivot()
	var side := global_basis.x
	var ray := PhysicsRayQueryParameters3D.create(from, from + side * (wanted + 0.35), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return maxf(from.distance_to(hit.position) - 0.35, 0.0) if hit else wanted


func _find_target() -> Enemy:
	var best: Enemy = null
	var best_score := INF
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		var offset := enemy.global_position - player.global_position
		if offset.length() > LOCK_RANGE:
			continue
		var score := offset.length() + forward.angle_to(Vector3(offset.x, 0.0, offset.z)) * 6.0
		if score < best_score:
			best_score = score
			best = enemy
	return best


func _switch_target(side: float) -> void:
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var here := right.dot(lock_target.global_position)
	var closest := INF
	var next: Enemy = null
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy == lock_target or enemy.global_position.distance_to(player.global_position) > LOCK_RANGE:
			continue
		var along := (right.dot(enemy.global_position) - here) * side
		if along > 0.0 and along < closest:
			closest = along
			next = enemy
	if next:
		lock_target = next


func _enemy_near() -> bool:
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy.global_position.distance_to(player.global_position) < 9.0:
			return true
	return false
