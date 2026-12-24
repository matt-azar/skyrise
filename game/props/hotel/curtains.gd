extends Prop
## Pleated velvet drapes on a pelmet, drawn open and shut by hand. The origin is
## on the floor at the wall's face, in the middle of the window.

## How wide a stretch of wall they cover when shut.
@export var width := 3.0
## Top of the pelmet. 0 fits the room, up to 3.53 m.
@export var height := 0.0
@export var material := "hotel_velvet_red"
@export var shut := false

const OPEN_SHARE := 0.24
const SECONDS := 1.5

var _drapes: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _ties: Array[Node3D] = []
var _tween: Tween

static var _rooms: Array = []
static var _meshes: Dictionary[String, ArrayMesh] = {}


func _ready() -> void:
	remember()
	if height <= 0.0:
		height = minf(3.53, _ceiling() - 0.04)
	var tall := height - 0.12
	for side: float in [-1.0, 1.0]:
		var drape := pivot(Vector3(side * width / 2.0, 0.015, 0.125))
		part(_pleats(width / 2.0 + 0.03, tall, material), Vector3.ZERO, drape).rotation.y = 0.0 if side < 0.0 else PI
		_drapes.append(drape)
		_handles.append(handle("", Vector3.ONE, Vector3.ZERO, func(_player: Player) -> void: draw(not shut)))
		var tie := pivot(Vector3(side * (width / 2.0 - width * OPEN_SHARE / 4.0), 1.05, 0.125))
		rounded(Vector3(width * OPEN_SHARE / 2.0 + 0.05, 0.05, 0.17), 0.02, Vector3.ZERO, "hotel_gold", tie)
		_ties.append(tie)
	# A stepped pelmet with a gold hem.
	rounded(Vector3(width + 0.14, 0.2, 0.22), 0.012, Vector3(0, height - 0.1, 0.11), material)
	rounded(Vector3(width * 0.5, 0.27, 0.235), 0.012, Vector3(0, height - 0.135, 0.1175), material)
	rounded(Vector3(width * 0.22, 0.33, 0.25), 0.012, Vector3(0, height - 0.165, 0.125), material)
	for step: Vector3 in [Vector3(width + 0.15, 0.2, 0.23), Vector3(width * 0.5 + 0.01, 0.27, 0.245), Vector3(width * 0.22 + 0.01, 0.33, 0.26)]:
		box(Vector3(step.x, 0.014, step.z), Vector3(0, height - step.y - 0.004, step.z / 2.0), "hotel_gold")
	_pose(1.0 if shut else 0.0)
	_show()


func capture() -> Variant:
	return shut


func restore(state: Variant) -> void:
	shut = bool(state)
	_pose(1.0 if shut else 0.0)
	_show()


func draw(closing: bool) -> void:
	if closing == shut:
		return
	shut = closing
	sound("hotel_curtain", Vector3(0, 2, 0.1), -10.0, randf_range(0.94, 1.06))
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_pose, 0.0 if closing else 1.0, 1.0 if closing else 0.0, SECONDS).set_trans(Tween.TRANS_SINE)
	_show()


func _pose(amount: float) -> void:
	var share := lerpf(OPEN_SHARE, 1.0, amount)
	for drape: Node3D in _drapes:
		drape.scale.x = share
	for tie: Node3D in _ties:
		tie.visible = amount < 0.02


func _show() -> void:
	var wide := width / 2.0 * (1.0 if shut else OPEN_SHARE)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_handles[i].prompt = "Open the curtains" if shut else "Close the curtains"
		_handles[i].position = Vector3(side * (width / 2.0 - wide / 2.0), 1.3, 0.14)
		((_handles[i].get_child(0) as CollisionShape3D).shape as BoxShape3D).size = Vector3(wide, 2.4, 0.2)


## The height of the room it hangs in.
func _ceiling() -> float:
	var hotel := Hotel.of(self)
	if hotel == null:
		return 3.6
	if _rooms.is_empty():
		_rooms = Building.read_json("res://data/floors/hotel.json").rooms
	var here := (hotel.get_parent() as Node3D).to_local(global_position + global_basis.z * 0.4)
	for room: Dictionary in _rooms:
		var rect: Array = room.rect
		if here.x > rect[0] and here.x < rect[2] and here.z > rect[1] and here.z < rect[3] \
				and absf(here.y - Building.lift("hotel", room.get("storey", 0))) < 1.0:
			return room.get("height", 3.6)
	return 3.6


## Cloth hanging in folds from x = 0 to `wide`, shared by curtains of one size.
static func _pleats(wide: float, tall: float, cloth: String) -> ArrayMesh:
	var key := "%.3f %.3f %s" % [wide, tall, cloth]
	if _meshes.has(key):
		return _meshes[key]
	var folds := roundi(wide / 0.15)
	var steps := folds * 6
	var front := PackedVector3Array()
	for i: int in steps + 1:
		var along := float(i) / steps
		var turn := along * folds * TAU
		front.append(Vector3(along * wide, 0, 0.052 * sin(turn) + 0.014 * sin(turn * 0.37 + 1.0)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(cloth))
	for face: float in [1.0, -1.0]:
		for i: int in steps + 1:
			var along := front[mini(i + 1, steps)] - front[maxi(i - 1, 0)]
			var normal := Vector3(-along.z, 0, along.x).normalized() * face
			for y: float in [0.0, tall]:
				tool.set_normal(normal)
				# Folds hang fuller at the hem than at the rail.
				var point := front[i]
				tool.add_vertex(Vector3(point.x, y, point.z * (1.0 if y == 0.0 else 0.7) + face * 0.002))
		var first := 0 if face > 0.0 else (steps + 1) * 2
		for i: int in steps:
			var a := first + i * 2
			for corner: int in ([0, 1, 2, 2, 1, 3] if face > 0.0 else [0, 2, 1, 2, 3, 1]):
				tool.add_index(a + corner)
	_meshes[key] = tool.commit()
	return _meshes[key]
