extends HospitalChildrenProp
## A wooden train on an oval of track. Wound up, it goes round and stops at the station,
## more or less. The origin is the middle of the table top it runs on.

const BEND := 0.36 # Radius of the ends.
const STRAIGHT := 0.44 # Length of each side.
const SPACING := 0.128
const LAP := TAU * BEND + 2.0 * STRAIGHT
const FULL_SPEED := 0.42

var spring := 0.0 # Seconds left.
var gone := STRAIGHT * 0.5 # Meters along the track.

var _cars: Array[Node3D] = []
var _speed := 0.0
var _click := 0.0


func _ready() -> void:
	var track := pivot(Vector3.ZERO)
	var sleepers := 46
	for i: int in sleepers:
		var at := _place(LAP * i / sleepers)
		var one := box(Vector3(0.075, 0.004, 0.016), at.origin + Vector3(0, 0.002, 0), "#a7682f r0.7", track)
		one.basis = at.basis
	for side: float in [-1.0, 1.0]:
		var line: Array[Vector3] = []
		for i: int in 49:
			line.append(_place(LAP * i / 48.0) * Vector3(side * 0.022, 0.006, 0))
		tube(line, 0.003, "#b9bcbc r0.3 m0.8", track)
	_fuse(track)
	for id: String in ["engine", "car_0", "car_1", "car_2"]:
		var car := pivot(Vector3.ZERO)
		model("train", car, [id])
		_cars.append(car)
	handle("Wind the train", Vector3(0.3, 0.2, 0.2), _place(gone).origin + Vector3(0, 0.08, 0), func(_by: Player) -> void: wind())
	_show()
	set_process(false)


func wind() -> void:
	sound(P + "ratchet", _cars[0].position, -8.0, 1.1)
	sound(P + "whistle", _cars[0].position, -8.0)
	spring = 24.0
	set_process(true)


func _process(delta: float) -> void:
	spring = maxf(spring - delta, 0.0)
	var to_go := fposmod(STRAIGHT * 0.5 - gone, LAP)
	var wanted := FULL_SPEED if spring > 0.0 else clampf(to_go * 0.8, 0.03, FULL_SPEED)
	if spring <= 0.0 and to_go < 0.02:
		sound(P + "tock", _cars[0].position, -10.0)
		set_process(false)
		return
	_speed = move_toward(_speed, wanted, delta * 0.3)
	gone = fposmod(gone + _speed * delta, LAP)
	_click += _speed * delta
	if _click > 0.13:
		_click = 0.0
		if away() < 9.0:
			sound(P + "rail", _cars[0].position, -20.0, randf_range(0.94, 1.06))
	_show()


func _show() -> void:
	for i: int in _cars.size():
		var at := _place(gone - SPACING * i)
		_cars[i].transform = Transform3D(at.basis, at.origin + Vector3(0, 0.008, 0))


## A place along the track, looking along it.
func _place(along: float) -> Transform3D:
	along = fposmod(along, LAP)
	var half := PI * BEND
	if along < STRAIGHT:
		return Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(along - STRAIGHT / 2.0, 0, BEND))
	along -= STRAIGHT
	if along < half:
		var angle := along / BEND
		return Transform3D(Basis(Vector3.UP, PI / 2.0 + angle), Vector3(STRAIGHT / 2.0 + sin(angle) * BEND, 0, cos(angle) * BEND))
	along -= half
	if along < STRAIGHT:
		return Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(STRAIGHT / 2.0 - along, 0, -BEND))
	var back := (along - STRAIGHT) / BEND
	return Transform3D(Basis(Vector3.UP, -PI / 2.0 + back), Vector3(-STRAIGHT / 2.0 - sin(back) * BEND, 0, -cos(back) * BEND))


func _fuse(root: Node3D) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in root.get_children():
		var one := node as MeshInstance3D
		var paint := one.mesh.surface_get_material(0)
		if not tools.has(paint):
			tools[paint] = SurfaceTool.new()
			tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[paint].set_material(paint)
		tools[paint].append_from(Shapes.loose(one.mesh), 0, one.transform)
		one.free()
	var whole := ArrayMesh.new()
	for paint: Material in tools:
		tools[paint].commit(whole)
	part(whole, Vector3.ZERO, root)
