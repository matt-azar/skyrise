extends HauntedProp
## The potting bench. Its watering can wakes the plants here.

const SEEDS: Array[Array] = [["Forget-me-nots", "They come up in the shape of your initials."], ["Snapdragons", "Best kept apart."], ["Mourning glory", "Opens at dusk. It has been dusk for a while."], ["Sweet peas", "The good kind of quiet."]]


func _ready() -> void:
	var stood := pivot(Vector3(0.48, 0.873, 0.3))
	stood.rotation.y = 1.9
	_draw_can(stood)
	handle("Take the watering can", Vector3(0.26, 0.3, 0.42), Vector3(0.48, 1.0, 0.33), func(player: Player) -> void:
		var can := HotelFood.held("watering_can", "Watering can", Vector3(0.22, 0.22, 0.4), Vector3(0.2, -0.38, -0.62))
		_draw_can(can)
		can.rotation.y = PI
		can.data = {"water": 0.0}
		can.verb = "Tip it"
		can.on_use = func(_by: Player) -> void:
			Captions.say(self, "It is empty. There is a rain barrel by the window." if float(can.data.water) < 0.1 else "It is full. Water something with it.")
		Hands.of(player).take(can)
		Captions.say(self, "Empty. Fill it at the rain barrel, or the kitchen tap."))
	for i: int in 4:
		var at := Vector3(-0.32 + 0.12 * i, 1.395, 0.09)
		var packet := box(Vector3(0.085, 0.115, 0.006), at + Vector3(0, 0.057, 0), "#d8ceb0 r1")
		packet.rotation.x = -0.12
		var bloom := ball(0.02, at + Vector3(0, 0.075, 0.006), ["#5a78b0 r0.8", "#c05a30 r0.8", "#5a3a78 r0.8", "#c890a8 r0.8"][i])
		bloom.scale.z = 0.2
		box(Vector3(0.07, 0.018, 0.001), at + Vector3(0, 0.03, 0.007), "#5a1f34 r1")
		handle("Look at the seeds", Vector3(0.11, 0.14, 0.06), at + Vector3(0, 0.06, 0), func(_by: Player) -> void:
			sound("rustle", at, -16.0)
			Captions.say(self, "%s. %s" % SEEDS[i]))
	handle("Dig in the soil", Vector3(0.44, 0.16, 0.26), Vector3(-0.14, 0.93, 0.33), func(_by: Player) -> void:
		sound("greenhouse_dig", Vector3(-0.1, 0.9, 0.3), -12.0)
		Captions.say(self, ["A bulb. It is asleep. You tuck it in again.", "A penny, 1911.", "A worm, who nods.", "Somebody's thimble."].pick_random()))


static func _draw_can(root: Node3D) -> void:
	HotelFood.model(root, "watering_can_metal_01")
