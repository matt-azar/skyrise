extends Prop
## A floodlight on a pole. The west console has the switch.

const HEAD := Vector3(0, 3.55, 0.12)

@export var lit_by_lamp := true ## One of them really lights the ground, and the others only shine.

var _glass := StandardMaterial3D.new()
var _light: SpotLight3D


func _ready() -> void:
	var head := pivot(HEAD)
	head.rotation.x = 0.62
	rounded(Vector3(0.62, 0.36, 0.2), 0.05, Vector3.ZERO, "#e4e6e0 r0.55", head)
	_glass.albedo_color = Color("d8dcd4")
	_glass.emission = Color("fff4dc")
	_glass.emission_enabled = true
	_glass.roughness = 0.2
	for x: float in [-0.145, 0.145]:
		var lens := CylinderMesh.new()
		lens.top_radius = 0.12
		lens.bottom_radius = 0.12
		lens.height = 0.03
		lens.material = _glass
		part(lens, Vector3(x, 0, 0.105), head).rotation.x = PI / 2.0
	box(Vector3(0.66, 0.02, 0.24), Vector3(0, 0.19, 0.06), "#d2571e r0.5", head)
	if lit_by_lamp:
		_light = SpotLight3D.new()
		_light.light_color = Color("fff1d6")
		_light.light_energy = 14.0
		_light.spot_range = 24.0
		_light.spot_angle = 48.0
		_light.spot_attenuation = 0.8
		_light.light_cull_mask = City.OUTDOORS
		_light.light_bake_mode = Light3D.BAKE_DISABLED
		_light.rotation.y = PI
		_light.position.z = 0.14
		head.add_child(_light)
	MoonBase.outdoors(self)
	_show(false)
	FloorManager.when_complete(func() -> void:
		var net := MoonControl.of(self)
		if net != null:
			net.changed.connect(func(_what: StringName) -> void: _show(net.floods))
			_show(net.floods))


func _show(on: bool) -> void:
	_glass.emission_energy_multiplier = 3.5 if on else 0.0
	if _light != null:
		_light.visible = on
