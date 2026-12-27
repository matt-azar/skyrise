class_name CathedralTranseptShip
extends Prop
## A votive ship on its cord. A pull on the tassel sets it sailing over the chairs. The
## origin is on the floor under it.

@export var model := "great" ## The folder art/models/cathedral_transept_ship_<model>.
@export var height := 2.55 ## Of its keel.
@export var ceiling := 4.3
@export var scale_up := 1.0

var _ship: Node3D
var _tassel: Node3D
var _time := 0.0
var _swing := 0.0


func _ready() -> void:
	_ship = pivot(Vector3(0, ceiling, 0))
	var hull := (load("res://art/models/cathedral_transept_ship_%s/cathedral_transept_ship_%s.gltf" % [model, model]) as PackedScene).instantiate() as Node3D
	hull.position.y = height - ceiling
	hull.scale = Vector3.ONE * scale_up
	_ship.add_child(hull)
	var room := AABB()
	for node: Node in hull.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mesh.visibility_range_end = 26.0
		room = room.merge(mesh.transform * mesh.get_aabb())
	var top := height - ceiling + room.end.y * scale_up
	var long := room.size.z * scale_up * 0.3
	for side: float in [-1.0, 1.0]:
		tube([Vector3(0, height - ceiling + room.end.y * scale_up * 0.24, side * long), Vector3(0, top + 0.16, 0)], 0.0028, "#8f7f5c r1", _ship).visibility_range_end = 12.0
	tube([Vector3(0, top + 0.16, 0), Vector3.ZERO], 0.0038, "#8f7f5c r1", _ship).visibility_range_end = 18.0
	_tassel = pivot(Vector3(0, height - ceiling + 0.02, 0), _ship)
	var low := 1.72 - height
	tube([Vector3.ZERO, Vector3(0, low, 0)], 0.003, "#8f7f5c r1", _tassel)
	lathe([Vector2(0, -0.11), Vector2(0.016, -0.11), Vector2(0.011, -0.035), Vector2(0.015, -0.02), Vector2(0.01, 0), Vector2(0, 0.004)], Vector3(0, low, 0), "cathedral_transept_blue", _tassel)
	handle("Set the ship sailing", Vector3(0.12, 0.34, 0.12), Vector3(0, 1.72, 0), func(_player: Player) -> void: push())
	set_process(false)


func push() -> void:
	_swing = minf(_swing + 0.6, 1.0)
	sound("cathedral_transept_creak", Vector3(0, height, 0), -4.0, 1.15 if scale_up < 1.0 else 1.0)
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	_swing *= exp(-delta * 0.16)
	_ship.rotation = Vector3(0.035 * sin(_time * 2.1), 0.28 * sin(_time * 0.63), 0.075 * sin(_time * 2.35)) * _swing
	if _swing < 0.02:
		_ship.rotation = Vector3.ZERO
		_time = 0.0
		set_process(false)
