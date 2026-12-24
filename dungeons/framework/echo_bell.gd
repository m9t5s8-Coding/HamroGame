class_name EchoBell
extends Node3D
## A checkpoint. Coming near wakes it; using it heals. Defeat returns the player here.

var flag: StringName
var arena: Arena

var _swing := 0.0
var _pivot: Node3D
var _glow: OmniLight3D


func _ready() -> void:
	Toon.part(self, Toon.cone(0.7, 0.55, 0.4), DungeonKit.TRIM, Vector3(0, 0.2, 0))
	for side: float in [-1.0, 1.0]:
		Toon.part(self, Toon.cone(0.07, 0.07, 2.2), Props.TIMBER, Vector3(0.55 * side, 1.2, 0))
	Toon.part(self, Toon.cone(0.06, 0.06, 1.3), Props.TIMBER, Vector3(0, 2.25, 0), Vector3(0, 0, 90))
	_pivot = Node3D.new()
	_pivot.position.y = 2.15
	add_child(_pivot)
	Toon.part(_pivot, Toon.cone(0.38, 0.18, 0.6), Color("8fd9d2"), Vector3(0, -0.4, 0))
	_glow = OmniLight3D.new()
	_glow.light_color = Color("9ff0e6")
	_glow.omni_range = 7.0
	_glow.position.y = 1.8
	add_child(_glow)
	var use := Interactable.new()
	use.prompt = "Ring the Echo Bell"
	use.interacted.connect(func(_player: Player) -> void: ring())
	add_child(use)


func is_awake() -> bool:
	return GameState.has_flag(flag)


func ring() -> void:
	_swing = 1.0
	GameState.set_flag(flag)
	arena.player.refill()
	Sfx.play(&"bell", global_position, 2.0, 1.4)
	EventBus.notice.emit("Echo Bell   healed and saved")
	SaveGame.save()


func _process(delta: float) -> void:
	_swing = maxf(_swing - delta * 0.5, 0.0)
	_pivot.rotation.x = sin(Time.get_ticks_msec() * 0.01) * 0.5 * _swing
	_glow.light_energy = 1.6 if is_awake() else 0.25
	if not is_awake() and arena.player.global_position.distance_to(global_position) < 4.0:
		ring()
