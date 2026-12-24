class_name MobyCabinMedicine
extends Prop
## The medicine chest: twelve numbered bottles and a book that says which is for
## what. The captain is the doctor, and goes by the numbers. The chest is the
## prop's boxes, with its bottles standing at SHELF.

const SHELF := 0.905
const COLUMNS := 6
## What ails the patient, the bottles that cure it, and what happens.
const CASES: Array[Array] = [
	["You have cold feet.", [6], "Ginger. Warmth goes as far as the ankles and reports back."],
	["You sat through a long sermon.", [10], "Smelling salts. You are awake, and sorry for it."],
	["You have an itch for things remote.", [9], "Sulfur. The itch is still there. Now it smells."],
	["You have the hypos.", [4, 7], "Four and seven. It comes to the same as eleven. You feel a great deal better about hats."],
	["You have wind, within.", [4], "Peppermint. All quiet below."],
	["You answered back.", [12], "Castor oil. You won't again."],
]
const WRONG: Array[String] = ["That one is for something you don't have. Now you have it.", "It tastes of the number. Look in the book.", "No better. A little taller."]

var chosen := 1
var case := 0

var _station: PropStation
var _bottles: Array[Node3D] = []
var _given: Array[int] = []
var _mistakes := 0


func _ready() -> void:
	remember()
	for i: int in COLUMNS * 2:
		var bottle := pivot(_spot(i))
		part(HotelParts.shared("moby_bottle %d" % (i % 4 if i != 10 else 9), _bottle.bind(i % 4 if i != 10 else 9)), Vector3.ZERO, bottle)
		var label := words(str(i + 1), 0.021, Vector3(0, 0.045, 0.0321), Color("2a1f18"), "serif_bold", bottle)
		label.visibility_range_end = 4.0
		_bottles.append(bottle)
	_station = station("Open the medicine chest", "", Vector3(0.66, 0.3, 0.36), Vector3(0, SHELF + 0.1, 0), Vector3(0, SHELF + 0.36, 0.52), Vector3(0, SHELF + 0.06, 0))
	_station.field_of_view = 52.0
	_station.began.connect(func() -> void:
		sound("moby_cabin_lid", Vector3(0, SHELF, 0), -8.0)
		_given.clear()
		_choose(chosen)
		_ask())
	_station.finished.connect(func() -> void:
		sound("moby_cabin_lid", Vector3(0, SHELF, 0), -10.0, 0.9)
		_choose(chosen))
	_station.pressed.connect(_press)
	_choose(1)
	MobyCabinKit.only_near(self)


func _spot(index: int) -> Vector3:
	return Vector3((index % COLUMNS - (COLUMNS - 1) / 2.0) * 0.088, SHELF + (0.05 if index < COLUMNS else 0.0), -0.075 if index < COLUMNS else 0.055)


static func _bottle(kind: int) -> Array:
	var glass: String = {0: "#3a2a16 r0.12", 1: "#2c4034 r0.12", 2: "#6d7b74 r0.12", 3: "#223346 r0.12", 9: "#a7b0a8 r0.1 a0.45"}[kind]
	return [HotelParts.lathe([Vector2(0, 0), Vector2(0.027, 0.001), Vector2(0.029, 0.01), Vector2(0.029, 0.075), Vector2(0.024, 0.09), Vector2(0.012, 0.1), Vector2(0.011, 0.118), Vector2(0.016, 0.121), Vector2(0.015, 0.127), Vector2(0, 0.127)], 0, 0, 0, glass),
		HotelParts.cylinder(0.019, 0.02, 0, 0.12, 0, "#8a6a42 r0.95"), HotelParts.box(0.036, 0.034, 0.014, 0, 0.027, 0.0245, "#ddd0ac r0.9 g0.06", 0.006)]


func _ask() -> void:
	Captions.say(self, CASES[case][0] + (" There is a book." if case == 0 else ""), 6.0)
	_station.say_hint("%s      [A] [D] [W] [S]  Choose a bottle      [Space]  Take a dose      [Esc]  Close the chest" % CASES[case][0])


func _press(event: InputEvent) -> void:
	for move: Array in [[&"right", 1], [&"left", -1], [&"back", COLUMNS], [&"forward", -COLUMNS]]:
		if event.is_action_pressed(move[0]):
			_choose(posmod(chosen - 1 + int(move[1]), COLUMNS * 2) + 1)
			sound("moby_cabin_cork", _spot(chosen - 1), -24.0, 1.7)
			return
	if event.is_action_pressed(&"fire"):
		dose()


func _choose(number: int) -> void:
	chosen = number
	for i: int in _bottles.size():
		var up := i + 1 == chosen and _station.in_use()
		create_tween().tween_property(_bottles[i], "position", _spot(i) + (Vector3(0, 0.05, 0.03) if up else Vector3.ZERO), 0.15)


func dose() -> void:
	if chosen == 11:
		sound("moby_cabin_cork", _spot(10), -8.0)
		Captions.say(self, "Number eleven is empty. It has been empty since the second day out.")
		return
	sound("moby_cabin_cork", _spot(chosen - 1), -8.0)
	sound("moby_cabin_drops", _spot(chosen - 1), -12.0)
	var wanted: Array = CASES[case][1]
	if chosen in wanted and chosen not in _given:
		_given.append(chosen)
		if _given.size() < wanted.size():
			Captions.say(self, "That is part of it.")
			return
		sound("moby_cabin_sip", Vector3(0, SHELF + 0.3, 0.4), -10.0)
		Captions.say(self, CASES[case][2], 5.0)
		case = (case + 1) % CASES.size()
		_given.clear()
		_station.say_hint("%s      [A] [D] [W] [S]  Choose a bottle      [Space]  Take a dose      [Esc]  Close the chest" % CASES[case][0])
		return
	sound("moby_cabin_sip", Vector3(0, SHELF + 0.3, 0.4), -10.0)
	_given.clear()
	Captions.say(self, WRONG[_mistakes % WRONG.size()])
	_mistakes += 1


func capture() -> Variant:
	return case


func restore(state: Variant) -> void:
	case = posmod(int(state), CASES.size())
