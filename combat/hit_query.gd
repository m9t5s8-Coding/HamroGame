class_name HitQuery
## Finds hurtboxes inside a sphere, ignoring ones behind walls.
## Attack volumes are spheres for now; swept weapon casts arrive with real animations.

static var debug_draw := false


## already_hit remembers targets across the frames of one attack so each is hit once.
static func strike(from: Node3D, centre: Vector3, radius: float, team: Hurtbox.Team,
		hit: HitInfo, already_hit: Dictionary, check_walls := true) -> Array[Hurtbox]:
	if debug_draw:
		_draw_sphere(from, centre, radius)
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, centre)
	query.collision_mask = Hurtbox.LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var space := from.get_world_3d().direct_space_state
	var connected: Array[Hurtbox] = []
	for result in space.intersect_shape(query):
		var box := result.collider as Hurtbox
		if box == null or box.team != team or already_hit.has(box):
			continue
		var origin := from.global_position + Vector3.UP * 0.8
		var ray := PhysicsRayQueryParameters3D.create(origin, box.global_position, 1)
		var wall := space.intersect_ray(ray)
		# Something solid that can be struck does not shield itself.
		if check_walls and wall and (wall.collider as Node).get_parent() != box.get_parent():
			continue
		already_hit[box] = true
		if box.receive(hit):
			connected.append(box)
	return connected


static func _draw_sphere(from: Node3D, centre: Vector3, radius: float) -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.8, 0.2, 0.18)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	ball.mesh = mesh
	from.get_parent().add_child(ball)
	ball.global_position = centre
	from.get_tree().create_timer(0.15).timeout.connect(ball.queue_free)
