class_name RomeCaesarCipher
extends Prop
## Caesar's cipher wheel, on his desk, with whatever slips of paper the player has found.
## The outer ring is the cipher and the inner one the words. Turning the wheel reads the slip
## on the wax, letter for letter. Each slip says where the next one is, and the last what opens the strongbox.

const PLAIN: Array[String] = [
	"THE DOG AT THE DOOR IS SITTING ON THE NEXT ONE",
	"THE LITTLE GODS IN THE KITCHEN ARE MINDING IT",
	"THE GUEST WHO IS ILL HAS IT UNDER HIS PLATE",
	"LOOK WHERE IT RAINS INDOORS",
	"THE BOX OPENS FOR WHAT THE OX LACKS",
]
const SHIFTS: Array[int] = [3, 8, 15, 1, 13]
const HINTS: Array[String] = [
	"Caesar used three. He told everybody.",
	"In the corner: “’tis strucken eight.”",
	"In the corner, a date: the Ides.",
	"In the corner: “One. My nephew's idea.”",
	"In the corner: half the alphabet, crossed out.",
]
const SOLVED: Array[String] = [
	"Three. It was the best-kept secret in Gaul, because nobody there could read.",
	"Eight. There is a hiding place in the kitchen, then.",
	"Fifteen. Whoever wrote this has been in the dining room.",
	"One. His nephew will go far.",
	"Thirteen. The strongbox is in the atrium. It takes five letters.",
]
const RADIUS := 0.185

## How far the inner wheel is turned.
var shift := 0
var solved: Array[bool] = [false, false, false, false, false]
var slip := 0

var _station: PropStation
var _inner: Node3D
var _cipher: Label3D
var _words: Label3D
var _corner: Label3D
var _turning: Tween
var _shown := 0.0


func _ready() -> void:
	_station = station("Turn the cipher wheel", "", Vector3(0.62, 0.5, 0.56), Vector3(0, 0.98, -0.04), Vector3(0, 1.53, 0.4), Vector3(0, 0.89, -0.09))
	_station.field_of_view = 58.0
	_station.pressed.connect(_press)
	_station.began.connect(_start)
	var base := pivot(Vector3(0, 0.836, 0.1))
	base.rotation.x = deg_to_rad(-74)
	var disc := cylinder(RADIUS + 0.05, 0.02, Vector3.ZERO, "#3b271a r0.7", base)
	disc.rotation.x = PI / 2.0
	var outer := cylinder(RADIUS + 0.042, 0.006, Vector3(0, 0, 0.012), "#e2d3ab r0.8", base)
	outer.rotation.x = PI / 2.0
	_inner = pivot(Vector3(0, 0, 0.016), base)
	var inside := cylinder(RADIUS - 0.004, 0.008, Vector3.ZERO, "#8a5a2c r0.5", _inner)
	inside.rotation.x = PI / 2.0
	var hub := cylinder(0.05, 0.012, Vector3(0, 0, 0.004), "#7a5a30 r0.42 m0.85", _inner)
	hub.rotation.x = PI / 2.0
	for i: int in 26:
		var a := TAU * i / 26.0
		var letter := String.chr(65 + i)
		var fixed := words(letter, 0.031, Vector3(sin(a) * (RADIUS + 0.019), cos(a) * (RADIUS + 0.019), 0.0165), Color("5b2119"), "serif_bold", base)
		fixed.rotation.z = -a
		fixed.visibility_range_end = 5.0
		var turned := words(letter, 0.031, Vector3(sin(a) * (RADIUS - 0.026), cos(a) * (RADIUS - 0.026), 0.0055), Color("f4e4bc"), "serif_bold", _inner)
		turned.rotation.z = -a
		turned.visibility_range_end = 5.0
	var easel := pivot(Vector3(0, 0.98, -0.19))
	easel.rotation.x = deg_to_rad(-24)
	rounded(Vector3(0.66, 0.36, 0.022), 0.006, Vector3.ZERO, "#6b4a2f r0.75", easel)
	box(Vector3(0.6, 0.13, 0.004), Vector3(0, 0.085, 0.0115), "#e2d3ab r0.9", easel)
	box(Vector3(0.6, 0.145, 0.004), Vector3(0, -0.075, 0.0115), "#1f1a16 r0.5", easel)
	_cipher = _line(Vector3(0, 0.095, 0.0145), Color("2a211b"), easel)
	_words = _line(Vector3(0, -0.075, 0.0145), Color("f0dfb0"), easel)
	_corner = words("", 0.018, Vector3(0, 0.032, 0.0145), Color("25356b"), "hand", easel)
	remember()
	var rome := Rome.of(self)
	if rome != null:
		rome.restored.connect(_refresh)
	_refresh()


