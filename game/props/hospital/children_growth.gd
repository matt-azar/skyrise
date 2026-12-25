class_name HospitalChildrenGrowth
extends HospitalChildrenProp
## A board that measures children against a giraffe. The heights of patients are marked
## on it in pencil, with the year. Ivy's three years are all on one line. The origin is
## on the ground, at the wall.

const BOARD := Vector2(0.32, 1.6)
const FOOT := 0.2
const FRONT := 0.022
const YOU := 70.0 # Inches.
const MARKS: Array[Array] = [[64.0, "W. Bell"], [47.0, "Tommy 1951"], [44.5, "Tommy 1950"], [41.0, "Ivy 1949, 1950, 1951"], [38.5, "Ruth 1951"], [35.5, "Ruth 1950"],
	[31.0, "Otto"], [20.5, "Miss Longworth"], [13.5, "Mr. Ambrose"]]

var is_marked := false

var _yours: Node3D
var _slide: Node3D


func _ready() -> void:
	remember()
	rounded(Vector3(BOARD.x + 0.03, BOARD.y + 0.03, 0.02), 0.006, Vector3(0, FOOT + BOARD.y / 2.0, 0.01), "hospital_birch")
	part(quad(BOARD, Rect2(0, 0, 1, 1), picture("growth.png", 0.55, 0.05)), Vector3(0, FOOT + BOARD.y / 2.0, 0.0206))
	for i: int in MARKS.size():
		_mark(self, float(MARKS[i][0]), MARKS[i][1], -0.09 if i % 2 else -0.075, "2a2622")
	_slide = pivot(Vector3(0, FOOT + BOARD.y - 0.04, 0))
	rounded(Vector3(0.3, 0.02, 0.14), 0.006, Vector3(0, 0, 0.09), "#17307f r0.25", _slide)
	_yours = pivot(Vector3.ZERO)
	_mark(_yours, YOU, "You", 0.0, "22459c")
	_yours.hide()
	handle("Measure yourself", Vector3(0.36, 1.2, 0.1), Vector3(0, 1.2, 0.05), func(_by: Player) -> void: measure())


func capture() -> Variant:
	return is_marked


func restore(state: Variant) -> void:
	is_marked = state if state is bool else false
	_yours.visible = is_marked


func measure() -> void:
	is_marked = true
	sound(P + "scale", Vector3(0, 1.7, 0.1), -10.0, 0.8)
	var tween := create_tween()
	tween.tween_property(_slide, "position:y", YOU * 0.0254 + 0.012, 0.35)
	tween.tween_callback(sound.bind(P + "pen", Vector3(0, 1.7, 0.1), -8.0))
	tween.tween_callback(_yours.show)
	say("5 feet 10 inches.")


func _mark(parent: Node3D, inches: float, who: String, x: float, color: String) -> void:
	var high := inches * 0.0254
	box(Vector3(0.12, 0.002, 0.0006), Vector3(x + 0.02, high, FRONT - 0.001), "#%s r0.9" % color, parent)
	var label := words(who, 0.021, Vector3(x + 0.02, high + 0.012, FRONT), Color(color), "hand", parent)
	label.visibility_range_end = 5.0
