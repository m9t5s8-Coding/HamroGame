class_name Eruption
extends Node3D
## A marked circle that bursts into roots a moment later. Belongs to nobody once laid.

var _disc: TelegraphDisc
var _hit: HitInfo
var _radius := 2.0
var _delay := 0.9
var _age := 0.0


static func spawn(parent: Node, at: Vector3, radius: float, delay: float, hit: HitInfo) -> Eruption:
	var burst := Eruption.new()
	burst._radius = radius
	burst._delay = delay
	burst._hit = hit
	parent.add_child(burst)
	burst.global_position = at
	burst.add_to_group(&"boss_effects")
	burst._disc = TelegraphDisc.spawn(parent, at, radius)
	return burst


func _exit_tree() -> void:
	if is_instance_valid(_disc):
		_disc.queue_free()


func _physics_process(raw_delta: float) -> void:
	_age += raw_delta * GameFeel.enemy_tempo
	_disc.set_progress(_age / _delay)
	if _age < _delay:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var offset := player.global_position - global_position
	if Vector2(offset.x, offset.z).length() < _radius and offset.y < 1.2:
		_hit.knockback = Vector3(offset.x, 0, offset.z).normalized() * 6.0
		player.hurtbox.receive(_hit)
	Burst.spawn(get_parent(), global_position + Vector3.UP * 0.5, Color("8a6a50"), 24, 8.0, 0.16)
	Sfx.play(&"crack", global_position, 2.0, 0.7)
	RootSpikes.spawn(get_parent(), global_position, _radius)
	queue_free()
