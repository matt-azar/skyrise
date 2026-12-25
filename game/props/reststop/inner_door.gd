extends Door
## A door inside the motel's rooms, of plain veneer in a painted frame. Its
## width is that of its opening. The one between two rooms is `bolted`.

@export var bolted := false


func _ready() -> void:
	super()
	for plain: Node in _hinge.find_children("*", "MeshInstance3D", false, false):
		(plain as MeshInstance3D).hide()
	var kind := "between" if bolted else "inner"
	for part: MeshInstance3D in [Blocks.add_mesh(_hinge, "Model", RestStopParts.mesh("doors", kind), Vector3.ZERO), Blocks.add_mesh(self, "Frame", RestStopParts.mesh("doors", kind + "_frame"), Vector3.ZERO)]:
		part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


## Always away from its frame's stop.
func open(_from: Variant = null, instant := false) -> void:
	_swing(true, OPEN_ANGLE, instant)
