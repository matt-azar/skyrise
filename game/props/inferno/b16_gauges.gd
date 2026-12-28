extends Prop
## A board of brass gauges beside the elevator. Their needles tremble with the steam.

const TITLES: Array[String] = ["No. 1", "No. 2", "MAIN", "No. 3", "FEED", "No. 4", "No. 5", "RETURN", "DRAFT", "FEED"]
const AT: Array[Vector3] = [Vector3(-1.2, 2.45, 0.06), Vector3(-0.72, 1.72, 0.06), Vector3(0, 2.25, 0.06), Vector3(0.72, 1.72, 0.06), Vector3(1.2, 2.45, 0.06)]
const WIDE: Array[float] = [0.24, 0.2, 0.42, 0.2, 0.24]

@export var first := 0

var _dials: Array[PlantDial] = []
var _rest: Array[float] = []


func _ready() -> void:
	for i: int in AT.size():
		var most := 200 if i == 2 else 100
		_dials.append(PlantKit.dial(self, AT[i], WIDE[i], TITLES[(first + i) % TITLES.size()], [0, most / 4, most / 2, most * 3 / 4, most], Vector2(0.55, 0.75)))
		_rest.append(0.93 if i == 2 else 0.6 + 0.09 * ((first + i * 3) % 5))


func _process(delta: float) -> void:
	if not PlantKit.is_near(self, 16.0):
		return
	var beat := Time.get_ticks_msec() * 0.001
	for i: int in _dials.size():
		_dials[i].follow(_rest[i] + 0.03 * sin(beat * 0.4 + i * 2.1 + first), delta, 0.012)
