extends Prop
## The bass amplifier. With it on, the bass comes out of here, and louder.

var on := true

var _hum: AudioStreamPlayer3D
var _jewel: StandardMaterial3D
var _tubes: StandardMaterial3D
var _switch: Node3D
var _handle: Interactable


func _ready() -> void:
	add_to_group(&"live_amp")
	remember()
	_jewel = StandardMaterial3D.new()
	_jewel.albedo_color = Color("5a1c10")
	_jewel.emission_enabled = true
	_jewel.emission = Color("ff3a1c")
	ball(0.012, Vector3(0.24, 0.655, 0.172), "chrome").material_override = _jewel
	_tubes = StandardMaterial3D.new()
	_tubes.albedo_color = Color("402010")
	_tubes.emission_enabled = true
	_tubes.emission = Color("ff8a30")
	for i: int in 3:
		cylinder(0.013, 0.06, Vector3(-0.1 + i * 0.1, 0.725, -0.1), "chrome").material_override = _tubes
	_switch = pivot(Vector3(0.18, 0.655, 0.166))
	cylinder(0.004, 0.024, Vector3(0, 0, 0.012), "chrome", _switch).rotation.x = PI / 2.0
	_hum = loop("loop_radio_amp", Vector3(0, 0.35, 0.1), -31.0, 5.0)
	_handle = handle("", Vector3(0.62, 0.14, 0.12), Vector3(0, 0.655, 0.16), func(_player: Player) -> void:
		sound("button", Vector3(0.18, 0.65, 0.15), -10.0, 0.8)
		switch(not on))
	switch(true)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	switch(bool(state))


func switch(now: bool) -> void:
	on = now
	_handle.prompt = "Switch the amplifier " + ("off" if on else "on")
	_switch.rotation.x = -0.45 if on else 0.45
	_jewel.emission_energy_multiplier = 2.0 if on else 0.0
	_tubes.emission_energy_multiplier = 1.4 if on else 0.0
	if on:
		_hum.play()
	else:
		_hum.stop()
