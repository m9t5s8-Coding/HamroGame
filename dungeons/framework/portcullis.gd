class_name Portcullis
extends Node3D
## Bars that drop to seal a doorway.

const LIFT := 5.2

var width := 5.0
var is_open := false

var _bars: AnimatableBody3D


func _ready() -> void:
	_bars = AnimatableBody3D.new()
	_bars.sync_to_physics = false
	_bars.collision_layer = 1
	_bars.collision_mask = 0
	add_child(_bars)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 5.0, 0.3)
	shape.shape = box
	shape.position.y = 2.5
	_bars.add_child(shape)
	var count := int(width / 0.55)
	for i in count + 1:
		Toon.part(_bars, Toon.cone(0.07, 0.07, 4.7), DungeonKit.TRIM, Vector3(-width * 0.5 + width * i / count, 2.35, 0))
	for i in 3:
		Toon.part(_bars, Props.box_mesh(Vector3(width, 0.16, 0.2)), DungeonKit.TRIM.darkened(0.2), Vector3(0, 0.9 + i * 1.5, 0))
	_bars.position.y = LIFT if is_open else 0.0


func set_open(open: bool, at_once := false) -> void:
	if open != is_open and not at_once:
		Sfx.play(&"clang", global_position, 0.0, 0.5)
	is_open = open
	if at_once:
		_bars.position.y = LIFT if open else 0.0


func _physics_process(delta: float) -> void:
	_bars.position.y = move_toward(_bars.position.y, LIFT if is_open else 0.0, delta * (4.0 if is_open else 12.0))
