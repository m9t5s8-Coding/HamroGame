class_name PlayerModel
extends Node3D
## Placeholder body made of simple shapes and posed in code.
## It only reads the player's state, so a rigged model can replace it later.

const SKIN := Color("f0c39a")
const HAIR := Color("33405e")
const COAT := Color("e2683c")
const CLOTH := Color("f3ead6")
const TROUSERS := Color("3c4a6b")
const BRONZE := Color("d79a4e")

var player: Player

var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _cloak: Node3D
var _ward: MeshInstance3D
var _stride := 0.0
var _flash := 0.0
var _bell: MeshInstance3D
var _cloth: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_hips = _pivot(self, Vector3(0, 0.72, 0))
	_torso = _pivot(_hips, Vector3.ZERO)
	Toon.part(_torso, Toon.cone(0.25, 0.17, 0.52), COAT, Vector3(0, 0.27, 0))
	Toon.part(_torso, Toon.cone(0.33, 0.22, 0.2), COAT, Vector3(0, 0.0, 0))
	Toon.part(_torso, Toon.cone(0.23, 0.25, 0.07), CLOTH, Vector3(0, 0.12, 0))
	Toon.part(_torso, Toon.cone(0.24, 0.13, 0.16), CLOTH, Vector3(0, 0.54, 0))
	Toon.part(_torso, Toon.cone(0.08, 0.04, 0.13), BRONZE, Vector3(0.25, 0.02, -0.12))

	_head = _pivot(_torso, Vector3(0, 0.66, 0))
	Toon.part(_head, Toon.sphere(0.23), SKIN, Vector3(0, 0.17, 0))
	Toon.part(_head, Toon.sphere(0.255), HAIR, Vector3(0, 0.23, 0.05))
	for side: float in [-1.0, 1.0]:
		Toon.part(_head, Toon.sphere(0.045), Color("20263a"), Vector3(0.085 * side, 0.15, -0.205), Vector3.ZERO, Vector3(0.8, 1.3, 0.5))
		Toon.part(_head, Toon.cone(0.08, 0.0, 0.26), HAIR, Vector3(0.17 * side, 0.2, -0.1), Vector3(160, 0, 14 * side))
	for spike: Array in [[Vector3(0, 0.3, -0.18), Vector3(118, 0, 0)], [Vector3(0.1, 0.28, -0.17), Vector3(125, -30, 0)],
			[Vector3(-0.1, 0.47, 0.06), Vector3(30, 0, 25)], [Vector3(0.08, 0.48, 0.1), Vector3(45, 0, -20)],
			[Vector3(0, 0.32, 0.3), Vector3(100, 0, 0)]]:
		Toon.part(_head, Toon.cone(0.1, 0.0, 0.26), HAIR, spike[0], spike[1])

	_cloak = _pivot(_torso, Vector3(0, 0.5, 0.15))
	_cloth = Toon.part(_cloak, Toon.cone(0.3, 0.13, 0.66), CLOTH, Vector3(0, -0.32, 0.03), Vector3.ZERO, Vector3(1, 1, 0.28))

	_arm_l = _limb(_torso, Vector3(-0.25, 0.45, 0), 0.065, 0.5, COAT, SKIN)
	_arm_r = _limb(_torso, Vector3(0.25, 0.45, 0), 0.065, 0.5, COAT, SKIN)
	_leg_l = _limb(_hips, Vector3(-0.11, 0.0, 0), 0.085, 0.68, TROUSERS, CLOTH)
	_leg_r = _limb(_hips, Vector3(0.11, 0.0, 0), 0.085, 0.68, TROUSERS, CLOTH)

	# The instrument: a short staff ending in a bell.
	var staff := _pivot(_arm_r, Vector3(0, -0.5, 0))
	Toon.part(staff, Toon.cone(0.022, 0.022, 1.0), Color("7a5238"), Vector3(0, 0, -0.3), Vector3(90, 0, 0))
	_bell = Toon.part(staff, Toon.cone(0.13, 0.05, 0.2), BRONZE, Vector3(0, 0, -0.86), Vector3(90, 0, 0))


	# Warp Ward: a woven half-shell shown while guarding.
	_ward = MeshInstance3D.new()
	var shell := SphereMesh.new()
	shell.radius = 0.95
	shell.height = 1.9
	_ward.mesh = shell
	var weave := ShaderMaterial.new()
	weave.shader = preload("res://shaders/ward.gdshader")
	_ward.material_override = weave
	_ward.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ward.position = Vector3(0, 0.95, 0)
	_ward.visible = false
	add_child(_ward)
	GameState.changed.connect(_dress)
	_dress()


## The bell and cloak take the colours of what is worn.
func _dress() -> void:
	_bell.material_override = Toon.material(ItemDatabase.get_item(GameState.weapon).tint, 0.0, 0.25)
	_cloth.material_override = Toon.material(ItemDatabase.get_item(GameState.cloak).tint, 0.0, 0.25)


func _step_sound() -> void:
	var arena := player.get_parent() as Arena
	if arena == null or not player.is_on_floor() or player.is_walking:
		return
	var at := player.global_position
	var sound: StringName = &"step_water" if WaterPool.at(at) else arena.surface_at(at)
	Sfx.play(sound, at, -15.0 if player.is_sprinting else -19.0)


func flash() -> void:
	_flash = 1.0


