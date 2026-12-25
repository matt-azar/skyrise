extends MoonControlDeck
## The west console: the lamps outside, the lights in here, and the weather,
## which is a dial that has not moved since 1966.

const READINGS: Array[String] = ["SOLAR FLARES: NONE", "SUN: 11 DEGREES UP", "GROUND IN SUN: 5 F", "GROUND IN SHADE: -240 F"]

var _floods: MoonControlToggle
var _beacon: MoonControlToggle
var _lights: MoonControlToggle
var _asked := 0
var _slot: Label3D


func _make() -> void:
	plate("OUTSIDE", Vector2(-0.4, 0.0), Vector2(0.46, 0.32))
	_floods = MoonControlToggle.add(self, panel, "FLOODLIGHTS", Vector3(-0.5, 0.01, 0.006), false, func(on: bool) -> void:
		if net != null:
			net.set_outside(on, net.beacon))
	_beacon = MoonControlToggle.add(self, panel, "BEACON", Vector3(-0.3, 0.01, 0.006), true, func(on: bool) -> void:
		if net != null:
			net.set_outside(net.floods, on))
	plate("INSIDE", Vector2(-0.07, 0.0), Vector2(0.16, 0.32))
	_lights = MoonControlToggle.add(self, panel, "ROOM", Vector3(-0.07, 0.01, 0.006), true, func(on: bool) -> void:
		if net != null:
			net.set_lights(on))
	plate("CONDITIONS", Vector2(0.33, 0.0), Vector2(0.6, 0.32))
	var pressure := MoonControlMeter.add(self, panel, "PRESSURE", Vector3(0.12, 0.02, 0.006))
	pressure.point(0.0)
	var radiation := MoonControlMeter.add(self, panel, "RADIATION", Vector3(0.26, 0.02, 0.006))
	radiation.point(0.08)
	rounded(Vector3(0.24, 0.05, 0.008), 0.003, Vector3(0.49, 0.045, 0.008), "#101112 r0.5", panel)
	_slot = words(READINGS[0], 0.0125, Vector3(0.49, 0.045, 0.0135), Color("ffc070"), "terminal", panel)
	cylinder(0.022, 0.02, Vector3(0.49, -0.045, 0.012), "#d2571e r0.5", panel).rotation.x = PI / 2.0
	words("NEXT", 0.0165, Vector3(0.49, -0.085, 0.008), Color("eef0ea"), "sign", panel)
	handle("Show the next reading", Vector3(0.12, 0.1, 0.07), Vector3(0.49, -0.05, 0.03), func(_who: Player) -> void:
		_asked += 1
		sound("moon_control_detent", PANEL_AT)
		_slot.text = READINGS[_asked % READINGS.size()], panel).name = "Reading"


func _on_changed(_what: StringName) -> void:
	_floods.flip(net.floods)
	_beacon.flip(net.beacon)
	_lights.flip(net.lights)
