class_name HospitalChildrenCarePlaster
extends HospitalChildrenCare
## The giraffe's neck will not stay up. Lift it, wind it in plaster, and sign it.

enum Stage { LIFT, WIND, SET, SIGN }

const LIFT_SECONDS := 1.3
const WIND_SECONDS := 4.5

var stage := Stage.LIFT
var pen := 0

var _up := 0.0
var _is_held := false
var _is_drawing := false
var _slap := 0.0
var _roll: Node3D


func begin() -> void:
	_roll = Node3D.new()
	add_child(_roll)
	part(Blocks.cylinder_mesh(Vector3(0.045, 0.03, 0.045), "#efe9da r0.95"), Vector3.ZERO, _roll)
	part(Blocks.cylinder_mesh(Vector3(0.012, 0.031, 0.012), "#c9b48a r0.9"), Vector3.ZERO, _roll)
	_roll.hide()
	toy.plaster().show_wrapped(0.0)


func hint() -> String:
	return ["Hold the button or [E]  Lift the head", "Hold the button or [E]  Wind the plaster", "It is setting", "Hold the mouse to write      [A] [D]  Pen      [E]  Done"][stage]


func press(down: bool, by_hand: bool) -> void:
	_is_held = down
	if stage != Stage.SIGN:
		return
	if by_hand:
		_is_drawing = down
		if down:
			_mark(true)
	elif down:
		sign_off()


func aimed(from: Vector3, way: Vector3) -> void:
	_from = from
	_way = way
	if _is_drawing:
		_mark(false)


func step(way: int) -> void:
	if stage == Stage.SIGN:
		pen = posmod(pen + way, HospitalChildrenCast.PENS.size())
		say(["Blue ink.", "Red ink.", "Black ink.", "Green ink."][pen])


func tick(delta: float) -> void:
	match stage:
		Stage.LIFT:
			_up = clampf(_up + (delta if _is_held else -delta * 0.6) / LIFT_SECONDS, 0.0, 1.0)
			toy.lean(1.0 - smoothstep(0.0, 1.0, _up))
			if _up >= 1.0:
				_go(Stage.WIND)
				say("Nurse Bell has a brick for him to rest his chin on. Now the plaster.")
				_roll.show()
				_show_roll()
		Stage.WIND:
			if not _is_held:
				return
			toy.cast.show_wrapped(toy.cast.wrapped + delta / WIND_SECONDS)
			_show_roll()
			_slap -= delta
			if _slap <= 0.0:
				_slap = 0.62
				sound(P + "slap", toy.cast.position, -7.0, randf_range(0.9, 1.1))
			if toy.cast.wrapped >= 1.0:
				_go(Stage.SET)
				_roll.hide()
				say("Now nobody move. Least of all him.")
				await get_tree().create_timer(2.4, false).timeout
				if stage == Stage.SET:
					sound(P + "knock", toy.cast.position, -6.0)
					say("Hard as a teacup. Sign it.")
					_go(Stage.SIGN)


## Done writing.
func sign_off() -> void:
	toy.signature = toy.cast.strokes.duplicate(true)
	finish(String(HospitalChildrenToy.about("giraffe").fits) if not toy.signature.is_empty() else "You leave it blank. He says it is very modern.")


var _from := EYE
var _way := Vector3.FORWARD


func _mark(starts: bool) -> void:
	toy.cast.draw(toy.cast.spot(_from, _way), pen, starts)
	if starts:
		sound(P + "pen", toy.cast.position, -14.0, randf_range(0.9, 1.15))


func _go(next: Stage) -> void:
	stage = next
	_is_held = false
	_is_drawing = false
	renew_hint()


func _show_roll() -> void:
	var out := toy.cast.edge()
	_roll.position = toy.cast.position + out + Vector3(out.x, 0, out.z).normalized() * 0.014
	_roll.rotation.y = -toy.cast.wrapped * 40.0
