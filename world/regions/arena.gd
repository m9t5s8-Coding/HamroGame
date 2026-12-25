class_name Arena
extends Node3D
## Shared by playable test spaces: the player, camera, HUD and debug keys.

const ENEMIES: Array[PackedScene] = [
	preload("res://actors/enemies/puddlekin.tscn"),
	preload("res://actors/enemies/bellhusk.tscn"),
	preload("res://actors/enemies/reedback.tscn"),
	preload("res://actors/enemies/mosswolf.tscn"),
	preload("res://actors/enemies/sporecap.tscn"),
	preload("res://actors/enemies/barkguard.tscn"),
	preload("res://actors/enemies/lurevine.tscn"),
]
const PLAYER_RESPAWN := 2.5

@export var player: Player
@export var camera_rig: CameraRig
@export var hud: Hud
@export_file("*.tscn") var debug_destination := ""

var arena_radius := 12.0
## True where creatures hunt by sound, so the HUD shows how loud the player is.
var listens := false

var _next_debug_enemy := 0
var _leaving := false


func _ready() -> void:
	GameFeel.base_time_scale = Settings.num("game_speed")
	EventBus.player_died.connect(_on_player_died)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	GameFeel.base_time_scale = 1.0
	GameFeel.enemy_tempo = 1.0
	Engine.time_scale = 1.0


func spawn_enemy(at: Vector3, scene := ENEMIES[0], level := GameState.level) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.position = at
	enemy.level = level
	add_child(enemy)
	return enemy


## Height of the floor under a point. Regions with terrain override this.
func ground_at(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


## Which footstep sound the ground makes.
func surface_at(_point: Vector3) -> StringName:
	return &"step_stone"


func travel(path: String, entry: StringName = &"") -> void:
	if _leaving or path.is_empty():
		return
	_leaving = true
	if entry:
		GameState.entry = entry
		SaveGame.save()
	player.set_talking(true)
	Sfx.play(&"toll", player.global_position, 2.0)
	await hud.fade_out()
	get_tree().change_scene_to_file(path)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_spawn"):
		var ahead := Vector3(-sin(camera_rig.yaw), 0.0, -cos(camera_rig.yaw)) * 6.0
		var spot := (player.global_position + ahead)
		spot = Vector3(spot.x, 0.0, spot.z).limit_length(arena_radius)
		spawn_enemy(ground_at(spot) + Vector3.UP * 0.3, ENEMIES[_next_debug_enemy])
		_next_debug_enemy = (_next_debug_enemy + 1) % ENEMIES.size()
	elif event.is_action_pressed(&"debug_slow"):
		GameFeel.base_time_scale = 0.3 if GameFeel.base_time_scale > 0.5 else Settings.num("game_speed")
	elif event.is_action_pressed(&"debug_god"):
		player.god_mode = not player.god_mode
	elif event.is_action_pressed(&"debug_hits"):
		HitQuery.debug_draw = not HitQuery.debug_draw
	elif event.is_action_pressed(&"debug_refill"):
		if player.state == Player.State.DEAD:
			player.revive()
		else:
			player.refill()
	elif event.is_action_pressed(&"debug_travel"):
		travel(debug_destination)
	elif event.is_action_pressed(&"debug_level"):
		GameState.add_xp_share(1.0)
	elif event.is_action_pressed(&"debug_restart"):
		get_tree().reload_current_scene()


func _on_player_died() -> void:
	await get_tree().create_timer(PLAYER_RESPAWN, false).timeout
	if is_inside_tree() and player.state == Player.State.DEAD:
		_after_defeat()


func _after_defeat() -> void:
	player.revive()
