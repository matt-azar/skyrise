extends Prop
## Five pins from the end of something, each signed on the belly.

const STEP := 0.28
const PINS: Array[Array] = [
	["Otto", "279. One pin short of a free dinner."],
	["Bea", "The only spare the Gutter Balls ever framed."],
	["Third Shift", "Signed at six in the morning, all four of them."],
	["Sal", "He says he knocked it over with a tray."],
	["Ivy", "The ink comes off on your thumb. It is still wet."],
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
