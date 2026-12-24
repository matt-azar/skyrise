class_name HauntedSleepWardrobe
extends HauntedSleep
## Adelaide's wardrobe. Mourning clothes, and room for one. Hide in it with the
## doors nearly shut, and somebody crosses the room outside.

const LEAF := Vector3(0.68, 1.86, 0.03)
const FRONT := 0.6
const CRACK := 0.93 ## How wide the doors look from inside, so light comes between them.
const EYE := Vector3(0, 1.52, 0.27)

var _doors: Array[Moving] = []
var _hinges: Array[Node3D] = []
var _hide: PropStation
var _walker: HauntedGhost
var _time := -1.0
var _step := 0.0
var _was_open: Array[bool] = []
var _slide := 0.0


func _ready() -> void:
	remember()
	_hang_clothes()
	for side: float in [-1.0, 1.0]:
		var leaf := door(Vector3(side * 0.69, 1.17, FRONT - 0.015), LEAF, -side, "the wardrobe", "haunted_wood", 112.0)
		for row: Array in [[-0.52, 0.62], [0.36, 0.96]]: # Two sunk panels with a brass line.
			rounded(Vector3(0.48, row[1], 0.012), 0.005, Vector3(-side * 0.34, row[0], 0.016), "haunted_wood", leaf)
			box(Vector3(0.5, float(row[1]) + 0.02, 0.003), Vector3(-side * 0.34, row[0], 0.0155), "haunted_brass", leaf)
		lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.007, 0.008), Vector2(0.007, 0.02), Vector2(0.018, 0.03), Vector2(0.014, 0.042), Vector2(0, 0.045)] as Array[Vector2], Vector3(-side * 0.63, 0.0, 0.015), "haunted_brass", leaf).rotation.x = PI / 2.0
		_hinges.append(leaf)
		_doors.append(moving[-1])
	_hide = station("Hide in the wardrobe", "A and D lean     It is best to wait", Vector3(0.9, 1.5, 0.3), Vector3(0, 1.1, 0.3), EYE, EYE + Vector3(0, -0.03, 1))
	_hide.field_of_view = 52.0
	_hide.began.connect(_on_hidden)
	_hide.finished.connect(_on_found)
	for one: Moving in _doors:
		one.changed = func(_now: bool, _instant: bool) -> void:
			allow(_hide, _doors.any(func(other: Moving) -> bool: return other.is_open) or _hide.in_use())
	allow(_hide, false)
	_walker = HauntedGhost.add_to(self, "stranger")
	set_process(false)


func _hang_clothes() -> void:
	var rail := pivot(Vector3.ZERO)
	tube([Vector3(-0.68, 1.98, 0.3), Vector3(0.68, 1.98, 0.3)] as Array[Vector3], 0.012, "haunted_brass", rail)
	for i: int in 6:
		var x := -0.6 + 0.1 * i if i < 4 else 0.34 + 0.13 * i - 0.52
		var paint: String = ["haunted_velvet_black", "#17141a r0.9", "haunted_velvet_plum", "#262029 r0.95", "haunted_velvet_black", "#5c5560 r0.95"][i]
		tube([Vector3(x, 1.98, 0.3), Vector3(x, 1.93, 0.3)] as Array[Vector3], 0.003, "haunted_iron", rail)
		part(folded([Vector2(0.24, 0.0), Vector2(0.2, 0.5), Vector2(0.16, 0.95), Vector2(0.15, 1.2), Vector2(0.17, 1.36), Vector2(0.06, 1.46)] as Array[Vector2],
				Vector2(0.24, 0.95), 7, 0.12, cloth(paint)), Vector3(x, 0.46, 0.3), rail)
	fuse(rail)


func _on_hidden() -> void:
	_was_open.assign(_doors.map(func(one: Moving) -> bool: return one.is_open))
	for i: int in 2:
		_doors[i].handle.enabled = false
		create_tween().tween_property(_hinges[i], "rotation:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
		_hinges[i].scale.x = CRACK
	sound("door_close", Vector3(0, 1.2, FRONT), -14.0, 1.2)
	_time = 0.0
	_slide = 0.0
	set_process(true)


func _on_found() -> void:
	set_process(false)
	_walker.fade(0.6)
	for i: int in 2:
		_hinges[i].scale.x = 1.0
		_doors[i].handle.enabled = true
		move(_doors[i], _was_open[i])
	if _time > 13.0:
		Captions.say(self, "The room is empty. The rug is dented, in a line, all the way across.")


## Only while the player hides.
func _process(delta: float) -> void:
	_slide = move_toward(_slide, _hide.stick().x * 0.14, delta * 0.3)
	var breath := 0.004 * sin(Time.get_ticks_msec() / 700.0)
	_hide.view.position = EYE + Vector3(_slide, breath, 0) - _hide.position
	var before := _time
	_time += delta
	if before < 3.0 and _time >= 3.0:
		_walker.position = Vector3(-2.7, 0, 1.75)
		_walker.rotation.y = PI / 2.0
		_walker.appear(1.5, 0.9)
		_walker.glide(Vector3(0.05, 0, 1.75), 5.0)
		if house() != null:
			house().gutter(to_global(Vector3(0, 1, 2)), 5.0, 6.0)
	elif is_restless() and before < 8.6 and _time >= 8.6: # It has thought of the wardrobe.
		create_tween().tween_property(_walker, "rotation:y", PI, 1.6).set_trans(Tween.TRANS_SINE)
	elif is_restless() and before < 10.4 and _time >= 10.4:
		_walker.glide(Vector3(0.03, 0, 1.15), 2.2)
	elif before < 13.4 and _time >= 13.4: # And of something else.
		create_tween().tween_property(_walker, "rotation:y", PI / 2.0, 0.9)
		_walker.glide(Vector3(1.75, 0, 1.75), 3.4)
		_walker.fade(3.6)
	var walks := (_time > 3.2 and _time < 7.8) or (_time > 13.6 and _time < 16.4)
	_step -= delta
	if walks and _step <= 0.0:
		_step = 0.78
		sound(A + "step", _walker.position, -8.0, randf_range(0.93, 1.05))
	if _time > 24.0: # And again, after a while.
		_time = -8.0
