class_name SuburbChimes
extends Prop
## Doorbell samples for sale. Each button rings the bell of a real house, out
## there, and one of them is for a house that isn't.

const NUMBERS: Array[String] = ["4", "6", "8", "10"]
const NAMES: Array[String] = ["WELCOME", "GRAND ARRIVAL", "TWO NOTES", "SOMEBODY"]
const PLACES: Array[Vector3] = [Vector3(4, 2, 1), Vector3(-11, 2, 8), Vector3(11, 2, 9), Vector3(1, 2, -11)]


func _ready() -> void:
	rounded(Vector3(0.9, 0.5, 0.03), 0.01, Vector3(0, 1.4, 0.015), "wood")
	words("CHOOSE YOUR CHIME", 0.045, Vector3(0, 1.585, 0.032), Color("#f3e6c4"), "serif_bold")
	for i: int in 4:
		var x := (i - 1.5) * 0.21
		rounded(Vector3(0.06, 0.12, 0.014), 0.005, Vector3(x, 1.42, 0.035), "brass")
		cylinder(0.016, 0.014, Vector3(x, 1.42, 0.045), "#fff2d8 r0.3").rotation.x = PI / 2.0
		words(NAMES[i], 0.018, Vector3(x, 1.31, 0.032), Color("#f3e6c4"), "sign_light")
		words("AS HEARD AT NO. " + NUMBERS[i], 0.013, Vector3(x, 1.285, 0.032), Color("#cdbb92"), "sign_light")
		handle("Ring %s" % NAMES[i].capitalize(), Vector3(0.16, 0.24, 0.08), Vector3(x, 1.39, 0.05), func(_player: Player) -> void: press(i)).name = "Chime%d" % i


func press(i: int) -> void:
	sound("switch", Vector3(0, 1.4, 0.1), -20.0, 1.4)
	var there := to_local((get_parent() as Node3D).to_global(PLACES[i]))
	sound("suburb_bell_" + NUMBERS[i], there, 2.0)
	SuburbTown.of(self).tell(&"doorbell", {"at": NUMBERS[i]})
