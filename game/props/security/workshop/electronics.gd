extends Prop
## The electronics bench: an oscilloscope with four inputs, a soldering iron
## with a board to practice on, and a lamp.

const INPUTS: Array[String] = ["MAINS", "BENCH CAMERA", "THE BUILDING", "NOT CONNECTED"]
const SAY: Array[String] = ["The mains. Steady, and a little bored.", "One line of a picture. Somewhere in there is a chair.",
		"This one is clipped to a pipe. It has always done that.", "Input 4. There is nothing plugged into it."]
const SCOPE := Vector3(-0.55, 0.92, -0.08)
const JOINTS := 15
const BOARD := Vector3(0.42, 0.924, 0.1)
const IRON := Vector3(0.12, 0.94, 0.05)

var scope_on := true
var input := 0
var sweep := 1
var gain := 1
var iron_on := false
var joints := 0
var lamp_on := true

var _face := ShaderMaterial.new()
var _name: Label3D
var _knobs: Array[Node3D] = []
var _power: Interactable
var _hum: AudioStreamPlayer3D
var _iron: Node3D
var _tip: StandardMaterial3D
var _iron_handle: Interactable
var _dots: Array[MeshInstance3D] = []
var _heat := 0.0
var _busy := false
var _light: OmniLight3D
var _bulb: StandardMaterial3D
var _lamp_handle: Interactable


func _ready() -> void:
	remember()
	_face.shader = load("res://game/props/security/workshop/scope.gdshader") as Shader
	var quad := QuadMesh.new()
	quad.size = Vector2(0.23, 0.184)
	quad.material = _face
	part(quad, SCOPE + Vector3(-0.09, 0.2, 0.216))
	_name = words("", 0.017, SCOPE + Vector3(-0.09, 0.066, 0.217), Color("1c2422"), "typed")
	for i: int in 3:
		var knob := pivot(SCOPE + Vector3(0.135, 0.265 - i * 0.075, 0.213))
		cylinder(0.02, 0.022, Vector3(0, 0, 0.011), "#1a1c1b r0.35", knob).rotation.x = PI / 2.0
		box(Vector3(0.003, 0.018, 0.002), Vector3(0, 0.009, 0.023), "#e8e0c6 r0.4", knob)
		_knobs.append(knob)
		words(["INPUT", "SWEEP", "GAIN"][i], 0.012, knob.position + Vector3(0, -0.032, 0.0015), Color("1c2422"), "sign").visibility_range_end = 4.0
		handle(["Change the input", "Turn the sweep", "Turn the gain"][i], Vector3(0.1, 0.07, 0.05), knob.position + Vector3(0, 0, 0.02), _on_knob.bind(i))
	_power = handle("", Vector3(0.26, 0.2, 0.05), SCOPE + Vector3(-0.09, 0.2, 0.225), func(_player: Player) -> void:
		scope_on = not scope_on
		sound("security_workshop_click", SCOPE, -6.0)
		_show())
	_hum = loop("loop_security_workshop_scope", SCOPE, -30.0, 5.0)
	_make_iron()
	var pole := Vector3(0.86, 0.92, -0.16)
	_bulb = Blocks.paint("#ffe2b0 r0.4").duplicate() as StandardMaterial3D
	var disc := cylinder(0.05, 0.006, pole + Vector3(-0.2, 0.412, 0.15), "#ffe2b0 r0.4")
	(disc.mesh as CylinderMesh).material = _bulb
	_light = lamp(pole + Vector3(-0.2, 0.37, 0.15), Color("ffd9a0"), 0.9, 2.6)
	_lamp_handle = handle("", Vector3(0.26, 0.2, 0.26), pole + Vector3(-0.2, 0.46, 0.15), func(_player: Player) -> void:
		lamp_on = not lamp_on
		sound("security_workshop_click", pole, -6.0, 1.2)
		_show())
	_show()


func _make_iron() -> void:
	_iron = pivot(IRON)
	_iron.rotation = Vector3(deg_to_rad(62), 0.0, 0.0)
	lathe([Vector2(0.007, -0.09), Vector2(0.012, -0.08), Vector2(0.013, 0.0), Vector2(0.016, 0.01), Vector2(0.004, 0.012)], Vector3(0, 0.05, 0), "#6b3a22 r0.4", _iron)
	_tip = Blocks.paint("#8b8d88 r0.35 m0.6").duplicate() as StandardMaterial3D
	_tip.emission = Color("ff5a20")
	var tip := cylinder(0.004, 0.09, Vector3(0, 0.105, 0), "#8b8d88 r0.35 m0.6", _iron)
	(tip.mesh as CylinderMesh).material = _tip
	_iron_handle = handle("", Vector3(0.12, 0.16, 0.24), IRON + Vector3(0, 0.06, 0.06), func(_player: Player) -> void:
		iron_on = not iron_on
		sound("security_workshop_click", IRON, -8.0)
		Captions.say(self, "It warms up." if iron_on else "Off. Somebody checks. Somebody always checks.")
		_show())
	for i: int in JOINTS:
		var dot := ball(0.0055, BOARD + Vector3(-0.08 + (i % 5) * 0.04, 0.008, -0.045 + (i / 5) * 0.045), "#c9ccca r0.2 m0.9")
		_dots.append(dot)
	handle("Solder a joint", Vector3(0.26, 0.08, 0.2), BOARD + Vector3(0, 0.03, 0), func(_player: Player) -> void: solder())