func _process(delta: float) -> void:
	if player == null:
		return
	rotation.y = lerp_angle(rotation.y, player.facing, 1.0 - exp(-22.0 * delta))
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 7.0, 0.0)
		Toon.set_flash(self, _flash)

	_ward.visible = player.state == Player.State.GUARD
	if _ward.visible:
		var fresh := clampf(1.0 - player.state_time / player.tuning.parry_window, 0.0, 1.0)
		_ward.set_instance_shader_parameter("fresh", fresh)

	var flat := Vector2(player.velocity.x, player.velocity.z).length()
	var pace := clampf(flat / 6.0, 0.0, 1.4)
	var foot := floori(_stride / PI)
	_stride += delta * (5.0 + flat * 1.35) * float(pace > 0.05)
	if floori(_stride / PI) != foot and player.state == Player.State.MOVE:
		_step_sound()
	var swing := sin(_stride) * 0.85 * pace

	# Pose targets, in radians. Each state overrides the neutral pose.
	var hip_height := 0.72 + absf(cos(_stride)) * 0.05 * pace + sin(Time.get_ticks_msec() * 0.003) * 0.008
	var lean := Vector3(-0.16 * pace, 0, 0)
	var legs := Vector2(swing, -swing)
	var arm_l := Vector3(-swing * 0.8, 0, -0.14)
	var arm_r := Vector3(swing * 0.5 + 0.25, 0, 0.14)
	var cloak := 0.12 + 0.55 * pace
	var speed := 16.0

	match player.state:
		Player.State.MOVE when not player.is_on_floor():
			legs = Vector2(0.7, -0.35) if player.velocity.y > 0.0 else Vector2(0.35, -0.15)
			arm_l = Vector3(0.3, 0, -1.1)
			arm_r = Vector3(0.3, 0, 1.1)
			cloak = 0.3 if player.velocity.y > 0.0 else 1.5
		Player.State.CLIMB:
			var rise := clampf(player.state_time / Player.CLIMB_TIME, 0.0, 1.0)
			arm_l = Vector3(lerpf(2.9, 0.4, rise), 0, 0.1)
			arm_r = Vector3(lerpf(2.9, 0.4, rise), 0, -0.1)
			legs = Vector2(1.2 * rise, -0.2)
			lean = Vector3(-0.25, 0, 0)
			speed = 30.0
		Player.State.DASH:
			lean = Vector3(-0.75, 0, 0)
			legs = Vector2(0.9, -1.0)
			arm_l = Vector3(-1.1, 0, -0.3)
			arm_r = Vector3(-1.1, 0, 0.3)
			hip_height = 0.58
			cloak = 1.4
			speed = 40.0
		Player.State.ATTACK:
			var attack := player.current_attack()
			var wind := clampf(player.state_time / attack.startup, 0.0, 1.0)
			var cut := clampf((player.state_time - attack.startup) / attack.active, 0.0, 1.0)
			var from := deg_to_rad(attack.swing_from)
			var to := deg_to_rad(attack.swing_to)
			var angle := lerpf(from * wind, to, cut)
			lean = Vector3(-0.2, angle * 0.4, 0)
			arm_r = Vector3(1.45, angle * 0.6, 0.0)
			arm_l = Vector3(-0.5, 0, -0.7)
			legs = Vector2(0.55, -0.55)
			hip_height = 0.64
			speed = 45.0
		Player.State.GUARD:
			arm_l = Vector3(1.5, 0.6, 0.35)
			arm_r = Vector3(1.6, -0.7, -0.35)
			lean = Vector3(-0.12, 0, 0)
			legs = Vector2(0.3 + swing * 0.5, -0.3 - swing * 0.5)
			hip_height = 0.64
			speed = 40.0
		Player.State.DRINK:
			arm_l = Vector3(2.3, 0, 0.45)
			lean = Vector3(0.18, 0, 0)
			legs = Vector2(0.1, -0.1)
		Player.State.SKILL:
			var raised := player.state_time < player.active_skill.startup
			arm_l = Vector3(2.7, 0, -0.3) if raised else Vector3(0.9, 0, -0.2)
			arm_r = Vector3(2.7, 0, 0.3) if raised else Vector3(0.9, 0, 0.2)
			lean = Vector3(0.15, 0, 0) if raised else Vector3(-0.35, 0, 0)
			legs = Vector2(0.3, -0.3)
			speed = 28.0
		Player.State.HURT:
			lean = Vector3(0.45, 0.2, 0)
			arm_l = Vector3(0.6, 0, -0.9)
			arm_r = Vector3(0.6, 0, 0.9)
			speed = 40.0
		Player.State.DEAD:
			hip_height = 0.22
			lean = Vector3(-1.35, 0, 0)
			legs = Vector2(-1.35, -1.3)
			cloak = 0.0
			speed = 6.0

	var blend := 1.0 - exp(-speed * delta)
	_hips.position.y = lerpf(_hips.position.y, hip_height, blend)
	_torso.rotation = _torso.rotation.lerp(lean, blend)
	_head.rotation.x = lerpf(_head.rotation.x, -lean.x * 0.7, blend)
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, legs.x, blend)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, legs.y, blend)
	_arm_l.rotation = _arm_l.rotation.lerp(arm_l, blend)
	_arm_r.rotation = _arm_r.rotation.lerp(arm_r, blend)
	_cloak.rotation.x = lerpf(_cloak.rotation.x, -cloak, 1.0 - exp(-9.0 * delta))


func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


func _limb(parent: Node3D, at: Vector3, radius: float, length: float, colour: Color, end_colour: Color) -> Node3D:
	var joint := _pivot(parent, at)
	Toon.part(joint, Toon.capsule(radius, length), colour, Vector3(0, -length * 0.45, 0))
	Toon.part(joint, Toon.sphere(radius * 1.25), end_colour, Vector3(0, -length * 0.95, -radius * 0.3))
	return joint
