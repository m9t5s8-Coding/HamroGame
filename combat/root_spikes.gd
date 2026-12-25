class_name RootSpikes
extends Node3D
## The look of roots coming up and sinking again. Harmless.

var _age := 0.0


static func spawn(parent: Node, at: Vector3, radius: float) -> void:
	var spikes := RootSpikes.new()
	parent.add_child(spikes)
	spikes.global_position = at
	for i in 6:
		var angle := TAU * i / 6.0
		var out := Vector3(cos(angle), 0, sin(angle)) * radius * 0.45
		Toon.part(spikes, Toon.cone(0.24, 0.0, 2.0), Color("6d5544"), out + Vector3.UP * 0.8, Vector3(sin(angle) * 24.0, 0, -cos(angle) * 24.0))


func _process(delta: float) -> void:
	_age += delta
	scale = Vector3(1, clampf(minf(_age * 12.0, (0.7 - _age) * 5.0), 0.01, 1.0), 1)
	if _age > 0.7:
		queue_free()
