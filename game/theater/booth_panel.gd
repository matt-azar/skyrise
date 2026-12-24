class_name BoothPanel
extends Prop
## Two brass switches on the wall: house lights and curtain.

const NAMES: Array[String] = ["Dim the house lights", "Put out the house lights", "Bring up the house lights"]

var _theater: Theater
var _house: Interactable
var _curtain: Interactable
var _knobs: Array[Node3D] = []


func _ready() -> void:
	for i: int in 2:
		var x := -0.14 if i == 0 else 0.14
		cylinder(0.05, 0.012, Vector3(x, 0, 0.02), "brass").rotation.x = PI / 2.0
		var knob := pivot(Vector3(x, 0, 0.03))
		cylinder(0.02, 0.04, Vector3(0, 0, 0.01), "plastic_black", knob).rotation.x = PI / 2.0
		box(Vector3(0.012, 0.055, 0.016), Vector3(0, 0.02, 0.034), "plastic_black", knob)
		_knobs.append(knob)
		words(["HOUSE", "CURTAIN"][i], 0.026, Vector3(x, -0.09, 0.016), Color(0.16, 0.1, 0.05), "deco")
	_house = handle("", Vector3(0.18, 0.24, 0.1), Vector3(-0.14, 0, 0.04), func(_by: Player) -> void:
		_theater.set_house(_theater.house + 1)
		sound("switch", Vector3.ZERO, -8.0))
	_curtain = handle("", Vector3(0.18, 0.24, 0.1), Vector3(0.14, 0, 0.04), func(_by: Player) -> void:
		_theater.set_curtains(not _theater.curtains_open)
		sound("switch", Vector3.ZERO, -8.0))
	Blocks.light_from_probes(self)
	FloorManager.when_complete(_setup)


func _setup() -> void:
	_theater = Theater.of(self)
	if _theater != null:
		_theater.changed.connect(_update)
		_update()


func _update() -> void:
	_house.prompt = NAMES[_theater.house]
	_curtain.prompt = "Close the curtain" if _theater.curtains_open else "Open the curtain"
	_knobs[0].rotation.z = deg_to_rad([-60, 0, 60][_theater.house])
	_knobs[1].rotation.z = deg_to_rad(-50 if _theater.curtains_open else 50)
