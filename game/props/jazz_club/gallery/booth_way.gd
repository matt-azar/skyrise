class_name LullGalleryWay
extends Door
## The back of the second telephone booth. From the cellar it is a plain door. In the
## booth it is a panel with a catch. It faces the cellar and always opens that way.

const PANEL := "#5a3a24 r0.42"

var _catch: Interactable
var _tongue: MeshInstance3D


func _ready() -> void:
	super()
	for part: Node in _hinge.get_children():
		if part is MeshInstance3D and (part as MeshInstance3D).position.z < -0.03:
			part.free()
	(_handle.get_child(0) as Node3D).position.z += 0.05
	# Panels like the rest of the booth, on the booth's side.
	for y: float in [0.5, 1.36]:
		var panel := Blocks.add_mesh(_hinge, "Panel", Blocks.rounded_mesh(Vector3(width - 0.2, 0.66 if y < 1.0 else 0.86, 0.012), 0.005, PANEL), Vector3(width / 2.0, y, -0.026))
		panel.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	Blocks.add_mesh(_hinge, "Plate", Blocks.rounded_mesh(Vector3(0.045, 0.1, 0.006), 0.002, "#b8924e r0.32 m0.9"), Vector3(width - 0.075, 1.12, -0.026))
	_tongue = Blocks.add_mesh(_hinge, "Catch", Blocks.rounded_mesh(Vector3(0.016, 0.05, 0.022), 0.004, "#b8924e r0.32 m0.9"), Vector3(width - 0.075, 1.115, -0.038))
	_catch = Interactable.new()
	_catch.position = Vector3(width - 0.1, 1.12, -0.05)
	_hinge.add_child(_catch)
	Blocks.add_shape(_catch, "Shape", Vector3(0.2, 0.3, 0.05), Vector3.ZERO)
	_catch.used.connect(_on_used)
	_show()


func open(_from: Variant = null, instant := false) -> void:
	if not instant and _tongue != null:
		create_tween().tween_property(_tongue, ^"position:y", 1.14, 0.1)
		Sounds.play(self, "jazz_gallery_catch", Vector3(0, 1.1, 0), -6.0)
	super(null, instant)


func close(instant := false) -> void:
	super(instant)
	if _tongue != null:
		_tongue.position.y = 1.115


func _show() -> void:
	super()
	if _catch != null:
		_catch.prompt = "Close the panel" if is_open else "Lift the catch"
