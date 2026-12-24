class_name SuburbRadio
extends Prop
## The radio on the garage bench. It gets one station, about this street.

const LINES := 5

var on := false

var _next := 0
var _voice: Voice
var _static: AudioStreamPlayer3D
var _dial: StandardMaterial3D
var _handle: Interactable
var _pause := 0.0


func _ready() -> void:
	remember()
	rounded(Vector3(0.34, 0.2, 0.12), 0.025, Vector3(0, 0.1, 0), "#6f9a92 r0.35")
	rounded(Vector3(0.15, 0.14, 0.01), 0.004, Vector3(-0.075, 0.1, 0.06), "#e9e2cc r0.6")
	for i: int in 6:
		box(Vector3(0.13, 0.006, 0.004), Vector3(-0.075, 0.05 + 0.02 * i, 0.066), "#4a4038 r0.7")
	_dial = StandardMaterial3D.new()
	_dial.albedo_color = Color("#e9d9a8")
	_dial.emission_enabled = true
	_dial.emission = Color("#ffbc68")
	box(Vector3(0.12, 0.05, 0.006), Vector3(0.085, 0.14, 0.061), "light_panel").material_override = _dial
	box(Vector3(0.003, 0.045, 0.004), Vector3(0.07, 0.14, 0.066), "#b3322c r0.4")
	for x: float in [0.05, 0.12]:
		cylinder(0.018, 0.018, Vector3(x, 0.06, 0.066), "#e9e2cc r0.4").rotation.x = PI / 2.0
	tube([Vector3(0.14, 0.2, -0.04), Vector3(0.22, 0.5, -0.05)], 0.0025, "chrome")
	_handle = handle("", Vector3(0.38, 0.26, 0.18), Vector3(0, 0.12, 0), func(_player: Player) -> void: switch(not on))
	_static = loop("loop_suburb_static", Vector3(0, 0.1, 0.08), -26.0, 9.0)
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.1), -8.0)
	_voice.said.connect(func(_id: String) -> void: _pause = 3.5)
	switch(false, true)


func capture() -> Variant:
	return [on, _next]


func restore(state: Variant) -> void:
	_next = int(state[1]) % LINES
	switch(bool(state[0]), true)


func switch(now: bool, quiet := false) -> void:
	on = now
	if not quiet:
		sound("click", Vector3(0.1, 0.06, 0.07), -10.0)
	_handle.prompt = "Turn off the radio" if on else "Turn on the radio"
	_dial.emission_energy_multiplier = 1.2 if on else 0.0
	_static.playing = on
	_pause = 1.2
	if not on:
		_voice.quiet()
	set_process(on)


func _process(delta: float) -> void:
	if _voice.is_speaking():
		return
	_pause -= delta
	if _pause <= 0.0 and SuburbTown.of(self).distance_to_player(self) < 9.0:
		_pause = 60.0 # Until the line is over.
		_voice.speak("suburb/radio_%d" % (_next + 1))
		_next = (_next + 1) % LINES
