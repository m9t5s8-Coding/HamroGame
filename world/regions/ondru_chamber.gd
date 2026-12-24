class_name OndruChamber
extends Arena
## The round cistern where Ondru keeps his memory.

@export var ondru: Ondru
@export var gate: Stillgate
@export var start_range := 11.0

var started := false


func _ready() -> void:
	super()
	ondru.set_level(GameState.level)
	ondru.released.connect(_on_released)
	gate.set_open(false)
	gate.entered.connect(func() -> void: travel(gate.destination, &"gate"))
	hud.show_title("Cistern of the First Bell", "One toll")


func _physics_process(_delta: float) -> void:
	if started:
		return
	if player.global_position.distance_to(ondru.global_position) < start_range:
		begin()


func begin() -> void:
	started = true
	ondru.begin()
	hud.boss = ondru
	hud.show_title("")


func _on_released() -> void:
	if not GameState.has_flag(&"ondru_released"):
		GameState.set_flag(&"ondru_released")
		GameState.add_item(&"clapper_charm")
		EventBus.happened.emit("ondru_released")
	hud.boss = null
	player.hurtbox.invulnerable = true
	await get_tree().create_timer(1.5, false).timeout
	if not is_inside_tree():
		return
	hud.show_title("Recalled", "Someone closed the canal to stop a flood, and stayed.")
	gate.set_open(true)


func _after_defeat() -> void:
	# The checkpoint is directly outside: start the chamber again.
	get_tree().reload_current_scene()
