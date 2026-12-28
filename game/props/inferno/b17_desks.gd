class_name InfernoB17Desks
extends Prop
## A row of the desks of B17, all alike: a lamp with a chain that works, six drawers and a chair that can be sat on.
## The same letter lies on each of them, and in each drawer. One desk is different.

const THINGS := "res://art/models/inferno_b17/things.glb"
const TOP := 0.7615
const LAMP := Vector3(0.52, TOP, -0.12)
const DRAWER_X := 0.60
const DRAWER_Y: Array[float] = [0.095, 0.294, 0.500]
const DRAWER_Z := 0.372
const OUT := 0.36
const CHAIR := Vector3(0, 0, 0.74)
const GONE := Transform3D(Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001), Vector3(0, -0.5, 0)) ## Out of sight.

@export var spots: Array = [] ## [x, z, yaw] of each desk, from the prop.
@export var odd := -1 ## Which of them somebody used.

var _places: Array[Transform3D] = []
var _open: Array[float] = [] ## How far each drawer is out, 0 to 1: desk * 6 + drawer.
var _wanted: Array[bool] = []
var _lit: Array[bool] = []
var _rows: Dictionary[MultiMesh, MultiMeshInstance3D] = {}
var _drawers: MultiMesh
var _lamps: MultiMesh
var _dark: MultiMesh
var _grips: Array[Interactable] = []
var _chains: Array[Interactable] = []


func _ready() -> void:
	remember()
	set_process(false)
	var parts := InfernoParts.of(THINGS)
	for spot: Array in spots:
		_places.append(Transform3D(Basis(Vector3.UP, deg_to_rad(float(spot[2]))), Vector3(float(spot[0]), 0, float(spot[1]))))
	var count := _places.size()
	_row(parts.desk, count, func(i: int) -> Transform3D: return _places[i])
	_row(parts.chair, count, func(i: int) -> Transform3D: return _places[i] * chair_at(i))
	_row(parts.set, count, func(i: int) -> Transform3D: return GONE if i == odd else _places[i])
	if odd >= 0:
		part(parts.set_odd, Vector3.ZERO).transform = _places[odd]
	_lamps = _row(parts.lamp, count, func(_i: int) -> Transform3D: return GONE)
	_dark = _row(parts.lamp_off, count, func(_i: int) -> Transform3D: return GONE)
	_drawers = _row(parts.drawer, count * 6, func(_i: int) -> Transform3D: return GONE)
	for i: int in count:
		_solid(Vector3(1.72, 0.76, 0.80), _places[i] * Transform3D(Basis.IDENTITY, Vector3(0, 0.38, -0.02)))
		var chair := _places[i] * chair_at(i)
		_solid(Vector3(0.5, 0.46, 0.46), chair * Transform3D(Basis.IDENTITY, Vector3(0, 0.23, 0)))
		_solid(Vector3(0.48, 0.55, 0.08), chair * Transform3D(Basis.IDENTITY, Vector3(0, 0.74, -0.24)))
		var seat := Seat.new()
		seat.size = Vector3(0.5, 0.95, 0.5)
		seat.transform = chair * Transform3D(Basis.IDENTITY, Vector3(0, 0.505, 0))
		add_child(seat)
		var stand := pivot(Vector3.ZERO)
		stand.transform = _places[i]
		for side: int in 2:
			_grips.append(handle("Open the drawer", Vector3(0.42, 0.62, 0.07), Vector3(-DRAWER_X + side * DRAWER_X * 2.0, 0.40, 0.38), func(who: Player) -> void: _use(i, side, who), stand))
		_chains.append(handle("Pull the chain", Vector3(0.32, 0.30, 0.24), LAMP + Vector3(0, 0.26, 0.05), func(_who: Player) -> void: pull(i), stand))
		_lit.append(i != odd)
		_show_lamp(i)
	_open.resize(count * 6)
	_open.fill(0.0)
	_wanted.resize(count * 6)
	_wanted.fill(false)
	if odd >= 0:
		_wanted[odd * 6 + 5] = true
	_settle()


