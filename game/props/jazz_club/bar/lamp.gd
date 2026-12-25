extends Prop
## A small table lamp with a coral shade and a chain to pull.

@export var on := true

var _shade: StandardMaterial3D


func _ready() -> void:
	remember()
	_shade = StandardMaterial3D.new()
	_shade.albedo_color = Color("ff9a78")
	_shade.roughness = 0.8
	_shade.emission_enabled = true
	_shade.emission = Color("ff8a64")
	_shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shade.emission_energy_multiplier = 1.5 if on else 0.0
	var shade := part(Shapes.lathe(PackedVector2Array([Vector2(0.105, 0.2), Vector2(0.1, 0.215), Vector2(0.055, 0.32)]), null, 28), Vector3.ZERO)
	shade.material_override = _shade
	var chain: Array[Vector3] = [Vector3(0.05, 0.24, 0.04), Vector3(0.052, 0.17, 0.042), Vector3(0.052, 0.15, 0.042)]
	tube(chain, 0.0012, "#c77a55 r0.3 m0.9")
	ball(0.005, chain[2], "#c77a55 r0.3 m0.9")
	handle("Pull the chain", Vector3(0.21, 0.33, 0.21), Vector3(0, 0.165, 0), func(_player: Player) -> void:
		sound("click", Vector3(0.05, 0.15, 0.04), -14.0, 1.3)
		_light(not on))


func _light(now: bool) -> void:
	on = now
	_shade.emission_energy_multiplier = 1.5 if on else 0.0


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_light(bool(state))
