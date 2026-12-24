extends Prop
## Folded towels, green stripe out. Take one, use it, throw it in the hamper.


func _ready() -> void:
	handle("Take a towel", Vector3(1.36, 1.2, 0.36), Vector3(0, 0.98, 0.02), func(player: Player) -> void:
		var held := towel()
		sound("rustle", Vector3(0, 1, 0.1), -10.0, 0.8)
		Hands.of(player).take(held))


func towel() -> Held:
	var held := Held.new(&"gym_towel", "Towel", Vector3(0.28, 0.07, 0.2))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.28, 0.032, 0.2), 0.015, Vector3(0, 0.017, 0), "#f1ece0 r0.95")
	made.rounded(Vector3(0.275, 0.032, 0.195), 0.015, Vector3(0, 0.048, 0), "#f1ece0 r0.95")
	made.box(Vector3(0.05, 0.068, 0.202), Vector3(0.06, 0.033, 0), "#3f8f5f r0.95")
	part(made.build(), Vector3.ZERO, held)
	held.data["damp"] = false
	held.verb = "Dry off"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "rustle", Vector3(0, 1.3, 0), -8.0, 0.8)
		Captions.say(by, "Already damp. The hamper is by the lockers." if held.data.damp else "Warm from the shelf.")
		held.data.damp = true
		held.title = "Damp towel"
		Hands.of(by).describe()
	return held
