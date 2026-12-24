extends Prop
## The cigarette girl's tray, which holds only sweets.

const KINDS: Array[Array] = [
	["Violet drops", "Soap, and then flowers, and then, somehow, 1928."], ["Chocolate bar", "Dark, and a little salt."],
	["Peppermints", "Cold all the way up."], ["Clove gum", "It tastes like a dentist who can dance."],
]

var taken := 0


func _ready() -> void:
	remember()
	part(LullHallPrint.sheet("candy", Vector2(0.075, 0.075)), Vector3(0.21, 0.842, 0.0)).rotation.x = -PI / 2.0
	handle("Take something sweet", Vector3(0.54, 0.09, 0.34), Vector3(0, 0.83, 0), _take)


func capture() -> Variant:
	return taken


func restore(state: Variant) -> void:
	taken = int(state)


func _take(player: Player) -> void:
	var kind := KINDS[taken % KINDS.size()]
	taken += 1
	var held := Held.new(&"sweet", kind[0], Vector3(0.08, 0.03, 0.06))
	Blocks.add_mesh(held, "Pack", Blocks.rounded_mesh(Vector3(0.09, 0.022, 0.05), 0.004, ["#7a5a90 r0.5", "#4a2c22 r0.5", "#e6dabd r0.6", "#d9694f r0.5"][taken % 4]), Vector3(0, 0.011, 0))
	Blocks.add_mesh(held, "Band", Blocks.box_mesh(Vector3(0.03, 0.0225, 0.0505), "#e6dabd r0.6"), Vector3(0, 0.0115, 0))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.4, 0)), Vector3(0.16, -0.17, -0.36))
	held.verb = "Try one"
	held.data = {"left": 4}
	held.on_use = func(by: Player) -> void:
		held.data.left = int(held.data.left) - 1
		Sounds.play(by.camera, "crunch", Vector3(0, -0.1, -0.2), -16.0, 1.2)
		Captions.say(by, kind[1] if int(held.data.left) == 3 else ["The last one.", "One more.", "Another."][int(held.data.left)], 3.5)
		if int(held.data.left) <= 0:
			Hands.of(by).discard()
	Hands.of(player).take(held)
	sound("freight_shelf_take", Vector3(0, 0.8, 0), -12.0, 1.3)
	Captions.say(self, "A coin's worth. Nobody to give the coin to.", 2.5)