## The chair of the desk that was used is pushed back and turned.
func chair_at(i: int) -> Transform3D:
	if i == odd:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(218.0)), CHAIR + Vector3(-0.22, 0, 0.42))
	return Transform3D(Basis(Vector3.UP, PI), CHAIR)


func _row(mesh: Mesh, count: int, place: Callable) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = count
	for i: int in count:
		many.set_instance_transform(i, place.call(i))
	var box_ := AABB(_places[0].origin, Vector3.ZERO)
	for at: Transform3D in _places:
		box_ = box_.expand(at.origin)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.custom_aabb = box_.grow(1.4)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	_rows[many] = node
	return many


func _solid(size: Vector3, at: Transform3D) -> void:
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size
	shape.shape = form
	shape.transform = at
	add_child(shape)


func _use(i: int, side: int, who: Player) -> void: # The drawer that is looked at.
	var from := (global_transform * _places[i]).affine_inverse() * who.camera.global_position
	var way := (global_transform * _places[i]).basis.inverse() * -who.camera.global_basis.z
	var y := from.y + way.y * (DRAWER_Z - from.z) / (way.z if absf(way.z) > 0.01 else -0.01)
	slide(i, side * 3 + (0 if y < DRAWER_Y[1] else 1 if y < DRAWER_Y[2] else 2))


## Pulls a drawer out or pushes it in. Drawers count from below, those on the left first.
func slide(i: int, drawer: int) -> void:
	var one := i * 6 + drawer
	_wanted[one] = not _wanted[one]
	sound("office80_drawer_open" if _wanted[one] else "office80_drawer_close", _places[i] * Vector3(0, 0.4, 0.4), -8.0, randf_range(0.92, 1.0))
	set_process(true)


func is_out(i: int, drawer: int) -> bool:
	return _wanted[i * 6 + drawer]


func pull(i: int) -> void:
	_lit[i] = not _lit[i]
	sound("office80_pull_chain", _places[i] * LAMP, -10.0)
	_show_lamp(i)


func _show_lamp(i: int) -> void:
	var at := _places[i] * Transform3D(Basis.IDENTITY, LAMP)
	_lamps.set_instance_transform(i, at if _lit[i] else GONE)
	_dark.set_instance_transform(i, GONE if _lit[i] else at)
	_rows[_dark].visible = _lit.has(false)


func _process(delta: float) -> void:
	var moving := false
	for one: int in _open.size():
		var goal := 1.0 if _wanted[one] else 0.0
		if _open[one] != goal:
			_open[one] = move_toward(_open[one], goal, delta / 0.5)
			_place(one)
			moving = true
	if not moving:
		set_process(false)


func _place(one: int) -> void:
	var drawer := one % 6
	var out := smoothstep(0.0, 1.0, _open[one]) * OUT
	_drawers.set_instance_transform(one, _places[one / 6] * Transform3D(Basis.IDENTITY, Vector3(DRAWER_X * (1.0 if drawer > 2 else -1.0), DRAWER_Y[drawer % 3], DRAWER_Z + out)))


func _settle() -> void:
	for one: int in _open.size():
		_open[one] = 1.0 if _wanted[one] else 0.0
		_place(one)


func capture() -> Variant:
	return {"drawers": _wanted.duplicate(), "lamps": _lit.duplicate()}


func restore(state: Variant) -> void:
	var drawers: Array = (state as Dictionary).get("drawers", [])
	var lamps: Array = (state as Dictionary).get("lamps", [])
	for one: int in mini(drawers.size(), _wanted.size()):
		_wanted[one] = bool(drawers[one])
	for i: int in mini(lamps.size(), _lit.size()):
		_lit[i] = bool(lamps[i])
		_show_lamp(i)
	_settle()
