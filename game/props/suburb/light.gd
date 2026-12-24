class_name SuburbLight
extends Prop
## A ceiling lamp with its switch on the wall. The town turns it on and off by
## itself when nobody is looking.

@export var lamp_id := ""
## Where the switch is, from the lamp. The y counts from the floor.
@export var switch_at := Vector3(1, 1.2, 0)
@export var switch_yaw := 0.0
@export var height := 2.6
@export var energy := 1.1
@export var reach := 5.0
@export var kept := false ## Nobody but the player turns it off.
@export var bare := false ## A bulb on a cord, for the garage.

## What comes in through the windows, for each hour.
const DAY: Array[Array] = [["#e8cfd0", 0.3], ["#e4eefa", 0.65], ["#e6b8a8", 0.3], ["#6f86c8", 0.1], ["#8890a0", 0.03]]

var _light: OmniLight3D
var _day: OmniLight3D
var _glow: StandardMaterial3D
var _toggle: Node3D
var _switch: Interactable


func _ready() -> void:
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = Color("#fbf3e2")
	_glow.emission_enabled = true
	_glow.emission = Color("#ffd9a4")
	var shade: MeshInstance3D
	if bare:
		tube([Vector3(0, height, 0), Vector3(0, height - 0.4, 0)], 0.006, "#22211f r0.8")
		cylinder(0.022, 0.05, Vector3(0, height - 0.42, 0), "#22211f r0.6")
		shade = ball(0.04, Vector3(0, height - 0.48, 0), "light_panel")
	else:
		cylinder(0.09, 0.03, Vector3(0, height - 0.015, 0), "#e9e4d8 r0.4")
		shade = lathe([Vector2(0, -0.075), Vector2(0.1, -0.06), Vector2(0.155, -0.02), Vector2(0.16, 0.0)], Vector3(0, height - 0.03, 0), "light_panel")
		cylinder(0.012, 0.02, Vector3(0, height - 0.11, 0), "brass")
	shade.material_override = _glow
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.visibility_range_end = 0.0
	_light = lamp(Vector3(0, height - 0.3, 0), Color("#ffc88a"), energy, reach)
	_day = lamp(Vector3(0, height * 0.55, 0), Color.WHITE, 0.0, reach)
	_day.omni_attenuation = 0.6
	var plate := pivot(switch_at)
	plate.rotation.y = deg_to_rad(switch_yaw)
	rounded(Vector3(0.075, 0.118, 0.008), 0.003, Vector3(0, 0, 0.004), "#efe9dc r0.4", plate)
	_toggle = pivot(Vector3(0, 0, 0.008), plate)
	box(Vector3(0.012, 0.026, 0.014), Vector3(0, 0, 0.005), "#f8f4ea r0.35", _toggle)
	_switch = handle("Light", Vector3(0.16, 0.2, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		sound("switch", switch_at, -12.0)
		SuburbTown.of(self).turn_lamp(lamp_id, not SuburbTown.of(self).is_lit(lamp_id)), plate)
	var town := SuburbTown.of(self)
	if not kept:
		town.enlist(lamp_id, self)
	elif not town.lamps.has(lamp_id):
		town.lamps[lamp_id] = true
	town.lamp_turned.connect(func(id: String, _on: bool) -> void:
		if id == lamp_id:
			_show())
	town.hour_changed.connect(_let_in)
	_let_in(town.hour)
	_show()


func _let_in(hour: SuburbTown.Hour) -> void:
	_day.light_color = Color(String(DAY[hour][0]))
	_day.light_energy = DAY[hour][1]


func _show() -> void:
	var on := SuburbTown.of(self).is_lit(lamp_id)
	_light.visible = on
	_glow.emission_energy_multiplier = 1.5 if on else 0.0
	_toggle.rotation.x = deg_to_rad(-24.0 if on else 24.0)
	_switch.prompt = "Turn off the light" if on else "Turn on the light"
