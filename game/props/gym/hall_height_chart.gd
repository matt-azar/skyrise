extends Prop
## A height chart with the names of the children's class, year by year. Everyone
## on it grows but one. The player can be measured too.

const FOOT := 0.3048
const EXPECTED := 1.8

## Name, color, side of the ruler, and each height in feet with its date.
const CHILDREN: Array[Dictionary] = [
	{"name": "Peggy", "ink": "e4572e", "x": -0.2, "marks": [[3.42, "Sept '74"], [3.71, "'75"], [4.02, "'76"], [4.5, "'78"], [5.13, "'81"]]},
	{"name": "Luis", "ink": "1f57b8", "x": 0.2, "marks": [[3.3, "Sept '74"], [3.58, "'75"], [4.12, "'77"], [4.86, "'80"], [5.72, "'83"]]},
	{"name": "Bea T.", "ink": "3f8f5f", "x": -0.2, "marks": [[3.56, "'75"], [3.87, "'76"], [4.32, "'78"], [4.76, "'80"]]},
	{"name": "Marcus", "ink": "8a5a2a", "x": 0.2, "marks": [[3.86, "'76"], [4.37, "'78"], [4.61, "'79"], [5.33, "'82"]]},
]

var measured := false

var _yours: Node3D
var _slider: Node3D


func _ready() -> void:
	remember()
	for half: int in range(4, 13):
		var y := half * FOOT / 2.0 * 1.0
		if half % 2 == 0:
			_ink(str(half / 2), 0.085, Vector3(0, y + 0.047, 0.0135), Color("1c2b4a"), "bold")
	for child: Dictionary in CHILDREN:
		for mark: Array in child.marks:
			_mark(child.name + "  " + mark[1], child.x, float(mark[0]) * FOOT, Color(child.ink))
	# One line, gone over again and again.
	var ivy := 3.92 * FOOT
	_mark("Ivy  Sept '74", -0.2, ivy, Color("5a4a8a"))
	for i: int in 6:
		_ink(["'75", "'76", "'78", "'81", "'86", "'94"][i], 0.03, Vector3(-0.31 + 0.052 * i, ivy - 0.022, 0.0135), Color("5a4a8a"), "hand").rotation.z = 0.05 * sin(i * 2.0)
	_yours = pivot(Vector3.ZERO)
	_yours.hide()
	_mark("You", 0.2, EXPECTED, Color("1d1f24"), _yours)
	_slider = pivot(Vector3(0, 1.93, 0))
	rounded(Vector3(0.12, 0.03, 0.2), 0.008, Vector3(0, 0, 0.11), "maple", _slider)
	handle("Stand against it", Vector3(0.7, 1.7, 0.06), Vector3(0, 1.1, 0.03), _measure)


func capture() -> Dictionary:
	return {"measured": measured}


func restore(state: Dictionary) -> void:
	measured = bool(state.measured)
	_yours.visible = measured


func _ink(text: String, height: float, at: Vector3, color: Color, font: String, parent: Node3D = self) -> Label3D:
	var label := words(text, height, at, color, font, parent)
	label.visibility_range_end = 7.0
	return label


func _mark(text: String, x: float, y: float, color: Color, parent: Node3D = self) -> void:
	var line := box(Vector3(0.2, 0.0035, 0.001), Vector3(x, y, 0.013), "#%s r0.8" % color.to_html(false), parent)
	line.visibility_range_end = 9.0
	_ink(text, 0.036, Vector3(x, y + 0.021, 0.0135), color, "hand", parent)


func _measure(player: Player) -> void:
	sound("gym_hall_wood", Vector3(0, 1.8, 0.1), -8.0)
	var slide := create_tween().set_trans(Tween.TRANS_SINE)
	slide.tween_property(_slider, "position:y", EXPECTED + 0.017, 0.5)
	slide.tween_interval(1.6)
	slide.tween_property(_slider, "position:y", 1.93, 0.6)
	Captions.say(player, "Five feet eleven." if not measured else "Five feet eleven. No change.", 3.0)
	measured = true
	_yours.show()
	fact("gym_height")
