class_name SuburbLantern
extends Prop
## A street lamp, or with `porch` the lantern beside a door. The town lights it.
## The street lamp can be thumped, which does what it always does.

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
		at = Vector3(0, 0, 0.13)
		rounded(Vector3(0.1, 0.16, 0.02), 0.006, Vector3(0, 0.02, 0.01), "#22242a r0.5")
		tube([Vector3(0, 0.08, 0.02), Vector3(0, 0.15, 0.06), Vector3(0, 0.14, 0.13)], 0.008, "#22242a r0.5")
	else:
		lathe([Vector2(0.11, 0), Vector2(0.11, 0.05), Vector2(0.07, 0.1), Vector2(0.055, 0.5), Vector2(0.036, 0.56), Vector2(0.03, _high - 0.2), Vector2(0.05, _high - 0.17), Vector2(0.05, _high - 0.14)], Vector3.ZERO, "#22242a r0.5")
		tube([Vector3(-0.24, _high - 0.5, 0), Vector3(0.24, _high - 0.5, 0)], 0.012, "#22242a r0.5")
	var glass := lathe([Vector2(0.045, -0.12), Vector2(0.085, 0.06), Vector2(0.085, 0.07)], at, "light_panel")
	glass.material_override = _glow
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.visibility_range_end = 0.0
	lathe([Vector2(0.115, 0.07), Vector2(0.105, 0.085), Vector2(0.03, 0.17), Vector2(0.012, 0.18), Vector2(0.012, 0.22), Vector2(0.0, 0.225)], at, "#22242a r0.5").visibility_range_end = 0.0
	for i: int in 4:
		var way := Vector3(1, 0, 0).rotated(Vector3.UP, TAU * (i + 0.5) / 4.0)
		tube([at + way * 0.05 + Vector3(0, -0.12, 0), at + way * 0.09 + Vector3(0, 0.07, 0)], 0.005, "#22242a r0.5")
	_light = lamp(at + (Vector3(0, -0.05, 0.12) if porch else Vector3(0, -0.02, 0)), Color("#ffbd74"), energy, reach)
	if not porch:
		handle("Thump the lamp post", Vector3(0.22, 1.2, 0.22), Vector3(0, 1.0, 0), func(_player: Player) -> void: thump())
	var town := SuburbTown.of(self)
	town.enlist(lamp_id, self)
	town.lamp_turned.connect(func(id: String, _on: bool) -> void:
		if id == lamp_id:
			_show())
	_show()


## It goes dark, thinks about it and lights again, or the other way around.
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
