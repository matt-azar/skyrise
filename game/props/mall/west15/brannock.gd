extends Prop
## The device that measures feet. The bars stop where the foot is, whether or
## not there is one.

const TOP := 0.47
const HEEL := 0.14
## Foot, its length and width, and what to make of it.
const FEET: Array[Array] = [
	["Left", 9.5, 2, "Exactly average. The device sounds disappointed."],
	["Right", 9.5, 2, "The same as the left. This almost never happens."],
	["Other", 9.5, 3, "It settled on this one without being asked."],
]
const WIDTHS: Array[String] = ["A", "B", "C", "D", "E", "EE"]
const FACT := &"mall_w15.other_foot"

## Which foot is being measured: an index into FEET.
var foot := 0
var length := 13.0
var width := 5.0

var _station: PropStation
var _toe: Node3D
var _side: Node3D
var _label: Label3D
var _reading: Label3D
var _touching := [false, false]
var _slid := 0.0


func _ready() -> void:
	_toe = pivot(Vector3(0, TOP, 0))
	box(Vector3(0.17, 0.018, 0.012), Vector3(0, 0.02, 0), "chrome", _toe)
	box(Vector3(0.03, 0.012, 0.05), Vector3(0, 0.02, -0.03), "#1d1f24 r0.4", _toe)
	_side = pivot(Vector3(0, TOP, -0.02))
	box(Vector3(0.012, 0.022, 0.12), Vector3(0, 0.02, 0), "chrome", _side)
	box(Vector3(0.03, 0.014, 0.03), Vector3(0.02, 0.02, 0), "#1d1f24 r0.4", _side)
	_label = words("", 0.02, Vector3(0, TOP + 0.013, HEEL + 0.042), Color("f0b040"), "sign")
	_label.rotation.x = -PI / 2.0
	_reading = words("", 0.028, Vector3(0, TOP + 0.013, -0.208), Color("f4ead8"), "sign")
	_reading.rotation.x = -PI / 2.0
	_station = station("Measure your feet", "", Vector3(0.36, 0.3, 0.5), Vector3(0, TOP + 0.06, 0.02), Vector3(0, 1.16, 0.34), Vector3(0, TOP, -0.03))
	_station.field_of_view = 40.0
	_station.pressed.connect(_pressed)
	_station.began.connect(_reset)
	_place()


func is_measured() -> bool:
	return _touching[0] and _touching[1]


func _reset() -> void:
	length = 13.0
	width = 5.0
	_touching = [false, false]
	_place()
	_station.say_hint("%s foot      [W] [S]  Toe bar      [A] [D]  Width bar%s" % [FEET[foot][0], ""])


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var push := _station.stick()
	if push == Vector2.ZERO:
		return
	var before := Vector2(length, width)
	length = clampf(length - push.y * delta * 4.5, float(FEET[foot][1]), 14.0)
	width = clampf(width + push.x * delta * 3.0, float(FEET[foot][2]), 5.0)
	var touches := [length <= float(FEET[foot][1]), width <= float(FEET[foot][2])]
	for i: int in 2:
		if touches[i] and not _touching[i]:
			sound("mall_w15_touch", Vector3(0, TOP, 0), -4.0, 1.0 - 0.2 * i)
			Captions.say(self, "The bar stops against something." if not is_measured() and not _touching[1 - i] else "It fits.")
	_touching = touches
	_slid += before.distance_to(Vector2(length, width))
	if _slid > 0.55:
		_slid = 0.0
		sound("museum_tick", Vector3(0, TOP, 0), -20.0, 1.4)
	_place()
	_station.say_hint("%s foot      %s" % [FEET[foot][0], "[Space]  Take the reading" if is_measured() else "[W] [S]  Toe bar      [A] [D]  Width bar"])


func _pressed(event: InputEvent) -> void:
	if not event.is_action_pressed(&"fire") or not _station.is_held():
		return
	if not is_measured():
		Captions.say(self, "Slide both bars in until they touch.")
		return
	Captions.say(self, "%s: %s. %s" % [FEET[foot][0], _size(), FEET[foot][3]], 6.0)
	sound("mall_w15_slide", Vector3(0, TOP, 0), -8.0)
	if foot == FEET.size() - 1:
		Facts.put(FACT)
	foot = (foot + 1) % FEET.size()
	_reset()


func _size() -> String:
	var whole := floori(length)
	return "%d%s %s" % [whole, " 1/2" if length - whole >= 0.5 else "", WIDTHS[roundi(width)]]


func _place() -> void:
	_toe.position.z = HEEL - 0.02 - length * 0.0232
	_side.position.x = 0.035 + width * 0.009
	_label.text = String(FEET[foot][0]).to_upper()
	_reading.text = _size()
