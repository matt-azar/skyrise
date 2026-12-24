extends Prop
## The equipment rack's monitor selector. It listens in on the station's lines.

const LINES: Array[Array] = [
	["PROGRAM", "Program. What goes out."],
	["OFF AIR", "Off air. What comes back. It's a little ahead of what goes out."],
	["LINE 3", "Line 3. A dial tone, in no hurry."],
	["LINE 4", "Line 4. Not connected. It stops humming when you listen."],
]
const KNOB := Vector3(0.0, 1.25, 0.292)

var line := 0

var _knob: Node3D
var _label: Label3D
var _needle: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_knob = pivot(KNOB)
	cylinder(0.03, 0.022, Vector3(0, 0, 0.008), "#1c1a18 r0.4", _knob).rotation.x = PI / 2.0
	cylinder(0.022, 0.012, Vector3(0, 0, 0.022), "#c9b48a r0.3 m0.7", _knob).rotation.x = PI / 2.0
	box(Vector3(0.004, 0.02, 0.003), Vector3(0, 0.012, 0.029), "#b8532a r0.4", _knob)
	_label = words("", 0.026, KNOB + Vector3(0.14, 0, 0.002), Color("#ffb04a"), "terminal")
	_needle = pivot(KNOB + Vector3(-0.145, -0.022, 0.004))
	box(Vector3(0.002, 0.045, 0.001), Vector3(0, 0.022, 0), "#1a1208 r0.5", _needle)
	_handle = handle("", Vector3(0.46, 0.12, 0.08), KNOB + Vector3(0, 0, 0.02), func(_player: Player) -> void:
		line = (line + 1) % LINES.size()
		sound("radio_deck_switch", KNOB, -10.0)
		sound("radio_ctl_static", KNOB, -18.0, [1.0, 1.15, 0.7, 0.45][line])
		Captions.say(self, LINES[line][1])
		_show())
	_show()


func _show() -> void:
	_knob.rotation.z = 0.9 - line * 0.6
	_label.text = LINES[line][0]
	_needle.rotation.z = [-0.2, -0.45, 0.35, 0.8][line]
	_handle.prompt = "Monitor: " + String(LINES[line][0]).to_lower()


func capture() -> Variant:
	return line


func restore(state: Variant) -> void:
	line = int(state)
	_show()
