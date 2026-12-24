class_name Bolt
extends Node3D
## A line between two points that fades at once: straight thread or jagged lightning.

var _age := 0.0
var _life := 0.16


static func spawn(parent: Node, from: Vector3, to: Vector3, colour: Color, width := 0.06, jag := 0.0) -> void:
	var bolt := Bolt.new()
	bolt.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(bolt)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour.lightened(0.35)
	var steps := 1 if jag <= 0.0 else maxi(int(from.distance_to(to) / 0.8), 2)
	var last := from
	for i in range(1, steps + 1):
		var point := from.lerp(to, float(i) / steps)
		if i < steps:
			point += Vector3(randf_range(-jag, jag), randf_range(-jag, jag), randf_range(-jag, jag))
		var length := last.distance_to(point)
		if length > 0.02:
			var piece := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(width, width, length)
			piece.mesh = box
			piece.material_override = material
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bolt.add_child(piece)
			var up := Vector3.UP if absf((point - last).normalized().y) < 0.98 else Vector3.RIGHT
			piece.look_at_from_position((last + point) * 0.5, point, up)
		last = point


func _process(delta: float) -> void:
	_age += delta
	var thin := maxf(1.0 - _age / _life, 0.01)
	for piece: Node3D in get_children():
		piece.scale = Vector3(thin, thin, 1.0)
	if _age >= _life:
		queue_free()
