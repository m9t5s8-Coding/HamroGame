class_name Lurevine
extends Enemy
## Pretends to be a treasure chest. Real chests cast a shadow; this one does not.

enum State { LURE, SPRING, READY, LASH, BITE, RECOVER, OPEN, DEAD }

@export var lash_range := 10.0
@export var lash_warning := 0.8
@export var bite_warning := 0.7
@export var bite_radius := 2.6
@export var bite_multiplier := 2.0

var state := State.LURE
var state_time := 0.0

var _aim := Vector3.FORWARD
var _wait := 1.0
var _lid: Node3D
var _vines: Array[Node3D] = []
var _use: Interactable
var _line: MeshInstance3D


func _ready() -> void:
	super()
	is_heavy = true
	burn_scale = 1.6
	bar_height = 2.0
	_build_model()
	remove_from_group(&"enemies")
	hurtbox.invulnerable = false
	_use = Interactable.new()
	_use.prompt = "Open the chest"
	_use.interacted.connect(func(_who: Player) -> void: _spring())
	add_child(_use)


func _spring() -> void:
	if state != State.LURE:
		return
	add_to_group(&"enemies")
	_use.enabled = false
	Sfx.play(&"crack", global_position, 4.0)
	EventBus.notice.emit("It has no shadow!")
	_set_state(State.SPRING)


func _think(delta: float) -> void:
	state_time += delta
	_wait = maxf(_wait - delta, 0.0)
	var offset := _to_target()
	var distance := offset.length()
	match state:
		State.LURE:
			if _target_alive() and distance < 1.7:
				_spring()
		State.SPRING:
			if state_time > 0.5:
				_set_state(State.READY)
		State.READY:
			if not _target_alive() or _wait > 0.0:
				return
			_turn(offset, 5.0, delta)
			if distance < bite_radius and AttackTurns.request(self):
				_set_state(State.BITE)
				_warn(global_position, bite_radius)
				Sfx.play(&"tell_heavy", global_position)
			elif distance < lash_range and AttackTurns.request(self):
				_aim = offset.normalized()
				Sfx.play(&"tell", global_position)
				_set_state(State.LASH)
		State.LASH:
			if state_time < lash_warning - 0.25:
				_aim = offset.normalized()
				_face(_aim)
			_line.visible = true
			_line.global_position = global_position + Vector3.UP * 0.07 + _aim * lash_range * 0.5
			_line.global_rotation = Vector3(0, atan2(-_aim.x, -_aim.z), 0)
			if state_time >= lash_warning:
				_line.visible = false
				Sfx.play(&"swing", global_position, 3.0, 0.6)
				Bolt.spawn(get_parent(), global_position + Vector3.UP * 0.7, global_position + _aim * lash_range + Vector3.UP * 0.7, Color("6fa04e"), 0.2)
				var aside := offset - _aim * offset.dot(_aim)
				if offset.dot(_aim) > 0.0 and distance < lash_range and aside.length() < 0.8 and _target.hurtbox.receive(_make_hit(0.6)):
					_target.yank(-offset.normalized(), maxf(distance - 1.8, 0.0))
					_wait = 0.0
				else:
					_wait = 1.2
				_set_state(State.READY)
		State.BITE:
			_disc.set_progress(state_time / bite_warning)
			if state_time >= bite_warning:
				Sfx.play(&"hit_big", global_position, 0.0, 1.3)
				HitQuery.strike(self, global_position + Vector3.UP * 0.6, bite_radius, Hurtbox.Team.PLAYER, _make_hit(bite_multiplier, offset.normalized() * 8.0, true), {})
				_set_state(State.RECOVER)
		State.RECOVER:
			if state_time > 1.3:
				_wait = 0.6
				_set_state(State.READY)


func _set_state(next: State) -> void:
	if state == State.BITE:
		_clear_warning()
	if state == State.LASH:
		_line.visible = false
	if next not in [State.BITE, State.LASH]:
		AttackTurns.release(self)
	state = next
	state_time = 0.0


func _react(_hit: HitInfo) -> void:
	_spring()


func _interrupt() -> void:
	_spring()


func _on_opened() -> void:
	Sfx.play(&"bell", global_position)
	GameFeel.hit_stop(0.14)
	EventBus.enemy_opened.emit(self)
	_set_state(State.OPEN)


func _on_closed() -> void:
	if state == State.OPEN:
		_set_state(State.READY)


func _fall() -> void:
	super()
	_set_state(State.DEAD)


func _build_model() -> void:
	Toon.part(model, Props.box_mesh(Vector3(1.2, 0.6, 0.8)), Color("8a5a36"), Vector3(0, 0.3, 0))
	for side: float in [-0.42, 0.42]:
		Toon.part(model, Props.box_mesh(Vector3(0.1, 0.64, 0.86)), Props.BRONZE, Vector3(side, 0.32, 0))
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.62, 0.4)
	model.add_child(_lid)
	Toon.part(_lid, Props.box_mesh(Vector3(1.26, 0.22, 0.86)), Color("a56b45"), Vector3(0, 0.1, -0.4))
	for i in 6:
		Toon.part(_lid, Toon.cone(0.06, 0.0, 0.22), Color("f3ead6"), Vector3(-0.5 + i * 0.2, -0.05, -0.8), Vector3(180, 0, 0))
	for i in 5:
		var vine := Node3D.new()
		vine.rotation.y = TAU * i / 5.0
		model.add_child(vine)
		Toon.part(vine, Toon.cone(0.13, 0.03, 1.9), Color("4f8a4e"), Vector3(0, 0.5, -0.75), Vector3(-38, 0, 0))
		vine.scale = Vector3.ONE * 0.01
		_vines.append(vine)
	for part: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line = MeshInstance3D.new()
	var strip := PlaneMesh.new()
	strip.size = Vector2(1.4, lash_range)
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
	model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-10.0 * delta))
	var lid := 0.0
	match state:
		State.LURE: lid = 0.0
		State.BITE: lid = 1.6
		State.RECOVER: lid = 0.1
		State.OPEN: lid = 2.2
		_: lid = 0.7 + 0.25 * sin(Time.get_ticks_msec() * 0.01)
	_lid.rotation.x = lerpf(_lid.rotation.x, lid, 1.0 - exp(-16.0 * delta))
	for i in _vines.size():
		_vines[i].scale = _vines[i].scale.lerp(Vector3.ONE * (0.01 if state == State.LURE else 1.0), 1.0 - exp(-9.0 * delta))
		_vines[i].rotation.x = 0.2 * sin(Time.get_ticks_msec() * 0.004 + i)
	if state == State.DEAD:
		model.scale = model.scale.lerp(Vector3.ONE * 0.02, 1.0 - exp(-10.0 * delta))
