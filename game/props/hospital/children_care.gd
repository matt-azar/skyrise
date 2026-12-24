class_name HospitalChildrenCare
extends Node3D
## One treatment on the toys' table. Its origin is where the patient sits. The table
## passes on the mouse and the keys, and calls `tick` while somebody works there.

signal finished

const P := HospitalChildrenProp.P
const EYE := Vector3(0, 0.7, 0.86) # About where the camera is.
const AIM_DEPTH := 0.1

var toy: HospitalChildrenToy
var table: HospitalChildrenClinic
var is_done := false
## Where the hand is, on an upright plane in front of the patient.
var aim := Vector3(0, 0.15, AIM_DEPTH)

var _skin: Array[TriangleMesh] = []
var _skinned: Array[MeshInstance3D] = []


## Sets out what is needed. The patient is at the origin, not yet mended.
func begin() -> void:
	pass


func hint() -> String:
	return ""


## The hand moved: a ray from the eyes.
func aimed(_from: Vector3, _way: Vector3) -> void:
	pass


## A click or the use key. `by_hand` is true for the mouse.
func press(_down: bool, _by_hand: bool) -> void:
	pass


## A or D, a step to the left (-1) or right (1).
func step(_way: int) -> void:
	pass


func tick(_delta: float) -> void:
	pass


# --- What the table calls

func point(from: Vector3, way: Vector3) -> void:
	aim = from + way * ((AIM_DEPTH - from.z) / minf(way.z, -0.05))
	aimed(from, way)


## Moves the hand without a mouse.
func slide(stick: Vector2, delta: float) -> void:
	if stick != Vector2.ZERO:
		aim = (aim + Vector3(stick.x, -stick.y, 0) * delta * 0.35).clamp(Vector3(-0.45, 0.0, AIM_DEPTH), Vector3(0.45, 0.55, AIM_DEPTH))
		aimed(EYE, (aim - EYE).normalized())


# --- For the treatments

func finish(line := "") -> void:
	if is_done:
		return
	is_done = true
	if not line.is_empty():
		say(line)
	finished.emit()


func say(line: String) -> void:
	Captions.say(self, line)


func sound(id: String, at := Vector3(0, 0.15, 0), volume_db := 0.0, pitch := 1.0) -> void:
	Sounds.play(self, id, at, volume_db, pitch)


func renew_hint() -> void:
	table.renew_hint()


func part(mesh: Mesh, at := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	return table.part(mesh, at, parent)


## Lays a bar one meter long between two points, for thread and tubing.
func stretch(bar: Node3D, from: Vector3, to: Vector3) -> void:
	var along := to - from
	var long := maxf(along.length(), 0.0005)
	var up := along / long
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	bar.transform = Transform3D(Basis(side, up * long, side.cross(up)), (from + to) / 2.0)


func bar(radius: float, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(Blocks.cylinder_mesh(Vector3(radius * 2.0, 1.0, radius * 2.0), material), Vector3.ZERO, parent)


## The first place on the patient a ray from the eyes meets: {"position", "normal"}, or empty.
func touch(from: Vector3, way: Vector3) -> Dictionary:
	if _skin.is_empty():
		for one: MeshInstance3D in toy.parts.values():
			_skin.append(one.mesh.generate_triangle_mesh())
			_skinned.append(one)
	var best := {}
	for i: int in _skin.size():
		var into := (toy.transform * _skinned[i].transform).affine_inverse()
		var hit := _skin[i].intersect_ray(into * from, (into.basis * way).normalized())
		if hit.is_empty():
			continue
		var at: Vector3 = into.affine_inverse() * (hit.position as Vector3)
		if best.is_empty() or from.distance_to(at) < from.distance_to(best.position):
			best = {"position": at, "normal": (into.basis.inverse() * (hit.normal as Vector3)).normalized()}
	return best
