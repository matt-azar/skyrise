extends Prop
## A stand of umbrellas left in the cloakroom.


const UMBRELLA := "res://art/models/basement_umbrella_green/basement_umbrella_green.gltf"


func _ready() -> void:
	handle("Take an umbrella", Vector3(0.28, 0.6, 0.28), Vector3(0, 0.75, 0), _take)


func _take(player: Player) -> void:
	if Hands.has(self, "umbrella"):
		Hands.of(player).discard()
		sound("click", Vector3(0, 0.6, 0), -10.0, 0.7)
		return
	var held := Held.new(&"umbrella", "Umbrella", Vector3(0.07, 0.07, 0.85))
	MadeModel.add(held, UMBRELLA, "basement_umbrella_green", Vector3(-0.045, 0, 0), Vector3(0, 90, 0), 0.9)
	held.verb = "Open"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.3, 0)), Vector3(0.24, -0.3, -0.5))
	held.on_use = func(by: Player) -> void: Captions.say(by, "There is no room to open it here.")
	Hands.of(player).take(held)
