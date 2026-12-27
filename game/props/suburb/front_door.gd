@tool
class_name SuburbFrontDoor
extends Door
## The front door of a model home: painted, numbered, with a bell beside it.
## Each address has its own chime, and the town hears about every ring.

@export var address := "6"
@export var paint := "#8c2f2b"
## Which side of the opening the bell is on, as seen from outside.
@export var bell_side := 1.0
## Where the bell is on a house without walls, or zero for beside the door.
@export var bell_at := Vector3.ZERO

var _rung := 0.0


func _ready() -> void:
	super()
	for node: Node in _hinge.get_children():
		if node is MeshInstance3D:
			node.free()
	const WIDE := 0.94 # The model's size.
	for id: String in ["leaf", "metal"]:
		var made := Blocks.add_mesh(_hinge, id.capitalize(), SuburbKit.mesh("doors/front", id), Vector3(0.005, 0, 0))
		made.scale.x = (width - 0.01) / WIDE
		made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		if id == "leaf":
			made.material_override = SuburbKit.painted(paint, 0.35)
		else:
			made.visibility_range_end = 14.0
	var number := Label3D.new()
	number.text = address
	number.font = Lettering.font("serif_bold")
	number.font_size = 96
	number.pixel_size = 0.0018
	number.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	number.outline_size = 0
	number.modulate = Color("#d9b45e")
	number.position = Vector3(width / 2.0, 1.992, 0.0245)
	_hinge.add_child(number)
	if Engine.is_editor_hint():
		return
	var bell := Interactable.new()
	bell.name = "Bell"
	bell.prompt = "Ring the bell"
	bell.position = bell_at if bell_at != Vector3.ZERO else Vector3(bell_side * (width / 2.0 + 0.24), 1.15, 0.13)
	add_child(bell)
	Blocks.add_shape(bell, "Shape", Vector3(0.14, 0.18, 0.08), Vector3.ZERO)
	Blocks.add_mesh(bell, "Plate", SuburbKit.mesh("doors/front", "bell"), Vector3(0, 0, -0.03))
	Blocks.add_mesh(bell, "Button", SuburbKit.mesh("doors/front", "button"), Vector3(0, 0, -0.03))
	Blocks.light_from_probes(bell)
	bell.used.connect(func(_player: Player) -> void: ring())


func ring() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _rung < 0.4:
		return
	_rung = now
	Sounds.play(self, "switch", Vector3(0.7, 1.15, 0.1), -20.0, 1.4)
	Sounds.play(self, "suburb_bell_" + address, Vector3(0, 1.9, -0.8), -8.0)
	SuburbTown.of(self).tell(&"doorbell", {"at": address})
