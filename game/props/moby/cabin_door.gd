class_name MobyCabinDoor
extends Door
## “A thin one, with fixed blinds inserted, in place of upper panels.”

var paint := "moby_white_loose"
## Always opens toward +Z, where a door the other way would block a passage.
var one_way := false


func _ready() -> void:
	super()
	var leaf := _hinge.get_node(^"Leaf") as MeshInstance3D
	leaf.mesh = HotelParts.shared("moby_cabin_door %s %s" % [width, paint], _louvered)
	for node: Node in _hinge.get_children():
		if node is MeshInstance3D and node != leaf:
			node.queue_free()


func open(from: Variant = null, instant := false) -> void:
	super(null if one_way else from, instant)


func _louvered() -> Array:
	const KNOB := "#9a7a3e r0.4 m0.85"
	var wide := width - 0.012
	var high := height - 0.02
	var parts: Array = []
	for side: float in [-1.0, 1.0]:
		parts.append(HotelParts.box(0.085, high, 0.036, side * (wide / 2.0 - 0.0425), -high / 2.0, 0, paint, 0.004))
		parts.append(HotelParts.lathe([Vector2(0, 0.03), Vector2(0.018, 0.026), Vector2(0.022, 0.014), Vector2(0.009, 0.004), Vector2(0.02, 0)], 0, 0, 0, KNOB))
		parts[-1] = [parts[-1][0], Transform3D(Basis(Vector3.RIGHT, side * PI / 2.0), Vector3(wide / 2.0 - 0.045, 1.0 - high / 2.0, side * 0.018))]
	for rail: Vector2 in [Vector2(0, 0.17), Vector2(0.86, 0.1), Vector2(high - 0.1, 0.1)]:
		parts.append(HotelParts.box(wide - 0.16, rail.y, 0.034, 0, rail.x - high / 2.0, 0, paint, 0.003))
	parts.append(HotelParts.box(wide - 0.16, 0.7, 0.014, 0, 0.165 - high / 2.0, 0, paint))
	var slats := floori((high - 0.1 - 0.96) / 0.045)
	for i: int in slats:
		parts.append(HotelParts.turned(HotelParts.box(wide - 0.165, 0.007, 0.044, 0, 0.98 + i * 0.045 - high / 2.0, 0, paint), Vector3(40, 0, 0)))
	return parts
