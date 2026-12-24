class_name MoonRoverBoard
extends Prop
## Theo Lamb's chalked times for the Stillwater 500, with the visitor's below, and the
## box that calls the rover back.

const TIMES: Array[Array] = [["Theo", 78.4, ""], ["Theo again", 81.9, "one wheel off"], ["Peg", 96.2, "sang the whole way"], ["Ed", 104.0, "listening to a bearing"],
	["Sam", 127.5, "waved"], ["The Commander", 166.0, "obeyed the limit"], ["Iris", 431.8, "stopped for rocks"]]
const THEO_LEAP := 31.0
const CHALK := Color("ebe7d8")
const ORANGE := Color("eda265")

var _yours: Label3D
var _leaps: Label3D
var _button: Interactable
var _lamp: StandardMaterial3D
var _rover: MoonRover
var _course: MoonRoverCourse


func _ready() -> void:
	const FACE := 0.028
	words("THE STILLWATER 500", 0.115, Vector3(0, 1.965, FACE), CHALK, "hand")
	words("once round the flags, start to start", 0.056, Vector3(0, 1.88, FACE), ORANGE, "hand")
	for i: int in TIMES.size():
		var y := 1.79 - i * 0.089
		_line(-0.88, y, String(TIMES[i][0]), CHALK, HORIZONTAL_ALIGNMENT_LEFT)
		_line(0.12, y, _clock(TIMES[i][1]), CHALK, HORIZONTAL_ALIGNMENT_RIGHT)
		_line(0.20, y, String(TIMES[i][2]), ORANGE, HORIZONTAL_ALIGNMENT_LEFT, 0.066)
	box(Vector3(1.76, 0.006, 0.002), Vector3(0, 1.185, 0.026), "#b9b7aa r1")
	_yours = _line(-0.88, 1.12, "", CHALK, HORIZONTAL_ALIGNMENT_LEFT)
	_leaps = _line(-0.88, 1.01, "", ORANGE, HORIZONTAL_ALIGNMENT_LEFT, 0.074)
	words("BUTTERCUP", 0.036, Vector3(1.45, 1.285, 0.083), Color("1f2726"), "sign")
	words("COME BACK", 0.034, Vector3(1.45, 1.22, 0.088), Color("e9e6da"), "sign")
	cylinder(0.05, 0.03, Vector3(1.45, 1.07, 0.09), "#d2571e r0.5").rotation.x = PI / 2.0
	_lamp = StandardMaterial3D.new()
	_lamp.albedo_color = Color("3b2a1c")
	_lamp.emission = Color("ff9a3a")
	ball(0.018, Vector3(1.55, 1.0, 0.083), "#3b2a1c r0.4").material_override = _lamp
	_button = handle("Call the rover back", Vector3(0.36, 0.42, 0.2), Vector3(1.45, 1.12, 0.06), _on_called)
	MoonBase.outdoors(self)
	_show()
	FloorManager.when_complete(_start)


func _start() -> void:
	if not is_inside_tree():
		return
	_rover = get_parent().get_node_or_null(^"RoverBuggy") as MoonRover
	_course = get_parent().get_node_or_null(^"RoverCourse") as MoonRoverCourse
	if _rover != null:
		_rover.leapt.connect(func(_far: float) -> void: _show())
	if _course != null:
		_course.finished.connect(func(_seconds: float, _is_best: bool) -> void: _show())
	_show()


func _line(x: float, y: float, text: String, color: Color, side: HorizontalAlignment, height := 0.088) -> Label3D:
	var made := words(text, height, Vector3(x, y, 0.028), color, "hand")
	made.horizontal_alignment = side
	return made


static func _clock(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds / 60.0), fmod(seconds, 60.0)]


## What the board makes of a time.
static func beaten_by(seconds: float) -> String:
	if seconds < float(TIMES[0][1]):
		return "Theo will want to see that again."
	for i: int in TIMES.size():
		if seconds < float(TIMES[i][1]):
			return "%s was slower." % TIMES[i][0]
	return "Everybody was faster, but nobody saw."


func _show() -> void:
	if _course == null or _course.best <= 0.0:
		_yours.text = "You              - : - -"
	else:
		_yours.text = "You              %s    %d round%s" % [_clock(_course.best), _course.laps, "" if _course.laps == 1 else "s"]
	var words_now := "Longest leap:  Theo %d m" % roundi(THEO_LEAP)
	if _rover != null and _rover.leaps > 0:
		words_now += "   You %.1f m, of %d" % [_rover.longest, _rover.leaps]
	_leaps.text = words_now


func _on_called(_who: Player) -> void:
	sound("click", Vector3(1.45, 1.1, 0.1))
	if _rover == null:
		return
	if _rover.is_home():
		Captions.say(self, "She is right there.")
		return
	_rover.call_back()
	Captions.say(self, "The lamp blinks. Somewhere out there, so does she.")
	_blink()


func _blink() -> void:
	_lamp.emission_enabled = true
	while is_inside_tree() and _rover.is_coming_back():
		_lamp.emission_energy_multiplier = 3.0 if _lamp.emission_energy_multiplier < 1.0 else 0.2
		await get_tree().create_timer(0.4).timeout
	_lamp.emission_enabled = false
