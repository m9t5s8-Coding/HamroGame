class_name Reedback
extends Enemy
## A wary marsh bird that keeps its distance and fires volleys of reed darts.
## Parry a dart to send it back, or stand in a Gale field.

enum State { WATCH, KEEP, AIM, VOLLEY, FLUTTER, FLINCH, OPEN, DEAD }

const PLUMAGE := Color("d9cda5")

@export var walk_speed := 3.6
@export var near_range := 4.5
@export var ideal_range := 9.0
@export var dart_speed := 14.0
@export var dart_multiplier := 0.7
@export var darts := 3
@export var aim_time := 0.75
@export var rest_time := 2.0

var state := State.WATCH
var state_time := 0.0

var _rest := 1.0
var _flutter_wait := 0.0
var _fired := 0
var _aim_direction := Vector3.FORWARD
var _side := 1.0
var _line: MeshInstance3D
var _neck: Node3D
var _legs: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _stride := 0.0


func _ready() -> void:
	super()
	bar_height = 2.2
	friction = 30.0
	_side = 1.0 if randf() < 0.5 else -1.0
	_build_model()


func _think(delta: float) -> void:
	state_time += delta
	_rest = maxf(_rest - delta, 0.0)
	_flutter_wait = maxf(_flutter_wait - delta, 0.0)
	var offset := _to_target()
	var distance := offset.length()

	match state:
		State.WATCH:
			if _sees_target() and distance < data.notice_range + 4.0:
				_set_state(State.KEEP)
		State.KEEP:
			if not _sees_target():
				_set_state(State.WATCH)
				return
			_turn(offset, 7.0, delta)
			if distance < near_range and _flutter_wait <= 0.0:
				_flutter(-offset.normalized())
				return
			var walk := offset.normalized().rotated(Vector3.UP, _side * 1.4)
			if distance > ideal_range + 1.5:
				walk = offset.normalized()
			elif distance < ideal_range - 2.5:
				walk = -offset.normalized().rotated(Vector3.UP, _side * 0.6)
			walk *= walk_speed * _speed_scale()
			velocity.x = walk.x
			velocity.z = walk.z
			if is_on_wall():
				_side = -_side
			if _rest <= 0.0 and distance < data.notice_range + 2.0 and _has_clear_shot() and AttackTurns.request(self, true):
				Sfx.play(&"tell", global_position, 0.0, 1.3)
				_set_state(State.AIM)
		State.AIM:
			# Tracks at first, then commits, so a sidestep at the end works.
			if state_time < aim_time - 0.22:
				_aim_direction = (_target.global_position - global_position).normalized()
				_face(_aim_direction)
			_show_line(state_time / aim_time)
			if state_time >= aim_time:
				_fired = 0
				_set_state(State.VOLLEY)
		State.VOLLEY:
			if state_time >= _fired * 0.16:
				var spread := (_fired - (darts - 1) * 0.5) * 0.09
				_fire(_aim_direction.rotated(Vector3.UP, spread))
				_fired += 1
			if _fired >= darts:
				_rest = rest_time
				_set_state(State.KEEP)
		State.FLUTTER:
			if is_on_floor() and state_time > 0.15:
				_set_state(State.KEEP)
		State.FLINCH:
			if state_time > 0.4:
				_set_state(State.KEEP)


