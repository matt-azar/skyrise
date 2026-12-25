class_name SuburbLantern
extends Prop
## A street lamp, or with `porch` the lantern beside a door. The town lights it.
## A thump on a street lamp turns it on or off.

@export var lamp_id := ""
@export var porch := false
@export var energy := 1.7
@export var reach := 6.5

var _light: OmniLight3D
var _glow: StandardMaterial3D
var _high := 3.05
var _flicker: Tween


func _ready() -> void:
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = Color("#f6ead0")
	_glow.emission_enabled = true
	_glow.emission = Color("#ffc67c")
	var at := Vector3(0, _high, 0)
	if porch:
		at = Vector3(0, 0, 0.15)
	var id := "porch" if porch else "post"
	part(SuburbKit.mesh("street/lantern", id), Vector3.ZERO).visibility_range_end = 0.0
	var glass := part(SuburbKit.mesh("street/lantern", id + "_glass"), Vector3.ZERO)
	glass.material_override = _glow
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.visibility_range_end = 0.0
	_light = lamp(at + (Vector3(0, -0.05, 0.12) if porch else Vector3(0, -0.02, 0)), Color("#ffbd74"), energy, reach)
	if not porch:
		handle("Thump the lamp post", Vector3(0.22, 1.2, 0.22), Vector3(0, 1.0, 0), func(_player: Player) -> void: thump())
	var town := SuburbTown.of(self)
	town.enlist(lamp_id, self)
	town.lamp_turned.connect(func(id: String, _on: bool) -> void:
		if id == lamp_id:
			_show())
	_show()


## It flickers, then goes out if it was lit or lights if it was not.
func thump() -> void:
	sound("suburb_thump", Vector3(0, 1.0, 0), -8.0)
	if _flicker != null and _flicker.is_running():
		return
	var town := SuburbTown.of(self)
	_flicker = create_tween()
	for level: float in [0.1, 1.0, 0.25, 0.8, 0.0]:
		_flicker.tween_callback(_burn.bind(level)).set_delay(randf_range(0.05, 0.22))
	_flicker.tween_callback(func() -> void: town.turn_lamp(lamp_id, not town.is_lit(lamp_id))).set_delay(0.5)
	_flicker.tween_callback(_show)


func _show() -> void:
	_burn(1.0 if SuburbTown.of(self).is_lit(lamp_id) else 0.0)


func _burn(level: float) -> void:
	_light.visible = level > 0.0
	_light.light_energy = energy * level
	_glow.emission_energy_multiplier = 2.6 * level
