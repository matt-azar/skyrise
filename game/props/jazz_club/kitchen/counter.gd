class_name LullKitchenCounter
extends Prop
## Where a plate is put together, beside the range: warm plates, cups, butter, pepper and a
## place to work on one.

const TOP := 0.9
const STACK := Vector3(-0.52, TOP, -0.02)

var spot: LullKitchenSpot


func _ready() -> void:
	remember()
	spot = LullKitchenSpot.add_to(self, Vector3(-0.12, TOP, 0.14))
	spot.empty_words = "Room for a plate"
	part(PenthouseLarder.cached("lull_warm_plates", func() -> Mesh:
		var parts: Array = []
		for i: int in 14:
			parts.append([PenthouseLarder.turned([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.132, 0.018), Vector2(0.134, 0.021), Vector2(0.08, 0.008), Vector2(0, 0.008)], LullKitchenFood.CHINA, 18), Vector3(0.0015 * sin(i * 2.0), i * 0.0115, 0.0015 * cos(i * 2.0))])
			parts.append([PenthouseLarder.turned([Vector2(0.1305, 0.0174), Vector2(0.1348, 0.0193), Vector2(0.1305, 0.0214)], "#1c2a5a r0.2", 18), Vector3(0.0015 * sin(i * 2.0), i * 0.0115, 0.0015 * cos(i * 2.0))])
		return PenthouseLarder.gather(parts)), STACK)
	LullKitchenFood.crest(self, 0.07, STACK + Vector3(0, 0.1585, 0))
	handle("Take a warm plate", Vector3(0.28, 0.2, 0.28), STACK + Vector3.UP * 0.1, func(player: Player) -> void:
		var hands := Hands.of(player)
		if hands.item is LullKitchenPlate:
			if (hands.item as LullKitchenPlate).is_bare():
				hands.discard()
				sound("jazz_kitchen_plate", STACK, -12.0, 0.9)
			else:
				Captions.say(self, "One at a time. They’re heavier than they look.")
			return
		if hands.item != null and hands.item.data.has("food"): # Straight onto it.
			var plate := LullKitchenPlate.new()
			plate.add(hands.item.data.food as Dictionary)
			hands.discard()
			hands.take(plate)
		else:
			hands.take(LullKitchenPlate.new())
		sound("jazz_kitchen_plate", STACK, -10.0))
	_add_dressing("butter", "Add butter", Vector3(0.2, TOP, 0.2), _butter_dish)
	_add_dressing("pepper", "Grind some pepper", Vector3(0.34, TOP, 0.2), _pepper_mill)
	for i: int in 5: # Cups on hooks under the shelf.
		var at := Vector3(-0.1 + i * 0.13, 1.335, -0.16)
		tube([at + Vector3(0, 0.055, 0), at + Vector3(0, 0.02, 0), at + Vector3(0, 0.008, 0.012), at + Vector3(0, 0.016, 0.022)], 0.0022, "#b8924e r0.32 m0.9")
		var cup := part(PenthouseLarder.cached("cup", PenthouseLarder.cup_mesh), at + Vector3(0.0, -0.045, 0.012))
		cup.rotation = Vector3(0.0, PI / 2.0, PI / 2.0)
	handle("Take a cup", Vector3(0.66, 0.13, 0.12), Vector3(0.16, 1.32, -0.14), func(player: Player) -> void:
		sound("jazz_kitchen_plate", Vector3(0.1, 1.3, -0.1), -14.0, 1.4)
		Hands.of(player).take(PenthouseLarder.cup()))
	Blocks.light_from_probes(self)


func _add_dressing(what: String, prompt: String, at: Vector3, maker: Callable) -> void:
	part(PenthouseLarder.cached("lull_" + what, maker), at)
	handle(prompt, Vector3(0.12, 0.16, 0.13), at + Vector3.UP * 0.07, func(_player: Player) -> void:
		var plate := Hands.carried(self) as LullKitchenPlate
		if plate == null:
			plate = spot.plate
		if plate == null:
			Captions.say(self, "It wants a plate first.")
			return
		var words_ := plate.dress(what)
		sound("jazz_kitchen_mill" if what == "pepper" else "jazz_kitchen_fork", at, -18.0, 1.6 if what == "pepper" else 1.0)
		Captions.say(self, words_ if not words_.is_empty() else "It slides, and starts to melt." if what == "butter" else "Three turns."))


static func _butter_dish() -> Mesh:
	return PenthouseLarder.gather([[PenthouseLarder.slab(Vector3(0.11, 0.012, 0.1), 0.004, LullKitchenFood.CHINA), Vector3(0, 0.006, 0)], [PenthouseLarder.slab(Vector3(0.07, 0.045, 0.05), 0.005, "#f2d870 r0.4"), Vector3(0, 0.034, -0.01)],
		[PenthouseLarder.slab(Vector3(0.012, 0.003, 0.075), 0.001, LullKitchenFood.NICKEL), PenthouseLarder.tilted(Vector3(0.2, 0.5, 0), Vector3(0.03, 0.06, 0.0))], [PenthouseLarder.slab(Vector3(0.012, 0.01, 0.06), 0.003, "#3a2418 r0.5"), PenthouseLarder.tilted(Vector3(0.2, 0.5, 0), Vector3(0.062, 0.047, 0.06))]])


static func _pepper_mill() -> Mesh:
	return PenthouseLarder.gather([[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.027, 0.01), Vector2(0.016, 0.04), Vector2(0.021, 0.07), Vector2(0.015, 0.09), Vector2(0.024, 0.1), Vector2(0.024, 0.115), Vector2(0.012, 0.13), Vector2(0, 0.134)], "#4a2a1a r0.35", 20), Vector3.ZERO], [PenthouseLarder.orb(Vector3.ONE * 0.016, "#b8924e r0.32 m0.9", 10), Vector3(0, 0.139, 0)]])


func capture() -> Variant:
	return spot.state()


func restore(state: Variant) -> void:
	spot.set_state(state as Dictionary)
