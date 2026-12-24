class_name GymBathsDoor
extends Door
## A door in the baths: chrome and glass for the steam room, maple with a small
## window for the sauna, or painted steel for a stall.

@export_enum("glass", "maple", "stall") var style := "glass"
@export var paint := "#3f8f5f r0.4"
## How far a stall's door hangs above the floor.
@export var raised := 0.0
@export var number := ""


func _ready() -> void:
	_hinge = AnimatableBody3D.new()
	_hinge.sync_to_physics = false
	_hinge.position.x = -width / 2.0
	add_child(_hinge)
	var size := Vector3(width - 0.01, height - 0.015 - raised, THICKNESS)
	var middle := Vector3(width / 2.0, raised + size.y / 2.0, 0)
	Blocks.add_shape(_hinge, "LeafShape", size, middle)
	var leaf := BowlingAssembly.new()
	match style:
		"glass":
			_frame(leaf, size, 0.05, "chrome", middle)
			_pane(Vector3(size.x - 0.1, size.y - 0.1, 0.012), middle)
			for side: float in [-1.0, 1.0]:
				leaf.tube([Vector3(width - 0.1, 0.85, side * 0.02), Vector3(width - 0.1, 0.85, side * 0.07), Vector3(width - 0.1, 1.3, side * 0.07), Vector3(width - 0.1, 1.3, side * 0.02)], 0.011, "chrome")
		"maple":
			_frame(leaf, size, 0.12, "maple", middle)
			leaf.box(Vector3(size.x - 0.24, 0.95, 0.03), Vector3(middle.x, 0.6, 0), "maple")
			for i: int in 5:
				leaf.box(Vector3(size.x - 0.24, 0.006, 0.034), Vector3(middle.x, 0.22 + i * 0.19, 0), "#7a5a38 r0.8")
			leaf.box(Vector3(size.x - 0.24, 0.1, 0.045), Vector3(middle.x, 1.1, 0), "maple")
			_pane(Vector3(size.x - 0.24, size.y - 1.27, 0.012), Vector3(middle.x, 1.15 + (size.y - 1.27) / 2.0, 0))
			for side: float in [-1.0, 1.0]:
				leaf.rounded(Vector3(0.035, 0.3, 0.03), 0.012, Vector3(width - 0.07, 1.05, side * 0.055), "maple")
		"stall":
			leaf.rounded(Vector3(size.x, size.y, 0.022), 0.006, middle, paint)
			for side: float in [-1.0, 1.0]:
				leaf.rounded(Vector3(0.03, 0.1, 0.02), 0.006, Vector3(width - 0.07, 1.0, side * 0.018), "chrome")
			if not number.is_empty():
				leaf.text(number, 0.16, Vector3(middle.x, 1.5, 0.0118), GymClub.WHITE, "round")
	var mesh := Blocks.add_mesh(_hinge, "Leaf", leaf.build(), Vector3.ZERO)
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	Blocks.light_from_probes(self)
	add_to_group(FloorManager.PERSIST)
	_handle = Interactable.new()
	_hinge.add_child(_handle)
	Blocks.add_shape(_handle, "Shape", size + Vector3(0, 0, 0.03), middle)
	_handle.used.connect(_on_used)
	_show()


func _frame(leaf: BowlingAssembly, size: Vector3, wide: float, material: String, middle: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		leaf.rounded(Vector3(wide, size.y, 0.04), 0.008, middle + Vector3(side * (size.x - wide) / 2.0, 0, 0), material)
		leaf.box(Vector3(size.x - 2.0 * wide, wide, 0.038), middle + Vector3(0, side * (size.y - wide) / 2.0, 0), material)


func _pane(size: Vector3, at: Vector3) -> void:
	Blocks.add_mesh(_hinge, "Pane", Blocks.box_mesh(size, "glass"), at).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
