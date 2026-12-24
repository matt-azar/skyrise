class_name YellowChair
extends YellowProp
## A steel folding chair. It can be folded, carried and opened anywhere, and it always
## faces a wall once it has been left alone.

@export var loose := false ## Opened by the player, so it is saved by the rack.

var _seat: Seat
var _frame: Node3D


func _ready() -> void:
	add_to_group(&"yellow_chair")
	if loose:
		add_to_group(&"yellow_left")
	_frame = pivot(Vector3.ZERO)
	open_parts(_frame)
	_seat = Seat.new()
	_seat.size = Vector3(0.46, 0.84, 0.46)
	_seat.position = Vector3(0, 0.45, 0)
	add_child(_seat)
	handle("Fold the chair", Vector3(0.4, 0.2, 0.08), Vector3(0, 0.76, -0.2), _fold)
	every(5.0, turn_away)


static func open_parts(to: Node3D) -> void:
	var steel := "#8f8468 r0.35 m0.6"
	for side: float in [-1.0, 1.0]:
		var x := side * 0.205
		Blocks.add_mesh(to, "Leg", Shapes.tube(PackedVector3Array([Vector3(x, 0.01, 0.21), Vector3(x, 0.42, 0.03), Vector3(x, 0.68, -0.19), Vector3(x * 0.96, 0.84, -0.225)]), 0.011, Blocks.material(steel)), Vector3.ZERO)
		Blocks.add_mesh(to, "Back", Shapes.tube(PackedVector3Array([Vector3(x * 0.9, 0.01, -0.22), Vector3(x * 0.9, 0.435, 0.15)]), 0.010, Blocks.material(steel)), Vector3.ZERO)
	Blocks.add_mesh(to, "Bar", Shapes.tube(PackedVector3Array([Vector3(-0.185, 0.11, -0.13), Vector3(0.185, 0.11, -0.13)]), 0.007, Blocks.material(steel)), Vector3.ZERO)
	var pan := Blocks.add_mesh(to, "Pan", Blocks.rounded_mesh(Vector3(0.4, 0.024, 0.39), 0.011, "#a89a76 r0.4 m0.2"), Vector3(0, 0.438, 0.0))
	pan.rotation.x = 0.04
	var rest := Blocks.add_mesh(to, "Rest", Blocks.rounded_mesh(Vector3(0.4, 0.17, 0.016), 0.007, "#a89a76 r0.4 m0.2"), Vector3(0, 0.755, -0.205))
	rest.rotation.x = -0.18


## Folded flat, standing on its feet.
static func folded_parts(to: Node3D, at: Vector3) -> void:
	var steel := "#8f8468 r0.35 m0.6"
	for side: float in [-1.0, 1.0]:
		Blocks.add_mesh(to, "Leg", Shapes.tube(PackedVector3Array([Vector3(side * 0.205, 0.0, 0.0), Vector3(side * 0.205, 0.96, 0.0)]), 0.011, Blocks.material(steel)), at)
	Blocks.add_mesh(to, "Pan", Blocks.rounded_mesh(Vector3(0.39, 0.39, 0.02), 0.009, "#a89a76 r0.4 m0.2"), at + Vector3(0, 0.44, 0.012))
	Blocks.add_mesh(to, "Rest", Blocks.rounded_mesh(Vector3(0.4, 0.17, 0.016), 0.007, "#a89a76 r0.4 m0.2"), at + Vector3(0, 0.86, 0.0))


static func folded() -> Held:
	var made := Held.new(&"yellow_chair", "Folding chair", Vector3(0.44, 0.05, 0.5))
	var inner := Node3D.new()
	made.add_child(inner)
	folded_parts(inner, Vector3(0, -0.45, 0))
	inner.rotation = Vector3(-PI / 2.0, 0, 0)
	inner.position.y = 0.02
	made.pose = Transform3D(Basis(Vector3.UP, 1.25) * Basis(Vector3.RIGHT, PI / 2.0 - 0.15), Vector3(0.36, -0.42, -0.62))
	made.verb = "Unfold it here"
	made.mass = 3.0
	made.on_use = func(by: Player) -> void: unfold(by)
	return made


## Opens the chair in front of the player, facing them, if there is floor for it.
static func unfold(by: Player) -> YellowChair:
	var flat := Vector3(-by.camera.global_basis.z.x, 0, -by.camera.global_basis.z.z).normalized()
	var at := by.global_position + flat * 1.05
	var space := by.get_world_3d().direct_space_state
	var room := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.42, 0.8, 0.42)
	room.shape = shape
	room.collision_mask = 1
	room.transform = Transform3D(Basis(Vector3.UP, atan2(-flat.x, -flat.z)), at + Vector3.UP * 0.5)
	if not space.intersect_shape(room, 1).is_empty():
		return null
	var made := set_out(by, at, atan2(-flat.x, -flat.z))
	Hands.of(by).discard()
	made.sound("yellow_chair", Vector3.UP * 0.4, -7.0)
	return made


static func set_out(near: Node, at: Vector3, turn: float) -> YellowChair:
	var yellow := Yellow.of(near)
	var made := YellowChair.new()
	made.name = "LooseChair"
	made.loose = true
	yellow.get_parent().add_child(made, true)
	made.global_position = Vector3(at.x, yellow.global_position.y, at.z)
	made.rotation.y = turn
	YellowLook.convert_all(made)
	return made


func _fold(by: Player) -> void:
	sound("yellow_chair", Vector3.UP * 0.4, -7.0, 0.9)
	give(by, folded())
	remove_from_group(&"yellow_left")
	hide()
	_seat.enabled = false
	remove_from_group(&"yellow_chair")
	for area: Node in find_children("*", "Interactable", true, false):
		(area as Interactable).enabled = false
	if loose:
		queue_free()


## Nobody is left to see which way it faces.
func turn_away() -> bool:
	if not visible or _seat.sitter != null or player_distance() < 3.5:
		return false
	for high: float in [0.05, 0.45, 0.85]:
		for side: float in [-0.25, 0.25]:
			if not is_unseen(Vector3(side, high, side)) or not is_unseen(Vector3(side, high, -side)):
				return false
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * 1.2
	var best := INF
	var turn := rotation.y
	for i: int in 4:
		var way := Vector3(sin(i * PI / 2.0), 0, cos(i * PI / 2.0))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * 20.0, 1))
		var far := from.distance_to(hit.position) if not hit.is_empty() else INF
		if far < best:
			best = far
			turn = i * PI / 2.0
	if absf(angle_difference(rotation.y, turn)) < 0.05:
		return false
	rotation.y = turn
	return true
