extends Prop
## The mall's directory. A dot shows which level it stands on.

const FACE := Vector3(0, 1.45, 0.13)
const LEFT := -0.5
const LEVELS: Array[Array] = [
	["17", "Crater Nine, space golf   ·   Kindly Rewind, video\nElsewhere, travel   ·   The Permanent, hair\nMall management   ·   Santa"],
	["16", "Side Three, records   ·   Plug & Sons, electronics\nSay When, photos   ·   Marginalia, books   ·   Second Hand, clocks\nSit & Stay, pets   ·   The Empty Sleeve, magic"],
	["15", "Marlowe's, clothing   ·   The Other Shoe\nTumblewick's, toys   ·   Gumption, candy\nPerchance, beds"],
	["14", "Food court   ·   Fountain   ·   Party room\nRestroom"],
]

@export var storey := 1


func _ready() -> void:
	words("DIRECTORY", 0.085, FACE + Vector3(LEFT, 0.62, 0), Color("8fe8ff"), "round").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for i: int in LEVELS.size():
		var y := 0.42 - i * 0.27
		var here := i == 3 - storey
		words(LEVELS[i][0], 0.13, FACE + Vector3(LEFT + 0.09, y, 0), Color("ffa040") if here else Color("70d0f0"), "bold")
		var list := words(LEVELS[i][1], 0.034, FACE + Vector3(LEFT + 0.24, y, 0), Color("f4ead8"), "sign_light")
		list.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ball(0.014, FACE + Vector3(LEFT - 0.03, 0.42 - (3 - storey) * 0.27, 0.004), "#ff5040 g2.5")
	station("Read the directory", "", Vector3(1.2, 1.5, 0.1), Vector3(0, 1.45, 0.14), Vector3(0, 1.45, 1.12), Vector3(0, 1.45, 0))
