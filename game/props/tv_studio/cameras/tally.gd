class_name TvTally
extends Node3D
## The red light on a camera. It burns while that camera is on the air.

const GLOW := Color("#ff3a24")

var source: StringName
var lit := false

var _bulb: StandardMaterial3D
var _light: OmniLight3D
var _net: TvNet


static func make(prop: Prop, new_source: StringName, radius: float, at: Vector3, parent: Node3D) -> TvTally:
	var tally := TvTally.new()
	tally.name = "Tally"
	tally.source = new_source
	tally.position = at
	tally._bulb = StandardMaterial3D.new()
	tally._bulb.albedo_color = Color("#5a1410")
	tally._bulb.roughness = 0.15
	tally._bulb.emission = GLOW
	parent.add_child(tally)
	prop.part(Shapes.sphere(Vector3(2.6, 2.0, 1.8) * radius, tally._bulb, 16), Vector3.ZERO, tally)
	tally._light = prop.lamp(Vector3(0, radius * 2.0, 0), GLOW, 0.0, 1.6, tally)
	tally._watch()
	return tally


func _watch() -> void:
	_net = TvNet.of(self)
	_net.program_changed.connect(_update)
	_net.on_air_changed.connect(func(_live: bool) -> void: _update())
	_update()


func _update() -> void:
	lit = _net.on_air and _net.program == source
	_bulb.emission_enabled = lit
	_bulb.emission_energy_multiplier = 4.0
	_light.visible = lit
	_light.light_energy = 0.6 if lit else 0.0
