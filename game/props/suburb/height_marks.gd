class_name SuburbHeightMarks
extends Prop
## Pencil marks where a family has measured a child. The player can be measured
## too.

const MARKS: Array[Array] = [["Sam, 4", 0.98], ["Sam, 5", 1.06], ["Sam, 6", 1.13], ["Ivy", 1.19], ["Sam, 8", 1.27], ["Sam, 9", 1.33], ["Sam, 11", 1.44], ["Sam, 12", 1.5]]

var measured := 0

var _yours: Node3D


func _ready() -> void:
	remember()
	box(Vector3(0.09, 2.36, 0.012), Vector3(0, 1.18, 0.006), "#f3f0e7 r0.5")
	for row: Array in MARKS:
		_mark(String(row[0]), float(row[1]), Color("#4a4c55"))
	_yours = _mark("You", 1.752, Color("#7a2a22"), 1.0)
	handle("Stand against the wall", Vector3(0.36, 1.5, 0.12), Vector3(0, 1.4, 0.05), func(_player: Player) -> void: measure())
	_show()


func capture() -> Variant:
	return measured


func restore(state: Variant) -> void:
	measured = mini(int(state), 1)
	_show()


func measure() -> void:
	measured = 1
	sound("suburb_pencil", Vector3(0, 1.75, 0.1), -6.0)
	Captions.say(self, "You mark your height. It is 5 feet 9.")
	_show()


func _show() -> void:
	_yours.visible = measured > 0


func _mark(text: String, high: float, color: Color, side := -1.0) -> Node3D:
	var mark := pivot(Vector3(0, high, 0.0125))
	box(Vector3(0.05, 0.0025, 0.001), Vector3(side * 0.018, 0, 0), color.to_html(false).insert(0, "#") + " r0.9", mark)
	var said := words(text, 0.036, Vector3(side * 0.064, 0.002, -0.006), color, "hand", mark)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if side < 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	return mark
