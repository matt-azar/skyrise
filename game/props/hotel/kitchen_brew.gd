extends Prop
## The brass coffee urn and, beside it, the teapot. Hold a cup under the tap.
## The teapot needs boiling water from the kettle first.

const TAP := Vector3(-0.3, 0.12, 0.2)
const POT := Vector3(0.36, 0.0, 0.05)
const STEEPS := 7.0

var tea := 0
var coffee_poured := 0

var _stream: MeshInstance3D
var _pot_handle: Interactable
var _pot_steam: CPUParticles3D
var _ready_at := 0.0


func _ready() -> void:
	remember()
	_stream = cylinder(0.004, 0.09, TAP + Vector3(0, -0.055, 0), "#2a1509 r0.1")
	_stream.hide()
	tube([TAP + Vector3(0, 0.05, -0.08), TAP + Vector3(0, 0.05, -0.01), TAP + Vector3(0, 0.0, 0.0)], 0.011, "hotel_gold")
	var lever := tube([TAP + Vector3(0, 0.05, -0.02), TAP + Vector3(0, 0.1, -0.015)], 0.007, "hotel_gold")
	ball(0.014, TAP + Vector3(0, 0.11, -0.015), "#1c1a18 r0.3")
	handle("Coffee", Vector3(0.3, 0.5, 0.34), Vector3(TAP.x, 0.25, 0.03), func(player: Player) -> void:
		if not Hands.has(self, "cup"):
			Captions.say(self, "Fresh coffee. You need a cup.")
			return
		Hands.of(player).discard()
		var cup := HotelFood.held_drink("cup")
		add_child(cup)
		cup.position = Vector3(TAP.x, 0.012, TAP.z)
		lever.position.y = -0.012
		_stream.show()
		sound("hotel_pour", TAP, -8.0)
		await get_tree().create_timer(1.4, false).timeout
		_stream.hide()
		lever.position.y = 0.0
		cup.queue_free()
		coffee_poured += 1
		Hands.of(player).take(HotelFood.held_drink("coffee"))
		Captions.say(self, "Black and very hot."))
	var pot := pivot(POT)
	var only: Array[String] = ["tea_set_01_teapot_01"]
	HotelFood.model(pot, "tea_set_01", Vector3.ZERO, only).rotation.y = 0.9
	only = ["tea_set_01_teapot_01_lid"]
	HotelFood.model(pot, "tea_set_01", Vector3(0, 0.002, 0), only).rotation.y = 0.9
	_pot_steam = HotelFood.steam(self, POT + Vector3(0.1, 0.14, 0.08), 0.012, 6, 0.12)
	_pot_steam.emitting = false
	_pot_handle = handle("Teapot", Vector3(0.28, 0.2, 0.28), POT + Vector3.UP * 0.1, _use_pot)
	_show()


func capture() -> Variant:
	return tea


func restore(state: Variant) -> void:
	tea = int(state)
	_show()


func _use_pot(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and held.id == &"kettle":
		if tea > 0:
			Captions.say(self, "It is full already.")
		elif float(held.data.water) < 0.3:
			Captions.say(self, "The kettle is empty. Fill it at a tap.")
		elif float(held.data.heat) < 1.0:
			Captions.say(self, "The water isn't boiling yet.")
		else:
			held.data.water = maxf(float(held.data.water) - 0.34, 0.0)
			tea = 3
			_ready_at = Time.get_ticks_msec() / 1000.0 + STEEPS
			sound("hotel_pour", POT, -8.0, 0.9)
			Captions.say(self, "Give it a moment to steep.")
	elif held != null and held.id == &"cup":
		if tea <= 0:
			Captions.say(self, "The leaves are in the pot. It needs boiling water.")
		elif Time.get_ticks_msec() / 1000.0 < _ready_at:
			Captions.say(self, "The tea is still steeping.")
		else:
			tea -= 1
			HotelFood.swap(player, HotelFood.held_drink("tea"))
			sound("hotel_pour", POT, -10.0, 1.2)
	else:
		Captions.say(self, ["The pot needs boiling water.", "There is one cup left in the pot.", "There are two cups left in the pot.", "There are three cups in the pot."][clampi(tea, 0, 3)])
	_show()


func _show() -> void:
	_pot_steam.emitting = tea > 0
	_pot_handle.prompt = "Teapot" if tea <= 0 else "Teapot, full"
