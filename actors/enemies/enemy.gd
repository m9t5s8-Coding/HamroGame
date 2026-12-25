class_name Enemy
extends CharacterBody3D
## Shared by every enemy: health, Composure, hits, wetness, being dragged, rewards.
## Subclasses implement _think() and the reaction hooks at the bottom.

const GRAVITY := 22.0
const YANK_TIME := 0.32

@export var data: EnemyData
@export var level := 1

var wet_time := 0.0
var burn_time := 0.0
## Wood takes fire badly.
var burn_scale := 1.0
## Too heavy to push or drag.
var is_heavy := false
var is_boss := false
## Health shares where a boss changes, drawn on its bar.
var phase_marks: Array[float] = []
## Camera distance while locked on. Zero keeps the camera's default.
var camera_distance := 0.0
var bar_height := 1.55
var facing := 0.0
var friction := 26.0

var _target: Player
var _disc: TelegraphDisc
var _flash := 0.0
var _yank_left := 0.0
var _burn_hit: HitInfo
var _burn_wait := 0.0

@onready var health: HealthComponent = $Health
@onready var composure: ComposureComponent = $Composure
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var model: Node3D = $Model


func _ready() -> void:
	add_to_group(&"enemies")
	set_level(level)
	composure.maximum = data.composure
	composure.opening_time = data.opening_time
	composure.reset()
	hurtbox.hit_received.connect(_on_hit)
	health.died.connect(_on_died)
	composure.opened.connect(_on_opened)
	composure.closed.connect(_on_closed)
	model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _exit_tree() -> void:
	AttackTurns.release(self)
	_clear_warning()


func _physics_process(raw_delta: float) -> void:
	var delta := raw_delta * GameFeel.enemy_tempo
	if wet_time > 0.0:
		wet_time -= delta
		if wet_time <= 0.0:
			_on_wet_changed(false)
	if burn_time > 0.0:
		_burn(delta)
	if _target == null:
		_target = get_tree().get_first_node_in_group(&"player") as Player
	_yank_left = maxf(_yank_left - delta, 0.0)
	if _yank_left <= 0.0 and not health.is_dead:
		_think(delta)

	velocity.y -= GRAVITY * delta
	# Slow the movement itself during a Clear Moment, then restore the real velocity.
	velocity *= GameFeel.enemy_tempo
	move_and_slide()
	velocity /= GameFeel.enemy_tempo
	if is_on_floor() and _yank_left <= 0.0 and _has_friction():
		var slide := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, friction * delta)
		velocity.x = slide.x
		velocity.z = slide.z
	if global_position.y < -12.0:
		health.damage(INF)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 9.0, 0.0)
		Toon.set_flash(model, _flash)
	_animate(delta)


# --- Used by other systems --------------------------------------------------

func set_level(new_level: int) -> void:
	level = clampi(new_level, data.level_range.x, data.level_range.y)
	health.reset(data.health * StatCurves.enemy_health_scale(level))


func is_burning() -> bool:
	return burn_time > 0.0


## Sets this alight. Water puts it out, and something wet only steams.
func ignite(hit: HitInfo, seconds: float) -> void:
	if wet_time > 0.0 or WaterPool.at(global_position) or WorldSky.raining_here:
		wet_time = minf(wet_time, 0.01)
		return
	if burn_time <= 0.0:
		_burn_wait = 0.5
		_on_ignited()
	_burn_hit = hit
	burn_time = maxf(burn_time, seconds)


func _burn(delta: float) -> void:
	burn_time -= delta
	_burn_wait -= delta
	if _burn_wait > 0.0 or health.is_dead or hurtbox.invulnerable:
		return
	_burn_wait = 0.5
	var amount := DamageCalc.compute(_burn_hit, StatCurves.enemy_defence(level), composure.is_open) * burn_scale * (1.0 + GameState.perk(&"burn_power"))
	EventBus.hit_landed.emit(hurtbox.global_position + Vector3.UP * 0.7, amount, false, false)
	Burst.spawn(get_parent(), hurtbox.global_position, Tone.COLOURS[Tone.Type.EMBER], 5, 3.0, 0.09)
	health.damage(amount)


func soak(seconds: float) -> void:
	burn_time = 0.0
	if wet_time <= 0.0:
		_on_wet_changed(true)
	wet_time = maxf(wet_time, seconds)


func is_wet() -> bool:
	return wet_time > 0.0 or WorldSky.raining_here or WaterPool.at(global_position) != null


func yank_to(point: Vector3) -> void:
	var gap := point - global_position
	gap.y = 0.0
	velocity = gap / YANK_TIME + Vector3.UP * GRAVITY * YANK_TIME * 0.5
	_yank_left = YANK_TIME
	_interrupt()


