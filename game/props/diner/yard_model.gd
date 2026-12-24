class_name DinerYardModel
extends Prop
## A model of the drive-in that Mel built before there was one. Its switch lights
## the little signs, and a bead on a wire crosses its little sky.

const MIDDLE := Vector3(0, 0.03, 0)

var is_lit := false

var _glow: Array[StandardMaterial3D] = []
var _bead: MeshInstance3D
var _turn := 0.0
var _switch: Interactable


func _ready() -> void:
	remember()
	for color: String in ["#ff5fa2", "#4fe0ff", "#ffdca0", "#dfe6ff"]:
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(color).darkened(0.45)
		glow.emission_enabled = true
		glow.emission = Color(color)
		glow.emission_energy_multiplier = 0.0
		_glow.append(glow)
	_lit(Vector3(0.012, 0.17, 0.012), Vector3(0.24, 0.13, 0.0), 0) # The tower's tube.
	_lit(Vector3(0.002, 0.025, 0.4), Vector3(0.327, 0.055, 0.05), 2) # Windows.
	_lit(Vector3(0.002, 0.006, 0.56), Vector3(0.325, 0.086, 0.02), 1)
	_lit(Vector3(0.17, 0.12, 0.002), Vector3(-0.17, 0.11, -0.232), 3) # The screen.
	var wire: Array[Vector3] = []
	for i: int in 17:
		wire.append(_way(i / 16.0))
	var bent := tube(wire, 0.0012, DinerYard.STEEL)
	bent.visibility_range_end = 6.0
	_bead = ball(0.0065, _way(0.5), "#fff6da r0.4 g1.5")
	_switch = handle("Switch the model on", Vector3(1.0, 0.3, 0.6), Vector3(0, 0.14, 0), func(_by: Player) -> void:
		sound("switch", Vector3(0.4, 0, 0.25), -10.0, 1.3)
		light(not is_lit))
	light(false)
	Blocks.light_from_probes(self)


func _lit(size: Vector3, at: Vector3, which: int) -> void:
	box(size, at, "#ffffff").material_override = _glow[which]


static func _way(share: float) -> Vector3:
	return Vector3(lerpf(-0.46, 0.46, share), 0.05 + 0.27 * sin(PI * share), 0.06)


func light(on: bool) -> void:
	is_lit = on
	_switch.prompt = "Switch the model off" if on else "Switch the model on"
	for glow: StandardMaterial3D in _glow:
		glow.emission_energy_multiplier = 1.8 if on else 0.0
	set_process(on)


func capture() -> Variant:
	return is_lit


func restore(state: Variant) -> void:
	light(bool(state))


func _process(delta: float) -> void:
	_turn += delta / 14.0
	_bead.position = _way(fposmod(_turn, 1.0))
	_glow[3].emission_energy_multiplier = 1.3 + 0.4 * sin(_turn * 90.0) * sin(_turn * 37.0)
