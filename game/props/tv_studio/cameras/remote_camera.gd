class_name RemoteCamera
extends Prop
## Camera 4, on the catwalk rail. It sweeps the studio by itself, very slowly,
## until somebody asks it to stay.

const SWEEP := deg_to_rad(38.0)
const PERIOD := 48.0
const HEIGHT := 1.355

@export var source := "cam4"
@export var home_pitch := -21.0
@export var fov := 52.0

var holding := false

var _time := 0.0
var _pan: Node3D
var _head: Node3D
var _button: Interactable


func _ready() -> void:
	remember()
	_pan = pivot(Vector3(0, HEIGHT, 0))
	TvParts.add(self, "tv_remote_yoke", _pan)
	_head = pivot(Vector3.ZERO, _pan)
	_head.rotation.x = deg_to_rad(home_pitch)
	TvParts.add(self, "tv_remote_head", _head)
	for side: float in [-1.0, 1.0]:
		var plate := words("4", 0.05, Vector3(0.0695 * side, 0.044, 0.05), Color("#14213d"), "bold", _head)
		plate.rotation.y = side * PI / 2.0
	TvTally.make(self, StringName(source), 0.009, Vector3(0, 0.084, 0.10), _head)
	var mount := pivot(Vector3(0, 0, -0.27), _head)
	mount.name = "Mount"
	TvNet.of(self).add_camera(StringName(source), "Camera 4", mount, fov, true)
	_button = handle("", Vector3(0.22, 0.75, 0.3), Vector3(0, 1.1, 0.02), func(_player: Player) -> void:
		holding = not holding
		sound("switch", Vector3(0, 0.85, 0.08), -10.0)
		_describe())
	_describe()
	_pose()


func capture() -> Variant:
	return {"holding": holding, "time": _time}


func restore(state: Variant) -> void:
	holding = bool((state as Dictionary).get("holding", false))
	_time = float((state as Dictionary).get("time", 0.0))
	_describe()
	_pose()


func _describe() -> void:
	_button.prompt = "Let camera 4 sweep" if holding else "Hold camera 4 still"


func _process(delta: float) -> void:
	if not holding:
		_time = fmod(_time + delta, PERIOD)
		_pose()


## Eases at the ends of the sweep and waits there a moment.
func _pose() -> void:
	_pan.rotation.y = clampf(sin(_time * TAU / PERIOD) * 1.12, -1.0, 1.0) * SWEEP
