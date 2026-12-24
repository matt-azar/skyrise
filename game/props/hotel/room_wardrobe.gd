class_name HotelWardrobe
extends Prop
## A tall wardrobe with two doors. Hangers, a robe and slippers are inside.

const LEAF := Vector3(0.505, 1.78, 0.025)

@export var with_robe := true

var open: Array[bool] = [false, false]

var _hinges: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	add_to_group(HotelBed.GROUP)
	part(HotelParts.shared("wardrobe_hangers", _hangers), Vector3.ZERO)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var hinge := pivot(Vector3(side * 0.51, 1.03, 0.29))
		part(HotelParts.shared("wardrobe_door %d" % i, func() -> Array:
			var middle := -side * LEAF.x / 2.0
			var parts: Array = [HotelParts.box(LEAF.x, LEAF.y, LEAF.z, middle, -LEAF.y / 2.0, 0, "hotel_walnut", 0.006)]
			for line: float in [0.09, 0.115, 0.14]:
				parts.append(HotelParts.box(0.005, LEAF.y - 0.2, 0.004, -side * (LEAF.x - line), -LEAF.y / 2.0 + 0.1, LEAF.z / 2.0, "hotel_gold"))
			parts.append(HotelParts.box(0.016, 0.26, 0.022, -side * (LEAF.x - 0.045), -0.13, LEAF.z / 2.0 + 0.012, "hotel_gold", 0.007))
			return parts), Vector3.ZERO, hinge)
		_hinges.append(hinge)
		_handles.append(handle("Open the wardrobe", LEAF + Vector3(0, 0, 0.03), Vector3(-side * LEAF.x / 2.0, 0, 0), func(_player: Player) -> void:
			_swing(i, not open[i]), hinge))
	if with_robe:
		_add_amenity("robe", Vector3(0.2, 1.68, 0))
		_add_amenity("slippers", Vector3(0.22, 0.16, 0.06))


func in_the_night() -> void:
	_swing(randi() % 2, true, true)


func capture() -> Variant:
	return open.duplicate()


func restore(saved: Variant) -> void:
	for i: int in 2:
		_swing(i, bool((saved as Array)[i]), true)


func _swing(which: int, now: bool, instant := false) -> void:
	open[which] = now
	_handles[which].prompt = "Close the wardrobe" if now else "Open the wardrobe"
	var angle := deg_to_rad(112.0) * (-1.0 if which == 0 else 1.0) if now else 0.0
	if instant:
		_hinges[which].rotation.y = angle
		return
	sound("door_open" if now else "door_close", Vector3(0, 1, 0.3), -15.0, 1.25)
	create_tween().tween_property(_hinges[which], "rotation:y", angle, 0.55).set_trans(Tween.TRANS_SINE)


func _add_amenity(what: String, at: Vector3) -> void:
	var thing := HotelAmenity.new()
	thing.name = what.to_pascal_case()
	thing.what = what
	thing.position = at
	add_child(thing)


static func _hangers() -> Array:
	var parts: Array = [HotelParts.tube([Vector3(-0.5, 1.7, 0), Vector3(0.5, 1.7, 0)], 0.012, "hotel_brass")]
	for x: float in [-0.38, -0.29, -0.22, -0.08, 0.2]:
		parts.append(HotelParts.tube([Vector3(x, 1.71, 0.018), Vector3(x, 1.722, 0), Vector3(x, 1.7, -0.016), Vector3(x, 1.65, 0)], 0.003, "hotel_brass"))
		parts.append(HotelParts.tube([Vector3(x, 1.59, -0.19), Vector3(x, 1.64, -0.05), Vector3(x, 1.65, 0), Vector3(x, 1.64, 0.05), Vector3(x, 1.59, 0.19)], 0.011, "hotel_walnut"))
	return parts
