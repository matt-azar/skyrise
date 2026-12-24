class_name HotelSecretShelf
extends Prop
## A bookcase on a hinge. The odd red book beside it swings it out, and so does
## the bell pull inside. The shelf is hinged at its right front corner.

const SHELF := "res://game/props/generated/hotel_library_shelf_a.tscn"
const WIDE := 1.1
const DEEP := 0.34

var is_open := false

var _hinge: Node3D
var _shape: CollisionShape3D
var _book: Node3D


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(WIDE / 2.0, 0, DEEP / 2.0))
	var shelf := (load(SHELF) as PackedScene).instantiate() as StaticBody3D
	for node: Node in shelf.find_children("*", "MeshInstance3D", true, false):
		var copy := part((node as MeshInstance3D).mesh, Vector3(-WIDE / 2.0, 0, -DEEP / 2.0) + (node as MeshInstance3D).position, _hinge)
		copy.name = "Shelf"
	shelf.free()
	await FloorManager.breathe(self)
	_shape = CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(WIDE, 3.1, DEEP)
	_shape.shape = solid
	add_child(_shape)
	_book = pivot(Vector3(-WIDE / 2.0 - 0.2, 1.42, DEEP / 2.0 - 0.1))
	rounded(Vector3(0.05, 0.25, 0.18), 0.006, Vector3(0, 0.125, 0.035), "#a02028 r0.45", _book)
	for y: float in [0.05, 0.2]:
		box(Vector3(0.052, 0.006, 0.182), Vector3(0, y, 0.035), "hotel_gold", _book)
	handle("Pull out \"The Smallest Room\"", Vector3(0.12, 0.32, 0.1), Vector3(-WIDE / 2.0 - 0.2, 1.55, DEEP / 2.0 + 0.08), func(_player: Player) -> void: _pull())
	handle("Pull the cord", Vector3(0.14, 0.5, 0.14), Vector3(-WIDE / 2.0 - 0.45, 1.45, -DEEP / 2.0 - 0.08), func(_player: Player) -> void: _pull())
	tube([Vector3(-WIDE / 2.0 - 0.45, 2.3, -DEEP / 2.0 - 0.05), Vector3(-WIDE / 2.0 - 0.45, 1.35, -DEEP / 2.0 - 0.05)], 0.006, "hotel_velvet_red")
	lathe([Vector2(0.0, -0.09), Vector2(0.018, -0.085), Vector2(0.01, -0.02), Vector2(0.0, 0.0)], Vector3(-WIDE / 2.0 - 0.45, 1.35, -DEEP / 2.0 - 0.05), "hotel_gold")
	_set_open(false)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_set_open(bool(state))


func _pull() -> void:
	create_tween().tween_property(_book, "rotation:x", 0.5, 0.25)
	await get_tree().create_timer(0.3).timeout
	create_tween().tween_property(_book, "rotation:x", 0.0, 0.5)
	is_open = not is_open
	_shape.disabled = true
	sound("hotel_lib_shelf", Vector3(0, 1.0, 0), -3.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_hinge, "rotation:y", _angle(), 2.2)
	tween.tween_callback(_settle)
	if is_open and Facts.has("hotel.nook") == false:
		Facts.put("hotel.nook")


func _angle() -> float:
	return PI * 0.5 if is_open else 0.0


func _set_open(now: bool) -> void:
	is_open = now
	_hinge.rotation.y = _angle()
	_place_shape()
	_shape.disabled = false


func _place_shape() -> void:
	var turned := Basis(Vector3.UP, _angle())
	_shape.transform = Transform3D(turned, _hinge.position + turned * Vector3(-WIDE / 2.0, 1.55, -DEEP / 2.0))


## Solid again once nobody is in the way.
func _settle() -> void:
	_place_shape()
	var box_size := (_shape.shape as BoxShape3D).size / 2.0 + Vector3.ONE * 0.32
	var player := get_tree().get_first_node_in_group(&"player") as Player
	while player != null:
		var local := (_shape.global_transform.affine_inverse() * player.global_position).abs()
		if local.x > box_size.x or local.z > box_size.z or local.y > box_size.y:
			break
		await get_tree().create_timer(0.3).timeout
	_shape.disabled = false
