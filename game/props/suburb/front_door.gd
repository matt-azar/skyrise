@tool
class_name SuburbFrontDoor
extends Door
## The front door of a model home: painted, numbered, with a bell beside it.
## Each address has its own chime, and the town hears about every ring.

@export var address := "6"
@export var paint := "#8c2f2b"
## Which side of the opening the bell is on, as seen from outside.
@export var bell_side := 1.0

var _rung := 0.0


func _ready() -> void:
	super()
	var leaf := _hinge.get_node(^"Leaf") as MeshInstance3D
	var coat := Blocks.paint(paint + " r0.35")
	leaf.material_override = coat
	for row: Array in [[0.18, 0.62], [0.92, 0.3], [1.32, 0.58]]: # Panels.
		for column: float in [-1.0, 1.0]:
			for side: float in [-1.0, 1.0]:
				var panel := Blocks.add_mesh(_hinge, "Panel", Blocks.rounded_mesh(Vector3(width * 0.34, float(row[1]), 0.02), 0.008, paint + " r0.35"),
						Vector3(width / 2.0 + column * width * 0.215, float(row[0]) + float(row[1]) / 2.0, side * 0.022))
				panel.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var number := Label3D.new()
	number.text = address
	number.font = Lettering.font("serif_bold")
	number.font_size = 96
	number.pixel_size = 0.0016
	number.outline_size = 0
	number.modulate = Color("#d9b45e")
	number.position = Vector3(width / 2.0, 1.99, 0.026)
	_hinge.add_child(number)
	if Engine.is_editor_hint():
		return
	var bell := Interactable.new()
	bell.name = "Bell"
	bell.prompt = "Ring the bell"
	bell.position = Vector3(bell_side * (width / 2.0 + 0.24), 1.15, 0.13)
	add_child(bell)
	Blocks.add_shape(bell, "Shape", Vector3(0.14, 0.18, 0.08), Vector3.ZERO)
	Blocks.add_mesh(bell, "Plate", Blocks.rounded_mesh(Vector3(0.055, 0.11, 0.014), 0.005, "brass"), Vector3.ZERO)
	var button := Blocks.add_mesh(bell, "Button", Blocks.cylinder_mesh(Vector3(0.022, 0.012, 0.022), "#fff2d8 r0.3 g0.8"), Vector3(0, 0, 0.01))
	button.rotation.x = PI / 2.0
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
