extends Prop
## A box for nickels. It goes to film.

const SAID: Array[String] = ["Thank you. It goes to film.", "Another frame.", "Somebody will be glad of it.", "The box is nearly heavy now."]

var given := 0

var _light: Label3D


func _ready() -> void:
	remember()
	_light = words("", 0.022, Vector3(0, 1.085, 0.0905), Color("2a1a10"), "typed")
	words("FOR FILM", 0.045, Vector3(0, 0.985, 0.0905), Color("2a1a10"), "deco")
	handle("Give a nickel", Vector3(0.28, 0.4, 0.24), Vector3(0, 1.05, 0.02), func(by: Player) -> void:
		give(by))
	_show()


func give(by: Player) -> void:
	if Hands.has(self, "nickel"):
		Hands.of(by).discard()
	given += 1
	sound("hotel_coin", Vector3(0, 1.1, 0), -8.0, randf_range(0.95, 1.05))
	Captions.say(self, SAID[mini(given - 1, SAID.size() - 1)])
	_show()


func _show() -> void:
	_light.text = "No. %04d" % (1928 + given)


func capture() -> Variant:
	return given


func restore(state: Variant) -> void:
	given = int(state)
	_show()
