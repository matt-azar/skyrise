class_name CasinoSign
extends Prop
## A sign on a wall or hung from wires, with its origin at the middle of the bottom edge and
## its face toward +Z. "bulbs" has a border of bulbs, "neon" has glowing words in a tube
## frame, and "plain" is enamel.

@export_multiline var text := "THE DESERT COMET"
@export_multiline var small := ""
@export var width := 2.0
@export var height := 0.6
@export var style := "bulbs"
@export var board := "#7c1e26 r0.4"
@export var ink := Color("ffe2a4")
@export var font := "" ## The style's own unless given.
@export var letters := 0.0 ## Letter height in metres, or 0 to fill the board.
@export var chase := 0.0 ## Steps a second for bulbs that chase.
@export var both_sides := false ## Writes on the back too, for signs that hang in the open.

var _words: Array[Label3D] = []
var _bulbs: Array[CasinoBulbs] = []


func _ready() -> void:
	var neon := style == "neon"
	rounded(Vector3(width, height, 0.05), 0.02, Vector3(0, height / 2.0, 0.025), "#d9a441 r0.35 m0.6")
	for side: int in 2 if both_sides else 1:
		rounded(Vector3(width - 0.05, height - 0.05, 0.03), 0.012, Vector3(0, height / 2.0, 0.042 if side == 0 else 0.008), "#14121c r0.35" if neon else board)
		var face := pivot(Vector3(0, height / 2.0, 0.0605 if side == 0 else -0.0105))
		face.rotation.y = PI * side
		var used := font if not font.is_empty() else "neon" if neon else "sign"
		var lines := text.count("\n") + 1
		var room := height - (0.1 if style == "plain" else 0.16)
		var share := 0.68 if not small.is_empty() else 1.0
		var tall := letters if letters > 0.0 else room * share / lines / 1.15
		_write(face, text, tall, room * (1.0 - share) / 2.0, used, neon)
		if not small.is_empty():
			_write(face, small, room * 0.24, -room * 0.36, "sign_light", false)
		var half := Vector2(width / 2.0 - 0.035, height / 2.0 - 0.035)
		var corners := PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
		if style == "bulbs":
			_bulbs.append(CasinoBulbs.along(face, corners, 0.09, CasinoBulbs.AMBER, chase, 0.014, true))
		elif neon:
			var ring: Array[Vector3] = [corners[0], corners[1], corners[2], corners[3], corners[0]]
			tube(ring, 0.007, "#%s g2.4" % ink.to_html(false), face)


## Puts the sign out, or back on.
func shine(now: bool) -> void:
	for label: Label3D in _words:
		label.modulate = ink * (_glow(label) if now else 0.25)
	for row: CasinoBulbs in _bulbs:
		row.dim(1.0 if now else 0.0)


func _glow(label: Label3D) -> float:
	return 2.2 if label.has_meta(&"neon") else 1.0


func _write(face: Node3D, line: String, tall: float, y: float, with_font: String, neon: bool) -> void:
	var label := words(line, tall, Vector3(0, y, 0), ink, with_font, face)
	if neon:
		label.set_meta(&"neon", true)
		label.modulate = Color(ink.r * 2.2, ink.g * 2.2, ink.b * 2.2)
	label.shaded = not neon and style == "plain"
	fit(label, width - 0.2)
	_words.append(label)


## Makes a label smaller if it is wider than this. The label's own box is empty until the next
## frame, so the font is asked.
static func fit(label: Label3D, most: float) -> void:
	var used := label.font if label.font != null else ThemeDB.fallback_font
	var wide := used.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.font_size).x * label.pixel_size
	if wide > most:
		label.pixel_size *= most / wide
