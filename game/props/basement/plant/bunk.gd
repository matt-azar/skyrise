class_name PlantBunk
extends Prop
## A double bunk. Lie down on the lower one and read what was scratched in the
## boards above.

const WRITING: Array[Array] = [
	["COUNT THE WHEELS", "NOT THE SHEEP", "1 2 3 4 5 6"],
	["4 WEEKS NIGHTS", "IIII IIII IIII IIII", "WHO TURNS IT OFF"],
	["DEAR ROSE", "IT IS NOT DARK HERE", "IT IS ONLY FAR"],
	["I SLEPT HERE", "SO DID IVY", "NOT THE SAME NIGHT"],
]

@export var writing := 0

var _station: PropStation
var _breath := 0.0


func _ready() -> void:
	var made := BowlingAssembly.new()
	for i: int in 9:
		made.box(Vector3(0.2, 0.012, 0.8), Vector3(-0.88 + i * 0.22, 1.29, 0), "#7a5a38 r0.8")
	for i: int in 3: # Read from below, with the head at -X.
		made.text(WRITING[writing][i], 0.075, Vector3(-0.32 + i * 0.13, 1.281, 0), "#2c1c10 r0.9", "typed", Vector3(90, 90, 0))
	part(made.build(), Vector3.ZERO)
	_station = station("Lie down", "[Esc]  Get up", Vector3(0.6, 0.3, 0.6), Vector3(-0.66, 0.72, 0.16), Vector3(-0.56, 0.78, 0), Vector3(-0.17, 1.28, 0))
	_station.field_of_view = 82.0
	var lying := Basis.looking_at(Vector3(0.45, 0.5, 0))
	_station.view.basis = lying
	_station.began.connect(func() -> void:
		_breath = 0.0
		sound("creak", Vector3(0, 0.6, 0), -12.0)
		set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	set_process(false)


func _process(delta: float) -> void:
	_breath += delta
	_station.view.position.y = 0.78 - _station.position.y + 0.006 * sin(_breath * 1.4)
	if _breath > 14.0 and _breath - delta <= 14.0:
		sound("plant_knock", Vector3(0, -2, 0), -12.0, 0.8)
		Captions.say(self, "Through the pillow, the wheels. One of them is out of step.")
