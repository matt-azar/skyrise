extends HauntedProp
## The cook's table: bread to cut, and flour that somebody writes in.

const TOP := 0.86
const PATCH := Vector3(0.05, TOP + 0.003, 0.18)

var _writing: Label3D
var _said := -1
var _flour: MeshInstance3D
var _handle: Interactable
var _next := 0


func _ready() -> void:
	remember()
	_flour = part(HauntedShapes.sphere(Vector3(0.74, 0.008, 0.44), Blocks.material("#d8d2c2 r1"), 24), PATCH)
	for i: int in 9:
		part(HauntedShapes.sphere(Vector3(0.07, 0.004, 0.05) * (0.5 + 0.2 * (i % 4)), Blocks.material("#d8d2c2 r1"), 8), PATCH + Vector3(cos(i * 2.4) * 0.45, 0, sin(i * 2.4) * 0.27))
	_writing = words("", 0.1, PATCH + Vector3(0, 0.0055, 0), Color("4a3a2c"), "hand")
	_writing.rotation.x = -PI / 2.0
	_writing.line_spacing = -14.0
	_handle = handle("Look at the flour", Vector3(0.7, 0.05, 0.4), PATCH + Vector3(0, 0.02, 0), func(_by: Player) -> void: _smooth())
	HauntedHouse.behind_back(self, 7.0, PATCH, func() -> void:
		if _said < 0 and HauntedHouse.of(self).distance(global_position) < 12.0:
			write(_next)
			_next = (_next + 1) % (HauntedSupper.data().flour as Array).size())
	# A loaf, and a knife stuck in the board.
	var loaf := Vector3(-0.62, TOP + 0.04, 0.12)
	var bread := rounded(Vector3(0.24, 0.1, 0.115), 0.045, loaf + Vector3(0, 0.05, 0), "#8a5a2c r0.9")
	bread.rotation.y = 0.2
	for i: int in 4:
		var cut := rounded(Vector3(0.012, 0.012, 0.09), 0.005, loaf + Vector3(-0.07 + 0.045 * i, 0.097, 0), "#d8bc8c r1")
		cut.rotation.y = 0.55
	var knife := pivot(loaf + Vector3(0.19, 0, 0.0))
	knife.rotation.z = -0.35
	HotelFood.box(knife, Vector3(0.028, 0.13, 0.002), Vector3(0, 0.06, 0), "haunted_silver")
	HotelFood.soft(knife, Vector3(0.024, 0.11, 0.018), 0.008, Vector3(0, 0.18, 0), "#1c1410 r0.4")
	handle("Cut a slice of bread", Vector3(0.4, 0.2, 0.2), loaf + Vector3(0.05, 0.07, 0), func(player: Player) -> void:
		sound("penthouse_kitchen_cut", loaf, -10.0)
		var slice := HauntedSupper.morsel("bread", "Slice of bread", ["Good bread, with a proper crust.", "It wants soup.", "Gone. The loaf is as long as it was."])
		HotelFood.soft(slice, Vector3(0.1, 0.085, 0.012), 0.005, Vector3(0, 0.045, 0), "#d8bc8c r1")
		HotelFood.soft(slice, Vector3(0.106, 0.09, 0.009), 0.004, Vector3(0, 0.045, 0), "#8a5a2c r0.9")
		Hands.of(player).take(slice))
	# Eggs, in a bowl. One of them is somebody's.
	var bowl := Vector3(0.95, TOP, -0.2)
	HotelFood.turned(self, [0.0, 0.0, 0.06, 0.0, 0.12, 0.07, 0.125, 0.075, 0.115, 0.075, 0.055, 0.01, 0.0, 0.01], bowl, "#a8987a r0.4", 22)
	for i: int in 7:
		var egg := HotelFood.ball(self, Vector3(0.043, 0.056, 0.043), bowl + Vector3(cos(i * 1.1) * 0.055 * minf(i, 1), 0.05 + 0.012 * (i % 2), sin(i * 1.1) * 0.055 * minf(i, 1)), ["#d8c0a0 r0.6", "#c8a888 r0.6", "#2a2428 r0.4"][2 if i == 4 else i % 2], 12)
		egg.rotation = Vector3(i, 0, 1.2)
	handle("Take an egg", Vector3(0.26, 0.14, 0.26), bowl + Vector3(0, 0.07, 0), func(player: Player) -> void:
		var egg := HotelFood.held("egg", "Egg", Vector3(0.05, 0.06, 0.05))
		HotelFood.ball(egg, Vector3(0.043, 0.056, 0.043), Vector3(0, 0.03, 0), "#d8c0a0 r0.6")
		egg.verb = "Listen"
		egg.on_use = func(_by: Player) -> void:
			sound("hotel_knock", Vector3(0, 1, 0), -22.0, 1.8)
			Captions.say(self, "Something taps, from the inside. Politely.")
		Hands.of(player).take(egg))
	handle("Grind the mortar", Vector3(0.2, 0.24, 0.2), Vector3(-0.95, TOP + 0.1, -0.28), func(_by: Player) -> void:
		sound("museum_lab_stir", Vector3(-0.95, 1, -0.3), -10.0)
		Captions.say(self, "Cloves. The pestle goes on for a moment after you stop."))


func capture() -> Variant:
	return _said


func restore(state: Variant) -> void:
	if int(state) >= 0:
		write(int(state))


func write(i: int) -> void:
	_said = i
	_writing.text = HauntedSupper.data().flour[i]
	_handle.prompt = "Smooth the flour"


func _smooth() -> void:
	if _said < 0:
		Captions.say(self, "Flour, rolled flat, with nothing written in it.")
		return
	_said = -1
	_handle.prompt = "Look at the flour"
	sound("hotel_wipe", PATCH, -12.0)
	create_tween().tween_property(_writing, ^"modulate:a", 0.0, 0.4)
	create_tween().tween_callback(func() -> void:
		_writing.text = ""
		_writing.modulate.a = 1.0).set_delay(0.5)
