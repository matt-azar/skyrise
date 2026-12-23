extends Prop
## Thirteen dull stones and three lights. Under ultraviolet some of them shine.

## Name, under longwave, under shortwave, and shortwave veins. "" stays dark.
const STONES: Array[Array] = [
	["Willemite and calcite", "", "#ff4a1c", "#38ff3a", "Franklin, New Jersey"],
	["Fluorite", "#3d5cff", "#2c3f9c", "", "County Durham"],
	["Scheelite", "", "#9ad4ff", "", "Tungsten ore"],
	["Hyalite opal", "#1c7a20", "#52ff48", "", "Traces of uranium"],
	["Ruby in rock", "#ff1424", "#5c0810", "", "Traces of chromium"],
	["Granite", "", "", "", "Does nothing"],
	["Sodalite", "#ff7a14", "#5a2408", "", "Glows orange"],
	["Autunite", "#c8ff2a", "#a8e020", "", "Uranium. Sealed"],
	["Wernerite", "#ffd21e", "#7a5a10", "", "Quebec"],
	["Aragonite", "#e8c8ff", "#c8ffd8", "", "Keeps glowing"],
	["Hardystonite", "#3a1a7a", "#5a3cff", "#ff5a20", "Only from New Jersey"],
	["Selenite", "#c8e4ff", "#90b4e0", "", "Shows an hourglass"],
	["Basalt", "", "", "", "Does nothing either"],
]
const MODES: Array[String] = ["White light", "Longwave ultraviolet", "Shortwave ultraviolet"]

var mode := 0

var _looks: Array[ShaderMaterial] = []
var _white: Array[OmniLight3D] = []
var _violet: Array[OmniLight3D] = []
var _knob: Node3D
var _handle: Interactable
var _tubes: Array[MeshInstance3D] = []
var _hum: AudioStreamPlayer3D
var _tween: Tween
var _light := Vector3(1, 0, 0) # How far each light is on.


func _ready() -> void:
	remember()
	for i: int in STONES.size():
		var stone: Array = STONES[i]
		var row := 0 if i < 7 else 1
		var across := (i - 3) * 0.56 if row == 0 else (i - 9.5) * 0.6
		var at := Vector3(across, 1.0 if row == 0 else 1.46, -0.02 if row == 0 else -0.24)
		var lump := MuseumCrystals.new(100 + i)
		lump.rock(Transform3D.IDENTITY, Vector3(0.3, 0.2, 0.2) * lump.dice.randf_range(0.85, 1.1), 0.45, 0.0, 11)
		var gray := lump.dice.randf_range(0.2, 0.36)
		var look := ShaderMaterial.new()
		look.shader = load(MuseumCrystals.FOLDER + "rock.gdshader") as Shader
		look.set_shader_parameter("tone", Color(gray, gray * 0.96, gray * 0.9))
		look.set_shader_parameter("fleck", Color(gray * 1.5, gray * 1.45, gray * 1.4))
		look.set_shader_parameter("grain", 18.0)
		for word: Array in [["long_color", stone[1]], ["short_color", stone[2]], ["short_vein", stone[3] if stone[3] != "" else stone[2]]]:
			look.set_shader_parameter(word[0], Color(String(word[1])) if word[1] != "" else Color.BLACK)
		_looks.append(look)
		part(lump.mesh(look), at + Vector3.UP * 0.09)
		var card := box(Vector3(0.34, 0.09, 0.008), at + Vector3(0, -0.063, 0.262), "#1a1c1b r0.8")
		words(stone[0], 0.03, Vector3(0, 0.016, 0.006), Color("d8cfae"), "serif_bold", card)
		words(stone[4], 0.021, Vector3(0, -0.022, 0.006), Color("9c957f"), "serif", card)
	for side: float in [-1.0, 1.0]:
		_white.append(lamp(Vector3(side * 1.0, 1.98, 0.2), Color("fff0d8"), 1.1, 2.4))
		_violet.append(lamp(Vector3(side * 1.0, 1.98, 0.2), Color("5a28ff"), 0.0, 2.2))
	for i: int in 3:
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color("2a2a30")
		glass.emission_enabled = true
		glass.emission = [Color("fff0d8"), Color("6a3cff"), Color("8a7cff")][i]
		glass.emission_energy_multiplier = 0.0
		var tube_mesh := cylinder(0.018, 3.6, Vector3(0, 2.1, 0.1 + 0.07 * i), "#ffffff")
		tube_mesh.rotation.z = PI / 2.0
		tube_mesh.material_override = glass
		_tubes.append(tube_mesh)
	_knob = pivot(Vector3(0, 0.66, 0.44))
	cylinder(0.075, 0.03, Vector3(0, 0, 0.0), "museum_brass", _knob).rotation.x = PI / 2.0
	rounded(Vector3(0.026, 0.13, 0.03), 0.01, Vector3(0, 0, 0.025), "#1a1814 r0.4", _knob)
	for i: int in 3:
		var angle := deg_to_rad(-55.0 + 55.0 * i)
		words(["WHITE", "LONG", "SHORT"][i], 0.032, Vector3(sin(angle) * 0.17, 0.66 + cos(angle) * 0.125, 0.432), Color("d9b468"), "sign")
	_handle = handle("", Vector3(0.36, 0.3, 0.1), Vector3(0, 0.68, 0.46), func(_player: Player) -> void: set_mode((mode + 1) % 3))
	_hum = loop("loop_museum_tube", Vector3(0, 2.0, 0.1), -22.0, 7.0)
	set_mode(0, true)


func set_mode(new_mode: int, at_once := false) -> void:
	mode = new_mode
	_handle.prompt = "Switch to " + MODES[(mode + 1) % 3].to_lower()
	if _tween != null:
		_tween.kill()
	var goal := Vector3.ZERO
	goal[mode] = 1.0
	var turn := deg_to_rad(55.0 - 55.0 * mode)
	if at_once:
		_knob.rotation.z = turn
		_apply(goal)
		return
	sound("click", Vector3(0, 0.66, 0.45))
	fact("museum/ultraviolet")
	Captions.say(self, MODES[mode] + ".", 2.0)
	_tween = create_tween()
	_tween.tween_property(_knob, "rotation:z", turn, 0.15)
	_tween.tween_method(_apply, _light, Vector3.ZERO, 0.12)
	_tween.tween_interval(0.25)
	# Tubes stutter before they catch.
	for amount: float in [0.5, 0.05, 0.8, 0.3]:
		_tween.tween_callback(_apply.bind(goal * amount))
		_tween.tween_interval(0.06)
	_tween.tween_method(_apply, goal * 0.3, goal, 0.5)


func _apply(light: Vector3) -> void:
	_light = light
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter("long_wave", light.y * 1.6)
		look.set_shader_parameter("short_wave", light.z * 1.6)
	for bulb: OmniLight3D in _white:
		bulb.light_energy = light.x * 1.1
		bulb.visible = light.x > 0.01
	for bulb: OmniLight3D in _violet:
		bulb.light_energy = light.y * 0.4 + light.z * 0.18
		bulb.visible = bulb.light_energy > 0.01
	for i: int in 3:
		(_tubes[i].material_override as StandardMaterial3D).emission_energy_multiplier = light[i] * [1.6, 0.9, 0.7][i]
	var humming := light.y + light.z > 0.4
	if humming != _hum.playing:
		if humming:
			_hum.play()
		else:
			_hum.stop()


func capture() -> Dictionary:
	return {"mode": mode}


func restore(state: Dictionary) -> void:
	set_mode(int(state.get("mode", 0)), true)
