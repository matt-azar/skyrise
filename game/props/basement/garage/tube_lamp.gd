extends Prop
## A worn fluorescent fixture that blinks once every minute or so. The rest are baked.

@export var energy := 1.5
@export var color := Color("dfeee6")

var _light: OmniLight3D
var _tube: MeshInstance3D
var _next := 20.0
var _on := true


func _ready() -> void:
	box(Vector3(1.3, 0.06, 0.16), Vector3(0, 0.05, 0), "#c9c9bf r0.6")
	_tube = box(Vector3(1.22, 0.035, 0.035), Vector3(0, 0.0, 0), "#eef6ee r0.4")
	_light = lamp(Vector3(0, -0.2, 0), color, energy, 7.0)
	Blocks.light_from_probes(self)
	Basement.of(self).power_changed.connect(func(_power: bool) -> void: _show(_on))
	_show(true)


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_on = not _on
	_next = randf_range(0.03, 0.09) if not _on else (randf_range(0.04, 0.2) if randf() < 0.3 else randf_range(30.0, 90.0))
	_show(_on)


func _show(on: bool) -> void:
	on = on and Basement.of(self).power()
	_light.visible = on
	_tube.material_override = Blocks.material("#eef6ee r0.4 g2.6") if on else null
