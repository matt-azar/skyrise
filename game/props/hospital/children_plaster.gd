class_name HospitalChildrenPlaster
extends HospitalChildrenProp
## The plaster corner. Wind a cast on the wooden practice arm, or on your own, and
## write on it. The bench is the prop's boxes. Wet the roll, wind it, let it set.

enum Stage { DIP, WIND, SET, SIGN }

const TOP := 0.86
const SPOTS: Array[Vector3] = [Vector3(-0.08, TOP + 0.05, 0.02), Vector3(0.5, TOP + 0.05, 0.02)]
const NAMES: Array[String] = ["the practice arm", "your own arm"]
const CAST_FROM := 0.2
const CAST_LONG := 0.225
const WIND_SECONDS := 4.0
const BOWL := Vector3(0.21, TOP, -0.12)

## For the practice arm and yours: whether it is in plaster, and what is written on it.
var is_cast: Array[bool] = [false, false]
var stage := Stage.DIP
var which := 0
var pen := 0

var _stations: Array[PropStation] = []
var _arms: Array[Node3D] = []
var _casts: Array[HospitalChildrenCast] = []
var _roll: Node3D
var _is_held := false
var _is_drawing := false
var _slap := 0.0


func _ready() -> void:
	remember()
	for i: int in 2:
		var arm := pivot(SPOTS[i])
		model("arms", arm, [["wood", "yours"][i]])
		_arms.append(arm)
		var cast := HospitalChildrenCast.new()
		cast.length = CAST_LONG
		cast.radius_from = 0.0475
		cast.radius_to = 0.037
		arm.add_child(cast)
		cast.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.0435, CAST_FROM))
		_casts.append(cast)
		var place := station("Put %s in plaster" % NAMES[i], "", Vector3(0.24, 0.22, 0.56), SPOTS[i] + Vector3(0, 0.03, 0.02), SPOTS[i] + Vector3(0, 0.5, 0.4), SPOTS[i] + Vector3(0, 0.03, 0.03))
		place.name = ["Station", "OwnStation"][i]
		place.wants_mouse = true
		place.pressed.connect(_on_pressed)
		place.began.connect(_begin.bind(i))
		place.finished.connect(_end)
		_stations.append(place)
	_arms[1].hide()
	_roll = pivot(Vector3.ZERO)
	cylinder(0.024, 0.045, Vector3.ZERO, "#efe9da r0.95", _roll)
	cylinder(0.006, 0.046, Vector3.ZERO, "#c9b48a r0.9", _roll)
	_roll.hide()
	set_process(false)


func capture() -> Variant:
	return {"cast": is_cast, "marks": [_casts[0].strokes, _casts[1].strokes]}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	var were: Array = saved.get("cast", [false, false])
	var marks: Array = saved.get("marks", [[], []])
	for i: int in 2:
		is_cast[i] = bool(were[i])
		_casts[i].show_wrapped(1.0 if is_cast[i] else 0.0)
		_casts[i].restore_strokes(marks[i])
		_rename(i)


## Cuts the cast off again, along the top.
func cut_off() -> void:
	is_cast[which] = false
	_casts[which].show_wrapped(0.0)
	_casts[which].restore_strokes([])
	sound(P + "snip", SPOTS[which], -4.0, 0.7)
	say("Off it comes, in two halves." if which == 0 else "Off it comes. Your arm is as good as it ever was.")
	_rename(which)
	_go(Stage.DIP)


func _begin(i: int) -> void:
	which = i
	_is_held = false
	_is_drawing = false
	if i == 1:
		_arms[1].show()
		_arms[1].position = SPOTS[1] + Vector3(0, 0.02, 0.35)
		create_tween().tween_property(_arms[1], "position", SPOTS[1], 0.5).set_trans(Tween.TRANS_SINE)
		if not is_cast[1]:
			say("Nothing is wrong with it. That is the best time.")
	_go(Stage.SIGN if is_cast[i] else Stage.DIP)
	set_process(true)