func _has_clear_shot() -> bool:
	var from := global_position + Vector3.UP * 1.2
	var ray := PhysicsRayQueryParameters3D.create(from, _target.hurtbox.global_position, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _fire(direction: Vector3) -> void:
	var from := global_position + Vector3.UP * 1.0 + direction * 0.7
	Projectile.fire(get_parent(), from, direction * dart_speed, _make_hit(dart_multiplier))
	Sfx.play(&"swing", from, -2.0, 1.7)


func _flutter(away: Vector3) -> void:
	velocity = away.rotated(Vector3.UP, _side * 0.5) * 7.0 + Vector3.UP * 6.5
	_flutter_wait = 3.5
	Sfx.play(&"wind", global_position, -6.0, 1.5)
	_set_state(State.FLUTTER)


func _set_state(next: State) -> void:
	if state == State.AIM:
		_line.visible = false
	if next not in [State.AIM, State.VOLLEY]:
		AttackTurns.release(self)
	state = next
	state_time = 0.0


func _has_friction() -> bool:
	return state != State.FLUTTER


func _react(hit: HitInfo) -> void:
	velocity.x = hit.knockback.x
	velocity.z = hit.knockback.z
	if state != State.OPEN:
		_set_state(State.FLINCH)


func _interrupt() -> void:
	_flutter_wait = 1.5
	_set_state(State.FLINCH)


func _on_opened() -> void:
	Sfx.play(&"bell", global_position)
	GameFeel.hit_stop(0.14)
	EventBus.enemy_opened.emit(self)
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_set_state(State.KEEP)


func _fall() -> void:
	super()
	_set_state(State.DEAD)


func _show_line(progress: float) -> void:
	_line.visible = true
	_line.global_position = WaterPool.surface(global_position) + Vector3.UP * 0.06 + _aim_direction * 7.0
	_line.global_rotation = Vector3(0, atan2(-_aim_direction.x, -_aim_direction.z), 0)
	_line.scale = Vector3(lerpf(2.2, 0.5, clampf(progress, 0.0, 1.0)), 1, 1)


func _build_model() -> void:
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.12 * side, 0.85, 0.05)
		model.add_child(hip)
		Toon.part(hip, Toon.capsule(0.03, 0.85), Color("c97b3c"), Vector3(0, -0.42, 0))
		Toon.part(hip, Toon.cone(0.11, 0.02, 0.05), Color("c97b3c"), Vector3(0, -0.83, -0.05))
		_legs.append(hip)
	Toon.part(model, Toon.sphere(0.36), PLUMAGE, Vector3(0, 1.0, 0.05), Vector3(-12, 0, 0), Vector3(0.85, 0.8, 1.25))
	for i in 6:
		Toon.part(model, Toon.cone(0.035, 0.0, 0.8), Color("7f9a4a"), Vector3(0.09 * (i - 2.5), 1.35, 0.3), Vector3(28 + 5 * (i % 3), 0, -(i - 2.5) * 9))
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(0.28 * side, 1.08, 0.0)
		model.add_child(wing)
		Toon.part(wing, Toon.sphere(0.27), Color("a9a06f"), Vector3(0.03 * side, -0.05, 0.12), Vector3(-15, 0, 0), Vector3(0.25, 0.75, 1.4))
		_wings.append(wing)
	_neck = Node3D.new()
	_neck.position = Vector3(0, 1.15, -0.3)
	model.add_child(_neck)
	Toon.part(_neck, Toon.capsule(0.075, 0.6), PLUMAGE, Vector3(0, 0.22, -0.05), Vector3(-10, 0, 0))
	Toon.part(_neck, Toon.sphere(0.15), PLUMAGE, Vector3(0, 0.52, -0.1), Vector3.ZERO, Vector3(0.9, 0.9, 1.15))
	Toon.part(_neck, Toon.cone(0.05, 0.0, 0.42), Color("e08a3e"), Vector3(0, 0.49, -0.42), Vector3(-90, 0, 0))
	for side: float in [-1.0, 1.0]:
		Toon.part(_neck, Toon.sphere(0.032), Color("16233f"), Vector3(0.115 * side, 0.56, -0.17))
	_line = MeshInstance3D.new()
	var strip := PlaneMesh.new()
	strip.size = Vector2(0.35, 14.0)
	_line.mesh = strip
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(Settings.warning_colour(), 0.45)
	_line.material_override = glow
	_line.top_level = true
	_line.visible = false
	add_child(_line)


func _animate(delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-14.0 * delta))
	var pace := clampf(Vector2(velocity.x, velocity.z).length() / walk_speed, 0.0, 1.2)
	_stride += delta * 11.0 * pace
	_legs[0].rotation.x = sin(_stride) * 0.6 * pace
	_legs[1].rotation.x = -sin(_stride) * 0.6 * pace
	var neck := 0.12 * sin(_stride) * pace
	var wing := 0.0
	match state:
		State.AIM: neck = 0.55
		State.VOLLEY: neck = -0.35
		State.FLUTTER: wing = 1.1 + 0.6 * sin(Time.get_ticks_msec() * 0.04)
		State.OPEN: neck = -1.3
	_neck.rotation.x = lerpf(_neck.rotation.x, neck, 1.0 - exp(-18.0 * delta))
	_wings[0].rotation.z = lerpf(_wings[0].rotation.z, -wing, 1.0 - exp(-20.0 * delta))
	_wings[1].rotation.z = lerpf(_wings[1].rotation.z, wing, 1.0 - exp(-20.0 * delta))
	if state == State.DEAD:
		model.scale = model.scale.lerp(Vector3.ONE * 0.02, 1.0 - exp(-10.0 * delta))
