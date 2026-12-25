class_name PollenDrift
extends Node3D
## Violet pollen hanging in the air. Any sound made inside it carries much further.

const CARRY := 2.4

var radius := 3.0

var _puffs: Array[MeshInstance3D] = []
var _stir := 0.0


func _ready() -> void:
	add_to_group(&"pollen")
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.72, 0.5, 0.95, 0.24)
	for i in 14:
		var puff := MeshInstance3D.new()
		puff.mesh = Toon.sphere(0.3 + 0.35 * fposmod(i * 0.37, 1.0))
		puff.material_override = look
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var around := Vector2.from_angle(i * 2.4) * radius * sqrt((i + 0.5) / 14.0)
		puff.position = Vector3(around.x, 0.3 + 0.8 * fposmod(i * 0.61, 1.0), around.y)
		puff.set_meta(&"home", puff.position)
		add_child(puff)
		_puffs.append(puff)


func contains(point: Vector3) -> bool:
	var offset := point - global_position
	return Vector2(offset.x, offset.z).length() < radius and absf(offset.y) < 2.5


func stir() -> void:
	_stir = 1.0


func _process(delta: float) -> void:
	_stir = maxf(_stir - delta, 0.0)
	var t := Time.get_ticks_msec() * 0.001
	for i in _puffs.size():
		var home: Vector3 = _puffs[i].get_meta(&"home")
		_puffs[i].position = home * (1.0 + _stir * 0.25) + Vector3(sin(t * 0.5 + i), sin(t * 0.8 + i * 2.0), cos(t * 0.6 + i)) * 0.18
