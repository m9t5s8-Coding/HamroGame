class_name Burst
## Short throwaway particle pops.


static func spawn(parent: Node, at: Vector3, colour: Color, amount := 10, speed := 4.0, size := 0.1) -> void:
	var particles := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	mesh.material = material
	particles.mesh = mesh
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.lifetime = 0.45
	particles.direction = Vector3.UP
	particles.spread = 85.0
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.gravity = Vector3.DOWN * 12.0
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	particles.scale_amount_curve = shrink
	particles.finished.connect(particles.queue_free)
	parent.add_child(particles)
	particles.global_position = at
	particles.emitting = true
