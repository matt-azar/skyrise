extends Prop
## A floor lamp with a drum shade.

@export var energy := 1.6

var on := true

var _light: OmniLight3D
var _shade: StandardMaterial3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_shade = StandardMaterial3D.new()
	_shade.albedo_color = Color("d8843c")
	_shade.roughness = 0.9
	_shade.emission_enabled = true
	_shade.emission = Color("ff9a48")
	_shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	lathe([Vector2(0.2, 0), Vector2(0.21, 0.004), Vector2(0.21, 0.32), Vector2(0.2, 0.324)], Vector3(0, 1.38, 0), "chrome").material_override = _shade
	_light = lamp(Vector3(0, 1.54, 0), Color("ffc080"), energy, 5.5)
	_handle = handle("", Vector3(0.44, 0.5, 0.44), Vector3(0, 1.5, 0), func(_player: Player) -> void:
		sound("click", Vector3(0, 1.4, 0), -10.0)
		switch(not on))
	switch(true)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	switch(bool(state))


func switch(now: bool) -> void:
	on = now
	_light.visible = on
	_shade.emission_energy_multiplier = 0.9 if on else 0.0
	_handle.prompt = "Switch off" if on else "Switch on"
