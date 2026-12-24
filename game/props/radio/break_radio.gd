extends Prop
## A small set on the counter with one knob. It is tuned to Halflight, and runs
## a little ahead of it.

const AHEAD := 1.4
const STEPS := 4
const LOUDNESS: Array[float] = [-80.0, -20.0, -13.0, -7.0]

var volume := 0

var _copy: RadioCopy
var _hiss: AudioStreamPlayer3D
var _knob: Node3D
var _dial: StandardMaterial3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_copy = RadioCopy.new()
	Sounds.set_up()
	_copy.bus = Sounds.ROOM_BUS
	_copy.unit_size = 2.0
	_copy.max_distance = 9.0
	_copy.position = Vector3(-0.05, 0.1, 0.07)
	add_child(_copy)
	_hiss = loop("loop_radio_static", _copy.position, -30.0, 6.0)
	_knob = pivot(Vector3(0.105, 0.06, 0.062))
	cylinder(0.021, 0.02, Vector3.ZERO, "#c9a55a r0.3 m0.8", _knob).rotation.x = PI / 2.0
	box(Vector3(0.003, 0.014, 0.003), Vector3(0, 0.01, 0.011), "#2a1c14 r0.5", _knob)
	_dial = Blocks.paint("#e0a050 r0.4").duplicate() as StandardMaterial3D
	_dial.emission_enabled = true
	_dial.emission = Color("ffa040")
	var glass := box(Vector3(0.06, 0.05, 0.002), Vector3(0.105, 0.13, 0.062), "#e0a050 r0.4")
	(glass.mesh as BoxMesh).material = _dial
	_handle = handle("", Vector3(0.32, 0.22, 0.16), Vector3(0, 0.11, 0), func(_player: Player) -> void:
		volume = (volume + 1) % STEPS
		sound("click", _knob.position, -12.0, 1.3)
		_show())
	_show()


func capture() -> Variant:
	return volume


func restore(state: Variant) -> void:
	volume = int(state)
	_show()


func _process(_delta: float) -> void:
	if volume == 0:
		return
	var air := RadioAir.on(self)
	_copy.follow(air, -AHEAD)
	_hiss.volume_db = LOUDNESS[volume] - (2.0 if air == null or not air.carrier else 16.0)


func _show() -> void:
	_handle.prompt = ["Switch on the radio", "Turn it up", "Turn it up", "Switch off the radio"][volume]
	create_tween().tween_property(_knob, "rotation:z", 2.2 - volume * 1.45, 0.12)
	_dial.emission_energy_multiplier = 0.0 if volume == 0 else 1.6
	_copy.volume_db = LOUDNESS[volume]
	_hiss.playing = volume > 0
	if volume == 0:
		_copy.stop()
	set_process(volume > 0)
