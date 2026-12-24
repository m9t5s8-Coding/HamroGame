class_name SluiceTwin
extends VerdigrisWarden
## One of two gatekeepers. Rill is strong while the water is high, Silt while it is low.
## The strong one shrugs off almost everything, so change the water and hit the other.

@export var loves_water := true

var pool: WaterPool
var _aura: StandardMaterial3D


func _ready() -> void:
	super()
	calls_for_help = false
	armour_share = 0.1


func is_strong() -> bool:
	return pool != null and (pool.depth > 0.25) == loves_water


func _pace() -> float:
	return 1.35 if is_strong() else 0.85


func _guard_factor(_hit: HitInfo) -> float:
	if composure.is_open or not is_strong():
		return 1.0
	Sfx.play(&"clang", global_position, -2.0, 0.7)
	_jolt = 0.4
	if not _hinted:
		_hinted = true
		EventBus.notice.emit("%s is strong in this water. Ring the bell." % data.display_name)
	return armour_share


func _on_wet_changed(_wet: bool) -> void:
	pass


func _build_model() -> void:
	super()
	var colour := Color("3a8fc0") if loves_water else Color("c08a4a")
	for part in _metal:
		part.material_override = Toon.material(colour, 0.0, 0.5)
	_aura = StandardMaterial3D.new()
	_aura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 3:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.62 - i * 0.1
		ring.outer_radius = 0.7 - i * 0.1
		Toon.part(_torso, ring, Color.WHITE, Vector3(0, 0.35 + i * 0.35, 0)).material_override = _aura
	model.scale = Vector3.ONE * 1.12


## They carry the great wheels that once worked the sluice.
func _build_weapon(hand: Node3D) -> void:
	Toon.part(hand, Toon.cone(0.06, 0.06, 2.2), Props.TIMBER, Vector3(0, -0.7, -0.8), Vector3(-90, 0, 0))
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.5
	wheel.outer_radius = 0.68
	Toon.part(hand, wheel, DungeonKit.TRIM, Vector3(0, -0.7, -2.2), Vector3(0, 0, 90))
	for i in 3:
		Toon.part(hand, Toon.cone(0.05, 0.05, 1.1), DungeonKit.TRIM, Vector3(0, -0.7, -2.2), Vector3(i * 60, 0, 0))


func _animate(delta: float) -> void:
	super(delta)
	var bright := Color("8fe0ff") if loves_water else Color("ffc070")
	_aura.albedo_color = bright if is_strong() else Color("2f3a40")