func bar_anchor() -> Vector3:
	return get_global_transform_interpolated().origin + Vector3.UP * bar_height


# --- Tools for subclasses ---------------------------------------------------

func _to_target() -> Vector3:
	if _target == null:
		return Vector3.INF
	var offset := _target.global_position - global_position
	offset.y = 0.0
	return offset


func _target_alive() -> bool:
	return _target != null and _target.state not in [Player.State.DEAD, Player.State.TALK]


## False when the player is down or hidden in a Mist Veil and not right next to us.
func _sees_target() -> bool:
	if not _target_alive():
		return false
	return _to_target().length() < 1.6 or not ChordField.is_veiled(get_tree(), _target.global_position)


func _make_hit(multiplier: float, knockback := Vector3.ZERO, heavy := false) -> HitInfo:
	var hit := HitInfo.new()
	hit.source = self
	hit.power = StatCurves.enemy_power(level)
	hit.multiplier = multiplier
	hit.knockback = knockback
	hit.heavy = heavy
	return hit


func _face(direction: Vector3) -> void:
	if Vector2(direction.x, direction.z).length() > 0.05:
		facing = atan2(-direction.x, -direction.z)


func _turn(direction: Vector3, speed: float, delta: float) -> void:
	if Vector2(direction.x, direction.z).length() > 0.05:
		facing = rotate_toward(facing, atan2(-direction.x, -direction.z), speed * delta)


func _forward() -> Vector3:
	return Vector3(-sin(facing), 0.0, -cos(facing))


func _speed_scale() -> float:
	return 0.7 if wet_time > 0.0 else 1.0


func _warn(at: Vector3, radius: float, half_angle := 3.2) -> void:
	_clear_warning()
	_disc = TelegraphDisc.spawn(get_parent(), at, radius, half_angle)


func _clear_warning() -> void:
	if is_instance_valid(_disc):
		_disc.queue_free()
	_disc = null


func _on_hit(hit: HitInfo) -> void:
	if health.is_dead:
		return
	var was_open := composure.is_open
	var guard := _guard_factor(hit)
	var amount := DamageCalc.roll(hit, StatCurves.enemy_defence(level), was_open) * guard
	if hit.source is Player and is_wet():
		amount *= 1.0 + GameState.perk(&"wet_power")
	var at := hurtbox.global_position + Vector3.UP * 0.5
	if is_boss and hit.source:
		# Show numbers on the near side of large bodies.
		at += (hit.source.global_position - global_position).normalized() * 1.4
	EventBus.hit_landed.emit(at, amount, hit.critical, was_open)
	_flash = 1.0
	health.damage(amount)
	if health.is_dead:
		return
	if guard >= 1.0:
		_react(hit)
	var strain := 1.0 + (GameState.perk(&"snag") if ToneField.any_at(global_position) else 0.0)
	composure.damage(hit.composure * strain * (1.0 if hit.heavy or hit.from_volt else guard))


func _on_died() -> void:
	remove_from_group(&"enemies")
	AttackTurns.release(self)
	_clear_warning()
	hurtbox.set_deferred(&"collision_layer", 0)
	GameState.add_xp_share(data.xp_share, level)
	GameState.add_chimes(roundi(data.xp_share * 200.0 * (1.0 + 0.1 * level)))
	if data.xp_share >= 0.1:
		GameState.add_dust(4)
	if data.material_id and randf() < data.material_chance:
		GameState.add_item(data.material_id)
	if data.charm_id and not GameState.items.has(data.charm_id) and randf() < data.charm_chance:
		GameState.add_item(data.charm_id)
	EventBus.enemy_defeated.emit(self)
	_fall()


# --- Hooks ------------------------------------------------------------------

func _think(_delta: float) -> void:
	pass


func _animate(_delta: float) -> void:
	pass


## Share of damage that gets through. Below 1 means the hit was guarded.
func _guard_factor(_hit: HitInfo) -> float:
	return 1.0


func _has_friction() -> bool:
	return true


func _react(_hit: HitInfo) -> void:
	pass


## Drop whatever is being done, for example when dragged.
func _interrupt() -> void:
	pass


func _on_wet_changed(_wet: bool) -> void:
	pass


func _on_ignited() -> void:
	pass


func _on_opened() -> void:
	pass


func _on_closed() -> void:
	pass


func _fall() -> void:
	collision_layer = 0
	Sfx.play(&"pop", global_position, 2.0, 0.8)
	Burst.spawn(get_parent(), hurtbox.global_position, Color("8fd9f5"), 28, 7.0, 0.13)
	get_tree().create_timer(0.35).timeout.connect(queue_free)
