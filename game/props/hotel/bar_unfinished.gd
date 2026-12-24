extends Prop
## A drink somebody has started, in front of the warm stool.

const COLOR := Color("#8a3a14")

var _glass: HotelGlass
var _handle: Interactable


func _ready() -> void:
	cylinder(0.047, 0.003, Vector3(0, 0.0015, 0), "#e8dcc0 r0.9")
	_handle = handle("Take the half-finished drink", Vector3(0.1, 0.14, 0.1), Vector3(0, 0.07, 0), _take)
	_glass = HotelGlass.new("rocks")
	add_child(_glass)
	_glass.position.y = 0.003
	_glass.set_ice(2)
	_glass.fill(0.45, COLOR)
	Blocks.light_from_probes(self)


func _take(player: Player) -> void:
	_handle.enabled = false
	remove_child(_glass)
	_glass.transform = Transform3D.IDENTITY
	HotelGlass.hand_over(player, _glass, "Half-finished drink", "Rye and sweet vermouth. The ice has hardly melted.", COLOR, 0.4)
