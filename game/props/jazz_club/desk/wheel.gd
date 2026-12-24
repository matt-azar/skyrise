class_name LullDeskWheel
extends Prop
## A wheel of chords. Turn it and it plays the one at the top, and the card under it says
## which notes fit. The A has tape over it.

const NAMES: Array[String] = ["C", "G", "D", "A", "E", "B", "G♭", "D♭", "A♭", "E♭", "B♭", "F"]
const ROOTS: Array[int] = [0, 7, 2, 9, 4, 11, 6, 1, 8, 3, 10, 5]
const PAINTS: Array[String] = ["#23325a r0.8", "#e6dabd r0.85", "#c98a72 r0.85"]
const RADIUS := 0.29

var at := 0

var _wheel: Node3D
var _card: Label3D
var _angle := 0.0
var _station: PropStation
var _down: Array[int] = []


func _ready() -> void:
	remember()
	_wheel = pivot(Vector3(0, 0.0, 0.024))
	for i: int in 12:
		var spoke := pivot(Vector3.ZERO, _wheel)
		spoke.rotation.z = -TAU * i / 12.0
		var outline := PackedVector2Array([Vector2(sin(-TAU / 24.0), cos(TAU / 24.0)) * 0.07])
		for j: int in 5:
			var turn := lerpf(-TAU / 24.0, TAU / 24.0, j / 4.0)
			outline.append(Vector2(sin(turn), cos(turn)) * RADIUS)
		outline.append(Vector2(sin(TAU / 24.0), cos(TAU / 24.0)) * 0.07)
		outline.reverse() # Counterclockwise, as Shapes.prism wants.
		part(Shapes.prism(outline, 0.006, Blocks.material(PAINTS[i % 3])), Vector3.ZERO, spoke)
		words(NAMES[i], 0.062, Vector3(0, 0.225, 0.004), Color("f3e4cc") if i % 3 == 0 else Color("23252e"), "deco", spoke)
		words(String(["", "♯", "♯♯", "♯♯♯", "♯4", "♯5", "♭6", "♭5", "♭4", "♭♭♭", "♭♭", "♭"][i]), 0.022, Vector3(0, 0.15, 0.004), Color("f3e4cc") if i % 3 == 0 else Color("23252e"), "serif", spoke)
		if i == 3:
			var tape := box(Vector3(0.13, 0.05, 0.002), Vector3(0, 0.228, 0.0045), "#e9dfb8 r0.95", spoke)
			tape.rotation.z = 0.12
			words("NO", 0.036, Vector3(0, 0.228, 0.007), Color("a8321f"), "hand", spoke).rotation.z = 0.12
	cylinder(0.075, 0.012, Vector3(0, 0, 0.002), "#c77a55 r0.3 m0.9", _wheel).rotation.x = PI / 2.0
	cylinder(0.02, 0.03, Vector3(0, 0, 0.01), "#141a2e r0.25", _wheel).rotation.x = PI / 2.0
	var pointer := part(Shapes.prism(PackedVector2Array([Vector2(0, -0.03), Vector2(0.026, 0.02), Vector2(-0.026, 0.02)]), 0.008, Blocks.material("#a8321f r0.4")), Vector3(0, 0.312, 0.034))
	pointer.name = "Pointer"
	_card = words("", 0.03, Vector3(0, -0.39, 0.0265), Color("33313a"), "typed")
	_station = station("Turn the chord wheel", "", Vector3(0.62, 0.62, 0.05), Vector3(0, 0, 0.03), Vector3(0, -0.06, 0.95), Vector3(0, -0.06, 0))
	_station.field_of_view = 55.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show)
	_station.finished.connect(_let_go)
	_show()


func capture() -> Variant:
	return at


func restore(state: Variant) -> void:
	at = posmod(int(state), 12)
	_angle = TAU * at / 12.0
	_wheel.rotation.z = _angle
	_show()


## The notes of the chord at the top, and the two that lean on it.
func notes() -> Array[int]:
	var root := ROOTS[at]
	return [root, (root + 4) % 12, (root + 7) % 12, (root + 10) % 12]


func turn_to(place: int, heard := true) -> void:
	at = posmod(place, 12)
	sound("jazz_desk_wheel", Vector3.ZERO, -10.0)
	_show()
	if heard:
		chord()


func chord() -> void:
	_let_go()
	var piano := Piano.near(self)
	if piano == null:
		return
	piano.stop_roll()
	var root := 41 + posmod(ROOTS[at] - 5, 12)
	for note: int in [root, root + 10, root + 16, root + 19]:
		piano.keys.press(note, 0.5)
		_down.append(note)
	if at == 3:
		Captions.say(self, "Somewhere, Cornelius Vane has stopped with his fork halfway.")
	get_tree().create_timer(1.6, false).timeout.connect(_let_go)


func _let_go() -> void:
	var piano := Piano.near(self) if is_inside_tree() else null
	if piano != null:
		for note: int in _down:
			piano.keys.release(note)
	_down.clear()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		turn_to(at + 1)
	elif event.is_action_pressed(&"left"):
		turn_to(at - 1)
	elif event.is_action_pressed(&"fire"):
		chord()
	elif event.is_action_pressed(&"extra"):
		_find()


## Turns to what the band is on now.
func _find() -> void:
	var band := LullBand.of(self)
	if band == null or not band.playing:
		Captions.say(self, "The band isn’t playing. Every chord fits.")
		return
	turn_to(ROOTS.find(int(band.chord_now().get("root", 0))), false)
	Captions.say(self, "That was the one. It has moved on.")


func _show() -> void:
	var fit: Array[String] = []
	for note: int in notes():
		fit.append(_name(note))
	var root := ROOTS[at]
	_card.text = "%s7   %s\nlean on  %s  %s" % [NAMES[at], "  ".join(fit), _name(root + 3), _name(root + 6)]
	if _station.in_use():
		_station.say_hint("[A] [D]  Turn   [Space]  Play it   [Q]  Find the band’s chord")


## Sharps for the sharp side of the wheel, flats for the other.
func _name(note: int) -> String:
	var name_ := LullDeskMusic.NAMES[posmod(note, 12)]
	if at >= 1 and at <= 5 and name_.length() > 1 and posmod(note - ROOTS[at], 12) == 4:
		return String({"D♭": "C♯", "E♭": "D♯", "G♭": "F♯", "A♭": "G♯", "B♭": "A♯"}[name_])
	return name_


func _process(delta: float) -> void:
	var goal := TAU * at / 12.0
	if absf(angle_difference(_angle, goal)) > 0.001:
		_angle += angle_difference(_angle, goal) * (1.0 - exp(-9.0 * delta))
		_wheel.rotation.z = _angle
