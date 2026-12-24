class_name BowlingPin
extends RigidBody3D
## One pin of the usual size and weight. Its origin is under its base.

signal knocked(at: Vector3, speed: float)

const MASS := 1.55
const MIDDLE := 0.146 # Its center of mass.
## Height and radius in inches, from the rule book.
const OUTLINE: Array[Vector2] = [
	Vector2(0, 1.016), Vector2(0.75, 1.414), Vector2(2.25, 1.953), Vector2(3.375, 2.255), Vector2(4.5, 2.383),
	Vector2(5.875, 2.282), Vector2(7.25, 1.852), Vector2(8.625, 1.236), Vector2(9.375, 0.983), Vector2(10, 0.899),
	Vector2(10.875, 0.935), Vector2(11.75, 1.047), Vector2(12.625, 1.203), Vector2(13.5, 1.274), Vector2(14.3, 1.02),
	Vector2(14.8, 0.55), Vector2(15, 0.0),
]
const INCH := 0.0254
const SIDES := 16

static var _shapes: Array[ConvexPolygonShape3D] = []
static var _mesh: ArrayMesh

var number := 1
## True while the pin is on the deck, whether up or down.
var out := true


func _init() -> void:
	mass = MASS
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3.UP * MIDDLE
	inertia = Vector3(0.0127, 0.0019, 0.0127) # Solid maple of this outline.
	physics_material_override = BowlingPlay.surface(0.2, 0.03)
	collision_layer = BowlingPlay.LAYER
	collision_mask = BowlingPlay.LAYER
	continuous_cd = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	max_contacts_reported = 3
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.05
	angular_damp = 2.2 # They clatter, but do not spin on like tops.
	for shape: ConvexPolygonShape3D in _pieces():
		var node := CollisionShape3D.new()
		node.shape = shape
		add_child(node)
	body_entered.connect(_knock)
	add_child(look())


func set_out(now: bool) -> void:
	out = now
	visible = now
	collision_layer = BowlingPlay.LAYER if now else 0
	collision_mask = BowlingPlay.LAYER if now else 0


static func look() -> MeshInstance3D:
	if _mesh == null:
		var outline := PackedVector2Array([Vector2.ZERO])
		for point: Vector2 in OUTLINE:
			outline.append(Vector2(point.y, point.x) * INCH)
		_mesh = Shapes.lathe(outline, load("res://art/materials/bowling_pin.tres") as Material, 20)
	var node := MeshInstance3D.new()
	node.mesh = _mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


## Convex slices: belly, shoulder, neck and head. One hull around the whole pin
## would fill in the neck, and pins would not tumble through each other's waists.
static func _pieces() -> Array[ConvexPolygonShape3D]:
	if _shapes.is_empty():
		for slice: Vector2i in [Vector2i(0, 6), Vector2i(6, 7), Vector2i(7, 9), Vector2i(9, 16)]:
			var points := PackedVector3Array()
			for i: int in range(slice.x, slice.y + 1):
				for side: int in SIDES:
					var angle := TAU * side / SIDES
					points.append(Vector3(sin(angle) * OUTLINE[i].y, OUTLINE[i].x, cos(angle) * OUTLINE[i].y) * INCH)
			var shape := ConvexPolygonShape3D.new()
			shape.points = points
			shape.margin = 0.003
			_shapes.append(shape)
	return _shapes


func _knock(body: Node) -> void:
	var other := body as RigidBody3D
	var speed := linear_velocity.length() if other == null else (linear_velocity - other.linear_velocity).length()
	if speed > 0.6 and out:
		knocked.emit(global_position, speed)
