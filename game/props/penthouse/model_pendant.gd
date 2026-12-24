extends Prop
## Three shaded lamps on one bar over the dollhouse, switched by a cord.

var is_on := true

var _shades: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _cord: Interactable


func _ready() -> void:
	remember()
	for x: float in [-1.2, 0.0, 1.2]:
		_shades.append(lathe([Vector2(0.146, 0), Vector2(0.15, 0), Vector2(0.11, 0.07), Vector2(0.05, 0.12), Vector2(0, 0.12)], Vector3(x, -1.17, 0), "lamp_glow"))
		lathe([Vector2(0.148, -0.004), Vector2(0.156, -0.004), Vector2(0.156, 0.008), Vector2(0.146, 0.008)], Vector3(x, -1.17, 0), "pent_brass")
	_light = lamp(Vector3(0, -1.3, 0), Color("ffc07a"), 0.75, 4.5)
	tube([Vector3(2.0, 0, 1.25), Vector3(2.0, -1.6, 1.25)], 0.003, "pent_cream")
	lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.016, 0.02), Vector2(0.006, 0.05), Vector2(0, 0.05)], Vector3(2.0, -1.64, 1.25), "pent_brass")
	_cord = handle("", Vector3(0.14, 0.4, 0.14), Vector3(2.0, -1.55, 1.25), func(_player: Player) -> void:
		sound("click", Vector3(2.0, -1.5, 1.25), -8.0, 0.9)
		_switch(not is_on))
	Blocks.light_from_probes(self)
	_switch(true)


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	_switch(bool(state))


func _switch(now: bool) -> void:
	is_on = now
	_light.visible = now
	_cord.prompt = "Switch off the lamps" if now else "Switch on the lamps"
	for shade: MeshInstance3D in _shades:
		shade.material_override = null if now else Blocks.material("pent_cream")
