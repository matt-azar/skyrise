extends Prop
## A rotary card file. Everybody the desk ever calls is in it.

var _at := 0
var _top: Node3D
var _station: PropStation
var _turning := false


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var knob := cylinder(0.02, 0.018, Vector3(side * 0.072, 0.075, 0), "#17181a r0.3")
		knob.rotation.z = PI / 2.0
	_top = _make_card(_at)
	_station = station("Look through the card file", "[A] [D]  Turn the cards      [Esc]  Done", Vector3(0.18, 0.18, 0.16), Vector3(0, 0.09, 0), Vector3(0, 0.3, 0.26), Vector3(0, 0.12, 0.0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right") or (event is InputEventKey and event.is_action_pressed(&"fire")):
			flip(1)
		elif event.is_action_pressed(&"left"):
			flip(-1))


func names() -> Array:
	return NewsDesk.data().rolodex


## The name on the card in front.
func showing() -> String:
	return names()[_at][0]


func flip(step: int) -> void:
	if _turning:
		return
	_turning = true
	sound("tv_flick", Vector3(0, 0.1, 0), -8.0, randf_range(0.9, 1.15))
	_at = posmod(_at + step, names().size())
	var old := _top
	_top = _make_card(_at)
	_top.rotation.x = 0.95 if step < 0 else -1.6
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(old, "rotation:x", 1.3 if step > 0 else -1.6, 0.16)
	tween.tween_property(_top, "rotation:x", 0.0, 0.16)
	tween.chain().tween_callback(func() -> void:
		old.queue_free()
		_turning = false)


func capture() -> Variant:
	return _at


func restore(state: Variant) -> void:
	_at = int(state) % names().size()
	_top.queue_free()
	_top = _make_card(_at)


func _make_card(which: int) -> Node3D:
	var root := pivot(Vector3(0, 0.075, 0.006))
	var card: Array = names()[which]
	var body := pivot(Vector3(0, 0.078, 0.012), root)
	body.rotation.x = -0.25
	box(Vector3(0.115, 0.068, 0.0008), Vector3.ZERO, "#efe8d6 r0.8", body)
	box(Vector3(0.034, 0.012, 0.0008), Vector3(-0.036 + (which % 4) * 0.024, 0.04, 0), "#c9652a r0.6", body)
	words(String(card[0]).left(1), 0.011, Vector3(-0.036 + (which % 4) * 0.024, 0.04, 0.0006), Color("f3ead3"), "bold", body)
	for part: Array in [[card[0], 0.0115, 0.019, "typed"], [card[1], 0.0098, 0.0, "hand"], [card[2], 0.0115, -0.02, "typed"]]:
		var label := words(part[0], part[1], Vector3(-0.052, part[2], 0.0008), Color("26241f") if part[3] == "typed" else Color("25356b"), part[3], body)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.visibility_range_end = 4.0
	return root
