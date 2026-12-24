class_name SuburbHeightMarks
extends Prop
## Pencil marks where a family has measured a child, up to the ceiling and
## apparently past it. The player can be measured too, and has been before.

const MARKS: Array[Array] = [["Sam, 4", 0.98], ["Sam, 5", 1.06], ["Sam, 6", 1.13], ["Ivy", 1.19], ["Sam, 8", 1.27], ["Sam, 9", 1.36], ["Sam, 11", 1.55], ["Sam, 12", 1.78], ["Sam, 12", 1.96], ["Sam, 12", 2.17], ["Sam, 12", 2.34]]

var measured := 0

var _yours: Array[Node3D] = []


func _ready() -> void:
	remember()
	box(Vector3(0.09, 2.36, 0.012), Vector3(0, 1.18, 0.006), "#f3f0e7 r0.5")
	for row: Array in MARKS:
		_mark(String(row[0]), float(row[1]), Color("#4a4c55"))
	for i: int in 3:
		var mark := _mark("You" if i == 0 else "You, again", 1.752 + 0.004 * i, Color("#7a2a22"), 1.0)
		_yours.append(mark)
	handle("Stand against the wall", Vector3(0.36, 1.5, 0.12), Vector3(0, 1.4, 0.05), func(_player: Player) -> void: measure())
	_show()


func capture() -> Variant:
	return measured


func restore(state: Variant) -> void:
	measured = int(state)
	_show()


func measure() -> void:
	measured = mini(measured + 1, 3)
	sound("suburb_pencil", Vector3(0, 1.75, 0.1), -6.0)
	Captions.say(self, "Same as last time." if measured > 1 else "There is a mark here already.")
	_show()


func _show() -> void:
	for i: int in 3:
		_yours[i].visible = i < measured


func _mark(text: String, high: float, color: Color, side := -1.0) -> Node3D:
	var mark := pivot(Vector3(0, high, 0.0125))
	box(Vector3(0.05, 0.0025, 0.001), Vector3(side * 0.018, 0, 0), color.to_html(false).insert(0, "#") + " r0.9", mark)
	var said := words(text, 0.026, Vector3(side * 0.058, 0.002, -0.006), color, "hand", mark)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if side < 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	return mark
