class_name Mutoscope
extends Prop
## A coin-operated peep show from before there were cinemas: a wheel of picture
## cards, a lamp, and a crank. Its iron body comes from the prop's boxes.

@export var reel := "supper"
@export var title := "The Supper That Served Itself"

const EYES := Vector3(0, 1.46, 0.2)
const TILT := deg_to_rad(-24)

var _station: MutoscopeStation
var _crank: Node3D


func _ready() -> void:
	remember()
	_station = MutoscopeStation.new()
	_station.name = "Viewer"
	_station.reel = reel
	_station.position = EYES
	_station.rotation.x = TILT
	add_child(_station)
	var hood := pivot(EYES)
	hood.rotation.x = TILT
	rounded(Vector3(0.29, 0.27, 0.32), 0.03, Vector3(0, 0, -0.142), "#33090c r0.4 m0.4", hood)
	rounded(Vector3(0.26, 0.2, 0.02), 0.009, Vector3(0, 0, 0.022), "brass", hood)
	rounded(Vector3(0.19, 0.075, 0.02), 0.009, Vector3(0, 0.012, 0.028), "plastic_black", hood)
	_crank = pivot(Vector3(0.21, 1.04, 0))
	cylinder(0.016, 0.05, Vector3(0.02, 0, 0), "brass", _crank).rotation.z = PI / 2.0
	rounded(Vector3(0.014, 0.17, 0.026), 0.006, Vector3(0.045, 0.07, 0), "brass", _crank)
	cylinder(0.017, 0.085, Vector3(0.095, 0.145, 0), "walnut", _crank).rotation.z = PI / 2.0
	_station.cranked.connect(func(angle: float) -> void: _crank.rotation.x = angle)
	# The card on the front, painted by whoever ran the hall.
	box(Vector3(0.25, 0.26, 0.012), Vector3(0, 0.45, 0.133), "#d8c79c r0.85")
	var said := words(title.to_upper(), 0.03, Vector3(0, 0.47, 0.142), Color(0.33, 0.05, 0.05), "deco")
	said.width = 0.23 / said.pixel_size
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words("TURN THE HANDLE", 0.017, Vector3(0, 0.355, 0.142), Color(0.16, 0.1, 0.05), "deco")
	Blocks.light_from_probes(self)


func capture() -> float:
	return _station.place()


func restore(state: float) -> void:
	_station.go_to(state)
