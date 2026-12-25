extends Prop
## Folded towels, green stripe out. Take one, use it, throw it in the hamper.


const Pieces := preload("res://game/props/mall/pieces.gd")


func _ready() -> void:
	handle("Take a towel", Vector3(1.36, 1.2, 0.36), Vector3(0, 0.98, 0.02), func(player: Player) -> void:
		var held := towel()
		sound("rustle", Vector3(0, 1, 0.1), -10.0, 0.8)
		Hands.of(player).take(held))


func towel() -> Held:
	var held := Held.new(&"gym_towel", "Towel", Vector3(0.28, 0.07, 0.2))
	part(Pieces.of("gym_towels", "Green"), Vector3.ZERO, held)
	held.data["damp"] = false
	held.verb = "Dry off"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "rustle", Vector3(0, 1.3, 0), -8.0, 0.8)
		Captions.say(by, "This towel is damp. The hamper is by the lockers." if held.data.damp else "You are dry.")
		held.data.damp = true
		held.title = "Damp towel"
		Hands.of(by).describe()
	return held
