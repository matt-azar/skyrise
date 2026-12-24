class_name HospitalSurgeryButterfly
extends Prop
## The butterfly from Mr. Pemberton's stomach, once it is out. It is tin and painted
## paper, and never seen to move: whenever nobody looks, it is somewhere else. In the
## end it goes back behind his door, where it lives.


const HOME := Vector3(-1.5, 0, -12) # Where the prop stands on the floor.
## Places on the floor's own plan, and the way its back faces.
const SPOTS: Array[Array] = [
	[Vector3(-2.76, 1.062, -11.2), Vector3.UP], # The rim of the dish
	[Vector3(0.3, 1.12, -12.82), Vector3.UP], # The pillow
	[Vector3(-1.5, 1.09, -9.0), Vector3.UP], # In the partition's doorway, for a moment
	[Vector3(3.86, 1.82, -12.95), Vector3.LEFT], # A clock
	[Vector3(-3.04, 1.2, -13.02), Vector3.UP],
	[Vector3(-1.5, 1.02, -14.78), Vector3.UP], # A window sill
	[Vector3(3.3, 1.02, -11.0), Vector3.UP], # Among the instruments
	[Vector3(-3.3, 1.175, -12.56), Vector3.UP], # His bow tie
]

var spot := -1 ## -1 inside Mr. Pemberton
var _model: Node3D
var _seen := false


func _ready() -> void:
	_model = model("#2c52c8 r0.4", "#e2a22a r0.5", 0.024)
	add_child(_model)
	fold(_model, 0.35)
	_model.hide()
	handle("Look at the butterfly", Vector3(0.07, 0.07, 0.07), Vector3.ZERO, func(_player: Player) -> void:
		Captions.say(self, "Tin and painted paper. It is holding perfectly still."), _model)
	remember()
	var timer := Timer.new()
	timer.wait_time = 1.5
	timer.timeout.connect(_wander)
	add_child(timer)
	timer.start()


## Comes out into the room, first onto the dish.
func appear() -> void:
	spot = 0
	_seen = false
	_place()


func hide_away() -> void:
	spot = -1
	_place()


func capture() -> Variant:
	return spot


func restore(state: Variant) -> void:
	spot = clampi(int(state), -1, SPOTS.size() - 1)
	_place()


func _wander() -> void:
	if spot < 0 or HospitalSurgery.distance(self) > 25.0:
		return
	if HospitalSurgery.is_seen(self, _model.global_position):
		_seen = _seen or get_viewport().get_camera_3d().global_position.distance_to(_model.global_position) < 5.0
		return
	if not _seen: # It waits to be found before it goes on.
		return
	var next := (spot + 1) % SPOTS.size()
	if not HospitalSurgery.is_seen(self, to_global((SPOTS[next][0] as Vector3) - HOME)):
		_seen = false
		spot = next
		_place()


func _place() -> void:
	_model.visible = spot >= 0
	for node: Node in _model.find_children("*", "CollisionShape3D", true, false):
		(node as CollisionShape3D).set_deferred(&"disabled", spot < 0)
	if spot < 0:
		return
	var up: Vector3 = SPOTS[spot][1]
	var side := Vector3.FORWARD.rotated(Vector3.UP, spot * 1.3) if up == Vector3.UP else Vector3.UP
	_model.transform = Transform3D(Basis(side.cross(up), side, up).orthonormalized(), (SPOTS[spot][0] as Vector3) - HOME)


## Lies in the x and y plane, its head toward +y and its back toward +z.
static func model(paint: String, dots: String, wide: float) -> Node3D:
	var root := Node3D.new()
	HospitalSurgery.bar(root, [Vector3(0, -wide * 0.45, 0.001), Vector3(0, wide * 0.4, 0.0012)], wide * 0.055, "#1f1a16 r0.6", 6)
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "Left" if side < 0.0 else "Right"
		root.add_child(wing)
		var outline: Array[Vector2] = []
		for point: Vector2 in [Vector2(0.03, 0.18), Vector2(0.5, 0.62), Vector2(0.86, 0.66), Vector2(0.92, 0.4), Vector2(0.6, 0.06), Vector2(0.7, -0.2), Vector2(0.52, -0.52), Vector2(0.24, -0.46), Vector2(0.03, -0.12)]:
			outline.append(Vector2(point.x * side, point.y) * wide)
		HospitalSurgery.cut(wing, outline, wide * 0.03, paint, Vector3(0, 0, 0.001))
		for spot_at: Vector3 in [Vector3(0.66, 0.42, 0.13), Vector3(0.44, -0.26, 0.1)]:
			HospitalSurgery.add(wing, Blocks.cylinder_mesh(Vector3(spot_at.z, 0.035, spot_at.z) * wide * 1.6, dots), Vector3(spot_at.x * side, spot_at.y, 0) * wide + Vector3(0, 0, 0.001), Vector3(PI / 2, 0, 0))
		HospitalSurgery.weld(wing)
		HospitalSurgery.bar(root, [Vector3(0, wide * 0.38, 0.0012), Vector3(side * wide * 0.2, wide * 0.72, 0.003)], wide * 0.012, "#1f1a16 r0.6", 4)
	return root


## 0 with its wings flat, 1 with them together above its back.
static func fold(butterfly: Node3D, much: float) -> void:
	(butterfly.get_node(^"Left") as Node3D).rotation.y = much * 1.35
	(butterfly.get_node(^"Right") as Node3D).rotation.y = -much * 1.35
