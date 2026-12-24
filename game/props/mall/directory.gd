extends Prop
## The mall's directory. A dot shows where you are, and a second dot is a little
## nearer each time somebody looks.

const FACE := Vector3(0, 1.45, 0.13)
const LEFT := -0.5
const LEVELS: Array[Array] = [
	["17", "Crater Nine, space golf   ·   Kindly Rewind, video\nElsewhere, travel   ·   The Permanent, hair\nMall management   ·   Santa (resting)"],
	["16", "Side Three, records   ·   Plug & Sons, electronics\nSay When, photos   ·   Marginalia, books   ·   Second Hand, clocks\nSit & Stay, pets   ·   The Empty Sleeve, magic"],
	["15", "Marlowe's, clothing   ·   The Other Shoe\nTumblewick's, toys   ·   Gumption, candy\nPerchance, beds"],
	["14", "Food court   ·   Fountain   ·   Party room\nRestroom (one)"],
]
const REMARKS: Array[String] = ["You are here.", "You are here. So is somebody else.", "The other dot has moved.", "The other dot is on this level now.", "The dots are touching."]

@export var storey := 1

var _looks := 0
var _dot: MeshInstance3D
var _other: MeshInstance3D


func _ready() -> void:
	remember()
	words("DIRECTORY", 0.085, FACE + Vector3(LEFT, 0.62, 0), Color("8fe8ff"), "round").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for i: int in LEVELS.size():
		var y := 0.42 - i * 0.27
		var here := i == 3 - storey
		words(LEVELS[i][0], 0.13, FACE + Vector3(LEFT + 0.09, y, 0), Color("ffa040") if here else Color("70d0f0"), "bold")
		var list := words(LEVELS[i][1], 0.034, FACE + Vector3(LEFT + 0.24, y, 0), Color("f4ead8"), "sign_light")
		list.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dot = ball(0.014, FACE + Vector3(LEFT - 0.03, 0.42 - (3 - storey) * 0.27, 0.004), "#ff5040 g2.5")
	_other = ball(0.014, FACE, "#58e0d8 g2")
	var stand := station("Read the directory", "", Vector3(1.2, 1.5, 0.1), Vector3(0, 1.45, 0.14), Vector3(0, 1.45, 1.12), Vector3(0, 1.45, 0))
	stand.finished.connect(func() -> void:
		_looks += 1
		_show())
	stand.began.connect(func() -> void:
		Captions.say(self, REMARKS[mini(_looks, REMARKS.size() - 1)]))
	_show()


func capture() -> Variant:
	return _looks


func restore(state: Variant) -> void:
	_looks = int(state)
	_show()


func _show() -> void:
	_other.visible = _looks > 0
	var from := FACE + Vector3(LEFT - 0.03, -0.62, 0.004)
	_other.position = from.lerp(_dot.position + Vector3(0, -0.028, 0), clampf((_looks - 1) / 3.0, 0.0, 1.0))
