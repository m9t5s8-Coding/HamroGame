class_name Surge
extends Node3D
## A corridor where water rushes through on a rhythm. Stand behind a pillar until it passes.

const REST := 3.4
const WARNING := 1.1
const RUSH := 1.7
const SPEED := 15.0

var length := 36.0
var width := 8.0
## Flow is towards local -X.
var player: Player

var time := 0.0
var _front: MeshInstance3D
var _hinted := false


func _ready() -> void:
	_front = MeshInstance3D.new()
	_front.mesh = Props.box_mesh(Vector3(length, 1.1, width - 0.2))
	var foam := StandardMaterial3D.new()
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.albedo_color = Color(0.72, 0.93, 0.95, 0.42)
	_front.material_override = foam
	_front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_front)


func is_rushing() -> bool:
	return time > REST + WARNING


func is_sheltered() -> bool:
	var from := player.global_position + Vector3.UP * 0.7
	var ray := PhysicsRayQueryParameters3D.create(from, from + global_basis.x * 3.4, 1)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _physics_process(delta: float) -> void:
	var before := time
	time += delta
	if before < REST and time >= REST and _is_inside(8.0):
		Sfx.play(&"tell_heavy", player.global_position, 0.0, 0.8)
	if before < REST + WARNING and is_rushing() and _is_inside(8.0):
		Sfx.play(&"splash", player.global_position, 4.0, 0.7)
	if time > REST + WARNING + RUSH:
		time = 0.0
	# A low swell warns, then the rush fills the corridor.
	var tall := 0.0
	if is_rushing():
		tall = 1.0
	elif time > REST:
		tall = 0.18 + 0.06 * sin(time * 30.0)
	_front.visible = tall > 0.0
	_front.scale.y = maxf(tall, 0.01)
	_front.position.y = 0.55 * tall
	if is_rushing() and _is_inside(0.0) and not is_sheltered() and player.global_position.y - global_position.y < 1.6:
		player.move_and_collide(-global_basis.x * SPEED * delta)
		if not _hinted:
			_hinted = true
			EventBus.notice.emit("Wait behind the pillars")


func _is_inside(margin: float) -> bool:
	var local := to_local(player.global_position)
	return absf(local.x) < length * 0.5 + margin and absf(local.z) < width * 0.5 + margin and absf(local.y) < 4.0