func _end() -> void:
	set_process(false)
	_roll.hide()
	_is_held = false
	if not is_cast[which]:
		_casts[which].show_wrapped(0.0)
	if which == 1:
		_arms[1].hide()
		if is_cast[1]:
			say("It is under your sleeve now. Nobody will know.")
			var there := hospital()
			if there != null:
				there.remark("One arm in plaster. Nothing wrong with it.")


func _go(next: Stage) -> void:
	stage = next
	_is_held = false
	_roll.visible = stage == Stage.WIND
	_stations[which].say_hint(["Click or [E]  Wet the plaster", "Hold the button or [E]  Wind it on", "It is setting", "Hold the mouse to write      [A] [D]  Pen      [C]  Cut it off"][stage] + "      [Esc]  Leave")


func _on_pressed(event: InputEvent) -> void:
	var by_hand := event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if event is InputEventMouse and stage == Stage.SIGN:
		if by_hand:
			_is_drawing = event.is_pressed()
		if _is_drawing:
			var ray := pointer((event as InputEventMouse).position)
			_casts[which].draw(_casts[which].spot(ray[0] - SPOTS[which], ray[1]), pen, by_hand)
			if by_hand:
				sound(P + "pen", SPOTS[which], -14.0, randf_range(0.9, 1.15))
	elif (by_hand or event.is_action(&"fire") or event.is_action(&"interact")) and not event.is_echo():
		_is_held = event.is_pressed()
		if _is_held and stage == Stage.DIP:
			dip()
	elif stage == Stage.SIGN:
		if event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_C:
			cut_off()
		elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
			pen = posmod(pen + (1 if event.is_action_pressed(&"right") else -1), HospitalChildrenCast.PENS.size())
			say(["Blue ink.", "Red ink.", "Black ink.", "Green ink."][pen])


## Holds the roll under until the bubbles stop.
func dip() -> void:
	if stage != Stage.DIP or _roll.visible:
		return
	_roll.show()
	_roll.position = BOWL + Vector3(0, 0.22, 0)
	_roll.rotation = Vector3.ZERO
	var tween := create_tween()
	tween.tween_property(_roll, "position", BOWL + Vector3(0, 0.05, 0), 0.4)
	tween.tween_callback(sound.bind(P + "dip", BOWL, -4.0))
	tween.tween_interval(0.9)
	tween.tween_property(_roll, "position", BOWL + Vector3(0, 0.22, 0), 0.4)
	await tween.finished
	if _stations[which].in_use():
		_casts[which].restore_strokes([])
		_go(Stage.WIND)
		_show_roll()


func _process(delta: float) -> void:
	if stage != Stage.WIND or not _is_held:
		return
	var cast := _casts[which]
	cast.show_wrapped(cast.wrapped + delta / WIND_SECONDS)
	_show_roll()
	_slap -= delta
	if _slap <= 0.0:
		_slap = 0.55
		sound(P + "slap", SPOTS[which], -8.0, randf_range(0.9, 1.1))
	if cast.wrapped >= 1.0:
		_harden()


func _harden() -> void:
	is_cast[which] = true
	_rename(which)
	var arm := which
	_go(Stage.SET)
	say("Keep still. It gets warm, and then it gets proud of itself.")
	await get_tree().create_timer(2.4, false).timeout
	if stage == Stage.SET and which == arm and _stations[arm].in_use():
		sound(P + "knock", SPOTS[arm], -6.0)
		fact("hospital_children_plaster")
		_go(Stage.SIGN)


func _show_roll() -> void:
	var cast := _casts[which]
	var out := cast.edge()
	_roll.transform = Transform3D(cast.basis * Basis(Vector3.UP, -cast.wrapped * 40.0), SPOTS[which] + cast.transform * (out + Vector3(out.x, 0, out.z).normalized() * 0.016))


func _rename(i: int) -> void:
	_stations[i].prompt = ("Write on %s" if is_cast[i] else "Put %s in plaster") % NAMES[i]