## Adds a joint to the practice board, if the iron is hot.
func solder() -> bool:
	if _busy:
		return false
	if _heat < 0.8:
		Captions.say(self, "The iron is cold." if not iron_on else "Not hot yet. Count to five, like the card says.")
		return false
	if joints == JOINTS:
		joints = 0
		_show()
		Captions.say(self, "You scrape the board clean. It has forgiven worse.")
		return true
	_busy = true
	var spot := _dots[joints].position
	var home := _iron.transform
	var there := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(140)), spot + Vector3(0, 0.1, 0.105))
	var move := create_tween()
	move.tween_method(func(share: float) -> void: _iron.transform = home.interpolate_with(there, share), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void:
		sound("security_workshop_solder", spot, -8.0, randf_range(0.9, 1.1))
		_puff(spot))
	move.tween_interval(0.6)
	move.tween_callback(func() -> void:
		joints += 1
		_show())
	move.tween_method(func(share: float) -> void: _iron.transform = there.interpolate_with(home, share), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	await move.finished
	_busy = false
	if joints == JOINTS:
		Captions.say(self, "Fifteen joints. Not one of them leads anywhere.")
	return true


func _puff(at: Vector3) -> void:
	var smoke := ball(0.012, at, "#dfe3e0 r1 a0.25")
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rise := create_tween().set_parallel()
	rise.tween_property(smoke, "position:y", at.y + 0.32, 1.3)
	rise.tween_property(smoke, "scale", Vector3.ONE * 4.0, 1.3)
	rise.tween_property(smoke, "transparency", 1.0, 1.3)
	rise.chain().tween_callback(smoke.queue_free)


func _on_knob(_player: Player, which: int) -> void:
	sound("security_workshop_click", SCOPE, -8.0, 1.2)
	match which:
		0:
			input = (input + 1) % INPUTS.size()
			if scope_on:
				Captions.say(self, SAY[input])
		1:
			sweep = (sweep + 1) % 4
		2:
			gain = (gain + 1) % 3
	_show()


func _show() -> void:
	_face.set_shader_parameter(&"power", 1.0 if scope_on else 0.0)
	_face.set_shader_parameter(&"channel", input)
	_face.set_shader_parameter(&"sweep", [0.5, 1.0, 1.7, 2.6][sweep])
	_face.set_shader_parameter(&"gain", [0.6, 1.0, 1.4][gain])
	_name.text = INPUTS[input]
	_power.prompt = "Turn off the oscilloscope" if scope_on else "Turn on the oscilloscope"
	_hum.playing = scope_on
	_knobs[0].rotation.z = 1.2 - input * 0.8
	_knobs[1].rotation.z = 1.2 - sweep * 0.8
	_knobs[2].rotation.z = 0.8 - gain * 0.8
	_iron_handle.prompt = "Turn off the soldering iron" if iron_on else "Turn on the soldering iron"
	_tip.emission_enabled = _heat > 0.05
	for i: int in JOINTS:
		_dots[i].visible = i < joints
	_light.visible = lamp_on
	_bulb.emission_enabled = lamp_on
	_bulb.emission = Color("ffdca8")
	_bulb.emission_energy_multiplier = 1.6
	_lamp_handle.prompt = "Turn off the lamp" if lamp_on else "Turn on the lamp"
	set_process(iron_on or _heat > 0.0)


func _process(delta: float) -> void: # Only while the iron warms or cools.
	var goal := 1.0 if iron_on else 0.0
	_heat = move_toward(_heat, goal, delta / 5.0)
	_tip.emission_enabled = _heat > 0.05
	_tip.emission_energy_multiplier = _heat * 1.4
	if _heat == goal:
		set_process(false)


func capture() -> Dictionary:
	return {"scope": scope_on, "input": input, "sweep": sweep, "gain": gain, "iron": iron_on, "joints": joints, "lamp": lamp_on}


func restore(state: Dictionary) -> void:
	scope_on = bool(state.get("scope", true))
	input = int(state.get("input", 0)) % INPUTS.size()
	sweep = int(state.get("sweep", 1)) % 4
	gain = int(state.get("gain", 1)) % 3
	iron_on = bool(state.get("iron", false))
	_heat = 1.0 if iron_on else 0.0
	_tip.emission_energy_multiplier = _heat * 1.4
	joints = clampi(int(state.get("joints", 0)), 0, JOINTS)
	lamp_on = bool(state.get("lamp", true))
	_show()
