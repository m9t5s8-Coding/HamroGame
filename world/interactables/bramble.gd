class_name Bramble
extends Node3D
## A wall of dry thorns. Only fire gets through it, and it never grows back.

var id := ""
var size := Vector3(5, 3.4, 1.2)

var _body: StaticBody3D
var _burning := 0.0


func _ready() -> void:
	if GameState.has_flag(StringName("burnt:" + id)):
		queue_free()
		return
	add_to_group(&"brush")
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	_body.add_child(shape)
	add_child(_body)
	var count := int(size.x * 6.0)
	for i in count:
		var t := fposmod(i * 0.618, 1.0)
		var at := Vector3((t - 0.5) * size.x, size.y * fposmod(i * 0.37, 1.0) * 0.8 + 0.3, (fposmod(i * 0.23, 1.0) - 0.5) * size.z)
		Toon.part(self, Toon.cone(0.08, 0.02, 1.9), Color("7a4a3a") if i % 3 else Color("a0563c"), at, Vector3(i * 47 % 360, i * 83 % 360, i * 29 % 360))


func touch_fire(at: Vector3, reach: float) -> void:
	if _burning > 0.0:
		return
	var local := to_local(at)
	var nearest := Vector3(clampf(local.x, -size.x * 0.5, size.x * 0.5), 0, clampf(local.z, -size.z * 0.5, size.z * 0.5))
	if Vector2(local.x - nearest.x, local.z - nearest.z).length() > reach or absf(local.y) > size.y:
		return
	_burning = 0.01
	remove_from_group(&"brush")
	GameState.set_flag(StringName("burnt:" + id))
	Sfx.play(&"fire", global_position, 4.0, 0.7)
	EventBus.happened.emit("burnt:" + id)


func _process(delta: float) -> void:
	if _burning <= 0.0:
		return
	_burning += delta
	if fmod(_burning, 0.15) < delta:
		Burst.spawn(get_parent(), global_position + Vector3(randf_range(-0.5, 0.5) * size.x, randf() * size.y, 0), Color("ff8a3c"), 10, 4.0, 0.16)
	scale.y = maxf(1.0 - _burning / 1.4, 0.02)
	if _burning > 1.4:
		queue_free()
