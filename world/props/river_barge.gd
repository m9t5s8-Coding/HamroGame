class_name RiverBarge
extends Node3D
## The flat boat that goes between the regions. It bobs, and that is all it does.


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Toon.part(self, Props.box_mesh(Vector3(3.4, 0.5, 6.4)), Props.TIMBER, Vector3(0, 0.1, 0))
	for side: float in [-1.7, 1.7]:
		Toon.part(self, Props.box_mesh(Vector3(0.2, 0.5, 6.4)), Color("6b4630"), Vector3(side, 0.5, 0))
	Toon.part(self, Toon.cone(0.08, 0.06, 4.0), Props.TIMBER, Vector3(0, 2.2, -1.0))
	Toon.part(self, Props.box_mesh(Vector3(2.2, 1.7, 0.06)), Color("e4a04a"), Vector3(0, 3.0, -1.0))
	Toon.part(self, Toon.sphere(0.2), Color("ffd98a"), Vector3(0, 1.4, 2.6))


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	rotation = Vector3(sin(t * 0.9) * 0.02, 0.0, sin(t * 1.3) * 0.03)
