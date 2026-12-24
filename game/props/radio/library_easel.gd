extends Prop
## An easel by the door with the sleeve of whatever record went out last.

var _sleeve: Node3D


func _ready() -> void:
	words("ON THE AIR", 0.045, Vector3(0, 1.442, -0.003), Color("ff8a5a"), "sign")
	var air := RadioAir.on(self)
	if air != null:
		air.aired.connect(_on_aired)


func _on_aired(kind: StringName, id: String) -> void:
	if kind != &"record" or RadioRecord.find(id).is_empty():
		return
	if _sleeve != null:
		_sleeve.queue_free()
		sound("radio_lib_sleeve", Vector3(0, 1.1, 0), -14.0)
	_sleeve = RadioRecord.sleeve(id)
	add_child(_sleeve)
	_sleeve.position = Vector3(0, 0.96, 0.055)
	_sleeve.rotation.x = deg_to_rad(-5.0)
	Blocks.light_from_probes(_sleeve)
