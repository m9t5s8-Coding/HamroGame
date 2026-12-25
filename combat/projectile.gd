class_name Projectile
extends Node3D
## A flying dart. Can be parried back at whoever fired it, and Gale fields stop it.

const RADIUS := 0.28

var velocity := Vector3.ZERO
var team := Hurtbox.Team.PLAYER
var hit: HitInfo

var _life := 3.0
## Moths burn; darts do not.
var _is_moth := false
var _reflected_now := false
var _hits := {}


static func fire(parent: Node, from: Vector3, speed: Vector3, info: HitInfo) -> Projectile:
	var dart := Projectile.new()
	dart.velocity = speed
	dart.hit = info
	info.projectile = dart
	parent.add_child(dart)
	dart.global_position = from
	dart.look_at(from + speed)
	dart.reset_physics_interpolation()
	return dart


func _ready() -> void:
	add_to_group(&"projectiles")
	Toon.part(self, Toon.cone(0.0, 0.07, 0.7), Color("e8dcae"), Vector3.ZERO, Vector3(90, 0, 0))
	var tip := Toon.part(self, Toon.sphere(0.13), Color("ff2e7e"), Vector3(0, 0, -0.35))
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ff2e7e")
	tip.material_override = glow


func dress_as_moth() -> void:
	_is_moth = true
	_life = 4.0
	for side: float in [-1.0, 1.0]:
		Toon.part(self, Toon.sphere(0.32), Color("e9dcf6"), Vector3(0.3 * side, 0.05, 0.05), Vector3(0, 20 * side, 22 * side), Vector3(1, 0.12, 0.75))


func reflect(by: Player) -> void:
	team = Hurtbox.Team.ENEMY
	var shooter := hit.source
	var back := -velocity.normalized()
	if is_instance_valid(shooter) and shooter is Enemy:
		back = ((shooter as Enemy).hurtbox.global_position - global_position).normalized()
	velocity = back * velocity.length() * 1.6
	hit = by.make_hit(1.6, 24.0)
	hit.heavy = true
	hit.projectile = self
	_hits.clear()
	_life = 3.0
	_reflected_now = true
	look_at(global_position + velocity)


func _physics_process(raw_delta: float) -> void:
	var tempo := GameFeel.enemy_tempo if team == Hurtbox.Team.PLAYER else 1.0
	var delta := raw_delta * tempo
	_life -= delta
	var from := global_position
	var to := from + velocity * delta
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
	if _life <= 0.0 or not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		_end()
		return
	if team == Hurtbox.Team.PLAYER and ToneField.find_at(from, Tone.Type.GALE):
		Sfx.play(&"wind", from, -8.0, 1.6)
		_end()
		return
	if _is_moth and team == Hurtbox.Team.PLAYER and ToneField.find_at(from, Tone.Type.EMBER):
		Sfx.play(&"fire", from, -10.0, 1.6)
		_end()
		return
	global_position = to
	hit.knockback = Vector3(velocity.x, 0.0, velocity.z).normalized() * 4.0
	_reflected_now = false
	var struck := HitQuery.strike(self, to, RADIUS, team, hit, _hits, false)
	if not struck.is_empty() and not _reflected_now:
		_end()


func _end() -> void:
	Burst.spawn(get_parent(), global_position, Color("e8dcae"), 6, 3.0, 0.05)
	queue_free()
