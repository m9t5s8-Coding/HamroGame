class_name RootWay
extends Node3D
## A giant root to walk along: flat on top, round below. Give it at least two points.

const BARK := Color("6a5a68")
const MOSS := Color("6fa04e")

var points: Array[Vector3] = []
var width := 2.6


func _ready() -> void:
	for i in points.size() - 1:
		var from := points[i]
		var to := points[i + 1]
		# Pieces overlap a little, so there is no gap on bends.
		var along := (to - from).normalized()
		var length := from.distance_to(to) + width * 0.6
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.basis = Basis.looking_at(along)
		body.position = (from + to) * 0.5 - body.basis.y * 0.45
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(width, 0.9, length)
		shape.shape = box
		body.add_child(shape)
		add_child(body)
		Toon.part(body, Toon.capsule(width * 0.5, length + width * 0.5), BARK, Vector3(0, -0.1, 0), Vector3(90, 0, 0), Vector3(1.05, 1, 0.8))
		Toon.part(body, Props.box_mesh(Vector3(width * 0.72, 0.1, length)), MOSS, Vector3(0, 0.42, 0))
