extends Prop
## Five signed pins on a shelf.

const STEP := 0.28
const PINS: Array[Array] = [
	["Otto", "Signed by Otto. High game, 279, March 1968."],
	["Bea", "Signed by Bea of the Gutter Balls, 1964."],
	["Third Shift", "Signed by all four of the Third Shift, 1970."],
	["Sal", "Signed by Sal, from the bar upstairs."],
	["Gus", "Signed by Gus of the Gutter Balls, 1964."],
]


func _ready() -> void:
	var made := BowlingAssembly.new()
	var pin := BowlingAssembly.model("pins", "finished")
	var bounds := pin.get_aabb()
	for i: int in PINS.size():
		var at := Vector3((i - 2) * STEP, 0.03, 0.105)
		made.whole(pin, Transform3D(Basis.IDENTITY, at - Vector3(0, bounds.position.y, 0)))
		words(PINS[i][0], 0.034 if String(PINS[i][0]).length() < 8 else 0.021, at + Vector3(0, 0.118, bounds.end.z + 0.002), Color("1f2a52"), "hand")
		handle("Read the pin", Vector3(0.15, 0.39, 0.15), at + Vector3(0, 0.195, 0), func(_player: Player) -> void: Captions.say(self, PINS[i][1]))
	part(made.build(), Vector3.ZERO)
