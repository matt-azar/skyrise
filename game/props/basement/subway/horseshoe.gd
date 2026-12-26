class_name SubwayHorseshoe
extends Held
## A horseshoe to pitch. It is thrown like anything else, but flies flat, turns once
## on the way, and has a shoe's own shape, so a stake can stand inside it.

const PITS := &"subway_horseshoe_pits"
const TURN_SECONDS := 0.64
## The open end faces -Z, away from whoever holds it.
const OUTER := Vector2(0.076, 0.092)
const INNER := Vector2(0.05, 0.068)
const THICK := 0.012

static var _mesh: Mesh


func _init() -> void:
	super(&"subway_horseshoe", "Horseshoe", Vector3(0.152, THICK, 0.18))
	made_of = &"metal"
	mass = 1.1
	precious = true
	pose = Transform3D(Basis.from_euler(Vector3(0.75, 0.25, 0.1)), Vector3(0.2, -0.24, -0.46))
	add_child(figure())


## The shoe lying flat, its underside at the origin.
static func figure() -> MeshInstance3D:
	if _mesh == null:
		var outline := PackedVector2Array()
		for i: int in 17: # From one heel round the toe to the other.
			outline.append(_edge(i / 16.0, OUTER))
		for i: int in 17:
			outline.append(_edge(1.0 - i / 16.0, INNER))
		_mesh = Shapes.prism(outline, THICK, Blocks.material("#4d4a47 r0.42 m0.8"))
	var made := MeshInstance3D.new()
	made.mesh = _mesh
	made.rotation.x = -PI / 2.0
	made.position.y = THICK / 2.0
	return made


## A point round the shoe, with the toe at -Y of the outline.
static func _edge(way: float, size: Vector2) -> Vector2:
	var turned := deg_to_rad(lerpf(152.0, -152.0, way))
	return Vector2(sin(turned) * size.x, -cos(turned) * size.y)


func _enter_tree() -> void:
	var fallen := get_parent() as Hands.Dropped
	if fallen != null:
		_take_shape.call_deferred(fallen)


func _take_shape(fallen: Hands.Dropped) -> void:
	if not is_instance_valid(fallen) or not fallen.is_inside_tree():
		return
	for node: Node in fallen.get_children():
		if node is CollisionShape3D:
			node.queue_free()
	for i: int in 7:
		var way := (i + 0.5) / 7.0
		var at := (_edge(way, OUTER) + _edge(way, INNER)) / 2.0
		var next := (_edge(way + 0.02, OUTER) + _edge(way + 0.02, INNER)) / 2.0
		var piece := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.062, THICK, 0.022)
		piece.shape = box
		piece.position = Vector3(at.x, THICK / 2.0, -at.y)
		piece.rotation.y = (next - at).angle()
		fallen.add_child(piece)
	if fallen.linear_velocity.length() > 3.0:
		fallen.angular_damp = 0.0
		fallen.linear_damp = 0.0 # It is thin and heavy.
		fallen.angular_velocity = Vector3.UP * TAU / TURN_SECONDS
		get_tree().call_group(PITS, &"follow", fallen)