func _line(at: Vector3, color: Color, parent: Node3D) -> Label3D:
	var label := words("", 0.026, at, color, "typed", parent)
	label.width = 1420.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	return label


static func shifted(text: String, by: int) -> String:
	var made := ""
	for i: int in text.length():
		var code := text.unicode_at(i)
		made += String.chr(65 + posmod(code - 65 + by, 26)) if code >= 65 and code <= 90 else text[i]
	return made


## Which slips are on the desk: the first, and any that have been found.
func found() -> Array[int]:
	var slips: Dictionary = RomeCaesarHouse.memory(self).get("slips", {})
	var made: Array[int] = [0]
	for i: int in range(1, PLAIN.size()):
		if slips.has(str(i)):
			made.append(i)
	return made


func _start() -> void:
	var here := found()
	for i: int in here:
		if not solved[i]:
			slip = i
			break
	_refresh()
	_describe()
	Captions.say(self, HINTS[slip], 4.0)


func _describe() -> void:
	var many := found().size() > 1
	_station.say_hint("[A] [D]  Turn the wheel" + ("      [W] [S]  Another slip" if many else "") + "      [Esc]  Leave")


func _press(event: InputEvent) -> void:
	var turn := int(event.is_action_pressed(&"right", true)) - int(event.is_action_pressed(&"left", true))
	var other := int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward"))
	if turn != 0:
		shift = posmod(shift + turn, 26)
		sound("rome_caesar_click", Vector3(0, 0.85, 0.1), -10.0, randf_range(0.96, 1.04))
		_refresh()
		_check()
	elif other != 0:
		var here := found()
		slip = here[posmod(here.find(slip) + other, here.size())]
		sound("page", Vector3(0, 0.9, 0), -12.0)
		_refresh()
		Captions.say(self, SOLVED[slip] if solved[slip] else HINTS[slip], 4.0)


func _check() -> void:
	if shift != SHIFTS[slip] or solved[slip]:
		return
	solved[slip] = true
	sound("rome_caesar_shine", Vector3(0, 0.9, 0), -8.0)
	Captions.say(self, SOLVED[slip], 5.0)
	if not solved.has(false):
		fact("rome_ciphers_read")


func _refresh() -> void:
	var secret := shifted(PLAIN[slip], SHIFTS[slip])
	_cipher.text = secret
	_words.text = shifted(secret, -shift)
	_words.modulate = Color("ffd98a") if shift == SHIFTS[slip] else Color("b0a27c")
	_corner.text = ["iii", "viii", "Id.", "i", "A-M / N-Z"][slip]
	# The plain letter comes to stand under its cipher letter.
	var to := -TAU * shift / 26.0
	if _turning != null:
		_turning.kill()
	while to - _shown > PI:
		to -= TAU
	while to - _shown < -PI:
		to += TAU
	if not is_inside_tree() or not _station.in_use():
		_turn(to)
		return
	_turning = create_tween().set_trans(Tween.TRANS_SINE)
	_turning.tween_method(_turn, _shown, to, 0.12)


func _turn(to: float) -> void:
	_shown = to
	_inner.rotation.z = to


func capture() -> Dictionary:
	return {"shift": shift, "solved": solved, "slip": slip}


func restore(state: Dictionary) -> void:
	shift = posmod(int(state.get("shift", 0)), 26)
	slip = clampi(int(state.get("slip", 0)), 0, 4)
	var old: Array = state.get("solved", solved)
	for i: int in 5:
		solved[i] = bool(old[i])
	_refresh()
