extends Prop
## A drinking fountain. The bowl is a model in the prop's data; `spout` is where the
## water comes from.

const BUTTON := Vector3(0.09, -0.105, 0.172)

@export var spout := Vector3(-0.09, 0.8, 0.2)

var _water: MeshInstance3D
var _button: Node3D
var _hiss: AudioStreamPlayer3D
var _left := 0.0


func _ready() -> void:
	set_process(false)
	var path: Array[Vector3] = []
	for i: int in 9:
		var t := i / 8.0
		path.append(spout + Vector3(t * 0.17, t * (1.0 - t) * 0.34 - t * 0.035, 0))
	_water = tube(path, 0.0055, "#d6ecf0 r0.04 a0.6")
	_water.visible = false
	_button = pivot(spout + BUTTON)
	part(SchoolKit.shape("walls/small", "Button"), Vector3.ZERO, _button)
	handle("Drink", Vector3(0.36, 0.26, 0.34), spout + Vector3(0.09, 0, 0), func(_player: Player) -> void: run())


func run() -> void:
	_left = 2.6
	_water.visible = true
	_button.position.z = spout.z + BUTTON.z - 0.007
	sound("school_fountain_button", spout, -10.0)
	if _hiss == null:
		_hiss = loop("loop_school_fountain", spout, -12.0, 10.0)
	_hiss.play()
	set_process(true)
	fact("school_fountain")


func _process(delta: float) -> void:
	_left -= delta
	_water.scale.y = 1.0
	if _left <= 0.0:
		set_process(false)
		_water.visible = false
		_hiss.stop()
		_button.position.z = spout.z + BUTTON.z
