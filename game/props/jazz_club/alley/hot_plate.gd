extends Prop
## The doorman's shelf: a hot plate, a pot of coffee, and a cup for whoever is waiting.

const PLATE := Vector3(-0.22, 0.957, 0.17)

var on := false
## From 0, cold, to 1, bubbling.
var heat := 0.0

var _coil: MeshInstance3D
var _knob: Node3D
var _switch: Interactable
var _perk: AudioStreamPlayer3D
var _wisp: MeshInstance3D


func _ready() -> void:
	remember()
	rounded(Vector3(0.24, 0.045, 0.22), 0.008, PLATE + Vector3(0, 0.0225, 0), "#d8d0bc r0.35")
	var spiral := PackedVector3Array()
	for i: int in 46:
		var r := 0.02 + 0.0014 * i
		spiral.append(Vector3(cos(i * 0.42) * r, 0, sin(i * 0.42) * r))
	_coil = part(Shapes.tube(spiral, 0.004, Blocks.material("#3a2a26 r0.7"), 5), PLATE + Vector3(0, 0.049, 0))
	_knob = pivot(PLATE + Vector3(0.085, 0.022, 0.112))
	var cap := cylinder(0.012, 0.012, Vector3.ZERO, "#17140f r0.35", _knob)
	cap.rotation.x = PI / 2.0
	box(Vector3(0.002, 0.01, 0.002), Vector3(0, 0.005, 0.007), "#e6dabd r0.6", _knob)
	var pot := pivot(PLATE + Vector3(0, 0.054, 0))
	var tin := "#aeb3b4 r0.3 m0.85"
	lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.074, 0.01), Vector2(0.052, 0.17), Vector2(0.055, 0.175), Vector2(0.05, 0.19), Vector2(0.02, 0.2), Vector2(0, 0.2)], Vector3.ZERO, tin, pot)
	ball(0.014, Vector3(0, 0.212, 0), "#6fa08a r0.05 a0.7", pot)
	tube([Vector3(-0.058, 0.09, 0), Vector3(-0.085, 0.13, 0), Vector3(-0.09, 0.165, 0)], 0.009, tin, pot)
	tube([Vector3(0.055, 0.155, 0), Vector3(0.1, 0.15, 0), Vector3(0.105, 0.08, 0), Vector3(0.068, 0.05, 0)], 0.008, "#17140f r0.5", pot)
	tube([PLATE + Vector3(-0.1, 0.02, -0.09), Vector3(-0.38, 0.99, 0.03), Vector3(-0.41, 1.3, 0.012)], 0.005, "#17140f r0.7")
	rounded(Vector3(0.07, 0.1, 0.03), 0.006, Vector3(-0.41, 1.33, 0.015), "#e6dabd r0.4")
	box(Vector3(0.29, 0.37, 0.004), Vector3(-0.02, 1.6, 0.034), "#c5cccd r0.06 m1") # A shaving mirror
	var steam := QuadMesh.new()
	steam.size = Vector2(0.16, 0.34)
	steam.center_offset = Vector3(0, 0.17, 0)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/jazz_club/alley/steam.gdshader")
	paint.set_shader_parameter(&"strength", 0.3)
	steam.material = paint
	_wisp = part(steam, pot.position + Vector3(-0.09, 0.17, 0))
	_perk = loop("loop_jazz_alley_perk", pot.position, -12.0, 6.0)
	_switch = handle("", Vector3(0.24, 0.08, 0.1), PLATE + Vector3(0, 0.03, 0.12), func(_by: Player) -> void:
		on = not on
		sound("click", _knob.position, -8.0)
		_show())
	handle("Pour a cup of coffee", Vector3(0.24, 0.24, 0.18), PLATE + Vector3(0, 0.18, 0.02), _pour)
	_show()


func _show() -> void:
	_switch.prompt = "Turn off the hot plate" if on else "Turn on the hot plate"
	create_tween().tween_property(_knob, ^"rotation:z", -2.2 if on else 0.0, 0.2)
	set_process(on or heat > 0.0)
	_glow()


func _glow() -> void:
	var red := clampf(heat * 3.0, 0.0, 1.0) if on else 0.0
	_coil.material_override = Blocks.material("#ff5a22 g2.4" if red > 0.8 else "#b8321a g0.9") if red > 0.35 else null
	var bubbling := heat > 0.7
	_wisp.visible = bubbling
	if bubbling != _perk.playing:
		if bubbling:
			_perk.play()
		else:
			_perk.stop()


func _process(delta: float) -> void:
	heat = clampf(heat + (delta / 14.0 if on else -delta / 60.0), 0.0, 1.0)
	_glow()
	if not on and heat <= 0.0:
		set_process(false)


func _pour(player: Player) -> void:
	if heat < 0.45:
		Captions.say(self, "The coffee is cold. Turn on the hot plate." if not on else "The coffee is not hot yet.")
		return
	var cup := Held.new(&"jazz_coffee", "Cup of coffee", Vector3(0.1, 0.1, 0.1))
	Blocks.add_mesh(cup, "Cup", Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.045, 0.09), Vector2(0.04, 0.09), Vector2(0.036, 0.074)]), Blocks.material("#7f9a92 r0.3"), 18), Vector3.ZERO)
	Blocks.add_mesh(cup, "Coffee", Shapes.lathe(PackedVector2Array([Vector2(0.038, 0.0), Vector2(0, 0.0005)]), Blocks.material("#1f100a r0.1"), 18), Vector3(0, 0.074, 0))
	cup.verb = "Drink"
	cup.data["sips"] = 3
	cup.on_use = func(by: Player) -> void:
		cup.data["sips"] = int(cup.data["sips"]) - 1
		Sounds.play(by, "freight_sip", Vector3(0, 1.5, 0), -8.0)
		if int(cup.data["sips"]) > 0:
			return
		Captions.say(by, "The coffee is hot and very strong.")
		Hands.of(by).discard()
	sound("freight_pour", PLATE + Vector3(0, 0.15, 0.1), -8.0)
	Hands.of(player).take(cup)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	heat = 1.0 if on else 0.0
	_show()
