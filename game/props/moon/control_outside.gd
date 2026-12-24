extends MoonControlDeck
## The west console: the lamps outside, the lights in here, and the weather,
## which is a dial that has not moved since 1966.

const FORTUNES: Array[String] = ["CLEAR.", "CLEAR AGAIN.", "NO WIND.", "CHANCE OF RAIN: NO.", "CLEAR UNTIL FURTHER NOTICE."]

var _floods: MoonControlToggle
var _beacon: MoonControlToggle
var _lights: MoonControlToggle
var _horn: MoonControlToggle
var _asked := 0
var _slot: Label3D


func _make() -> void:
	plate("OUTSIDE", Vector2(-0.4, 0.0), Vector2(0.46, 0.32))
	_floods = MoonControlToggle.add(self, panel, "FLOODLIGHTS", Vector3(-0.54, 0.01, 0.006), false, func(on: bool) -> void:
		if net != null:
			net.set_outside(on, net.beacon))
	_beacon = MoonControlToggle.add(self, panel, "BEACON", Vector3(-0.4, 0.01, 0.006), true, func(on: bool) -> void:
		if net != null:
			net.set_outside(net.floods, on))
	_horn = MoonControlToggle.add(self, panel, "HORN", Vector3(-0.26, 0.01, 0.006), false, func(on: bool) -> void:
		if on:
			Captions.say(self, "Somewhere outside, a horn is not making a sound.")
			get_tree().create_timer(1.2).timeout.connect(_horn.flip.bind(false)))
	words("no air. we did try. - Ed", 0.02, Vector3(-0.3, -0.115, 0.009), Color("ffe9a8"), "hand", panel)
	plate("INSIDE", Vector2(-0.07, 0.0), Vector2(0.16, 0.32))
	_lights = MoonControlToggle.add(self, panel, "ROOM", Vector3(-0.07, 0.01, 0.006), true, func(on: bool) -> void:
		if net != null:
			net.set_lights(on))
	plate("WEATHER", Vector2(0.33, 0.0), Vector2(0.6, 0.32))
	var wind := MoonControlMeter.add(self, panel, "WIND", Vector3(0.12, 0.02, 0.006))
	wind.point(0.0)
	var rain := MoonControlMeter.add(self, panel, "RAIN", Vector3(0.26, 0.02, 0.006))
	rain.point(0.0)
	rounded(Vector3(0.24, 0.05, 0.008), 0.003, Vector3(0.49, 0.045, 0.008), "#101112 r0.5", panel)
	_slot = words("CLEAR.", 0.017, Vector3(0.49, 0.045, 0.0135), Color("ffc070"), "terminal", panel)
	cylinder(0.022, 0.02, Vector3(0.49, -0.045, 0.012), "#d2571e r0.5", panel).rotation.x = PI / 2.0
	words("FORECAST", 0.0165, Vector3(0.49, -0.085, 0.008), Color("eef0ea"), "sign", panel)
	handle("Ask for the forecast", Vector3(0.12, 0.1, 0.07), Vector3(0.49, -0.05, 0.03), func(_who: Player) -> void:
		_asked += 1
		sound("moon_control_detent", PANEL_AT)
		_slot.text = FORTUNES[_asked % FORTUNES.size()]
		_slot.pixel_size = (0.017 if _slot.text.length() < 16 else 0.0125) / 64.0, panel).name = "Forecast"


func _on_changed(_what: StringName) -> void:
	_floods.flip(net.floods)
	_beacon.flip(net.beacon)
	_lights.flip(net.lights)
