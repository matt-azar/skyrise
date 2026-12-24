class_name HospitalChildrenGrowth
extends HospitalChildrenProp
## A board that measures children against a giraffe. The heights of patients are marked
## on it in pencil. Ivy's is always the same, one night after another, and there is a new
## one each time nobody looks. The origin is on the ground, at the wall.

const BOARD := Vector2(0.32, 1.6)
const FOOT := 0.2
const FRONT := 0.022
const MARKS: Array[Array] = [[64.0, "W. Bell, R.N."], [47.0, "Tommy, in socks"], [39.5, "Ruth"], [31.0, "Otto, end to end"], [20.5, "Miss Longworth"], [13.5, "Mr. Ambrose"]]
const IVY := 44.0 # Inches.
const NIGHTS: Array[String] = ["Mon.", "Tue.", "Wed.", "Thu.", "Fri.", "Sat.", "Sun."]
const MOST := 11
const FIRST := 5

var ivy := FIRST ## How many times she has been measured.
var is_marked := false

var _ivy: Node3D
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
	_ivy = pivot(Vector3.ZERO)
	_yours = pivot(Vector3.ZERO)
	_mark(_yours, 70.0, "You", 0.0, "22459c")
	_yours.hide()
	handle("Stand against the giraffe", Vector3(0.36, 1.2, 0.1), Vector3(0, 1.2, 0.05), func(_by: Player) -> void: measure())
	_show()
	_wait_for_her()


func capture() -> Variant:
	return {"ivy": ivy, "marked": is_marked}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	ivy = clampi(int(saved.get("ivy", FIRST)), FIRST, MOST)
	is_marked = bool(saved.get("marked", false))
	_show()


func measure() -> void:
	is_marked = true
	sound(P + "scale", Vector3(0, 1.7, 0.1), -10.0, 0.8)
	var tween := create_tween()
	tween.tween_property(_slide, "position:y", 70.0 * 0.0254 + 0.012, 0.35)
	tween.tween_callback(sound.bind(P + "pen", Vector3(0, 1.7, 0.1), -8.0))
	tween.tween_callback(_show)
	say("Five foot ten. The giraffe is taller, but only just, and it is sitting on the idea." if ivy < 8 else "Five foot ten, as before. You are in good company.")
	_wait_for_her()


var _is_waiting := false


## Another night's mark, once nobody could see it made.
func _wait_for_her() -> void:
	if _is_waiting or ivy >= MOST:
		return
	_is_waiting = true
	FloorManager.when_complete(func() -> void:
		var there := hospital()
		if there == null or not is_inside_tree():
			_is_waiting = false
			return
		await get_tree().create_timer(20.0, false).timeout
		if not is_instance_valid(there) or not is_inside_tree():
			return
		there.when_unseen(self, Vector3(0.4, IVY * 0.0254, 0.02), func() -> void:
			_is_waiting = false
			ivy = mini(ivy + 1, MOST)
			_show(), 2.5))


func _show() -> void:
	_yours.visible = is_marked
	for old: Node in _ivy.get_children():
		old.queue_free()
	var high := IVY * 0.0254
	for i: int in ivy: # In a row, off the board and along the wall.
		var x := -0.02 + i * 0.135 if i < 1 else 0.24 + (i - 1) * 0.15
		var out := 0.0215 if i < 1 else 0.004
		var line := box(Vector3(0.075, 0.0024, 0.0006), Vector3(x, high, out), "#22459c r0.9", _ivy)
		line.rotation.z = 0.01 * sin(i * 7.0)
		var label := words("Ivy\n" + NIGHTS[i % 7], 0.026, Vector3(x, high + 0.03, out + 0.001), Color("22459c"), "hand", _ivy)
		label.line_spacing = -22.0
		label.visibility_range_end = 5.0


func _mark(parent: Node3D, inches: float, who: String, x: float, color: String) -> void:
	var high := inches * 0.0254
	box(Vector3(0.12, 0.002, 0.0006), Vector3(x + 0.02, high, FRONT - 0.001), "#%s r0.9" % color, parent)
	var label := words(who, 0.021, Vector3(x + 0.02, high + 0.012, FRONT), Color(color), "hand", parent)
	label.visibility_range_end = 5.0
