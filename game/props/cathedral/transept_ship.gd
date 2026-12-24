class_name CathedralTranseptShip
extends Prop
## A votive ship on its cord. A pull on the tassel sets it sailing over the chairs. The
## origin is on the floor under it.

@export var model := "tall_ship"
@export var height := 2.55
@export var ceiling := 4.3
@export var scale_up := 1.0
@export var saying := ""

var _ship: Node3D
var _tassel: Node3D
var _time := 0.0
var _swing := 0.0


func _ready() -> void:
	_ship = pivot(Vector3(0, ceiling, 0))
	var mesh := part(CathedralTransept.model("ships", model), Vector3(0, height - ceiling, 0), _ship)
	mesh.scale = Vector3.ONE * scale_up
	mesh.visibility_range_end = 26.0
	var top := height - ceiling + mesh.mesh.get_aabb().end.y * scale_up
	var long := mesh.mesh.get_aabb().size.x * scale_up * 0.33
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * long, height - ceiling + 0.18 * scale_up, 0), Vector3(0, top + 0.16, 0)], 0.0028, "#8f7f5c r1", _ship).visibility_range_end = 12.0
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
	if not saying.is_empty():
		Captions.say(self, saying, 4.0)


func _process(delta: float) -> void:
	_time += delta
	_swing *= exp(-delta * 0.16)
	_ship.rotation = Vector3(0.035 * sin(_time * 2.1), 0.28 * sin(_time * 0.63), 0.075 * sin(_time * 2.35)) * _swing
	if _swing < 0.02:
		_ship.rotation = Vector3.ZERO
		_time = 0.0
		set_process(false)
