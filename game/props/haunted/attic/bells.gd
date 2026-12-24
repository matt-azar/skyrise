class_name HauntedBells
extends HauntedAtticProp
## Six bells and their ropes. Ring a pattern from the board, stand clear, and
## the ringers nobody sees go on with it.
##
## The origin is on the ground in the middle of the ring of ropes. It tells the
## house "toll" {"bell", "at"} for each stroke.

const GROUP := &"haunted_bells"
const COUNT := 6
const RING := 1.05
const BELL_Y := 2.72
const SEMITONES: Array[int] = [9, 7, 5, 4, 2, 0] # A scale, from the treble down.
const NAMES: Array[String] = ["the treble", "the second", "the third", "the fourth", "the fifth", "the tenor"]
const PATTERNS: Dictionary[String, String] = {"123456": "Rounds", "135246": "Queens", "142536": "Tittums", "654321": "Backward"}
const PACE := 0.3

var rung := ""
var is_haunted := false ## The others are ringing.

var _ropes: Array[Node3D] = []
var _bells: Array[Node3D] = []
var _queue: Array[int] = [] # -1 is a rest.
var _wait := 0.0
var _heard: Dictionary[String, bool] = {}


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	for i: int in COUNT:
		var angle := TAU * i / COUNT + PI / 6.0
		var out := Vector3(sin(angle), 0, cos(angle))
		var big := lerpf(0.17, 0.27, i / 5.0)
		var bell := pivot(out * (RING + 0.12) + Vector3(0, BELL_Y + 0.42, 0))
		bell.rotation.y = angle
		_bells.append(bell)
		lathe([Vector2(big, -0.42), Vector2(big * 0.97, -0.4), Vector2(big * 0.78, -0.3), Vector2(big * 0.62, -0.16), Vector2(big * 0.55, -0.04), Vector2(big * 0.34, 0.02), Vector2(0, 0.03), Vector2(0, 0.01), Vector2(big * 0.5, -0.05), Vector2(big * 0.9, -0.42), Vector2(big, -0.42)] as Array[Vector2],
				Vector3(0, 0.0, 0), "#6e5a30 r0.4 m0.9", bell)
		rounded(Vector3(0.44, 0.09, 0.1), 0.02, Vector3(0, 0.07, 0), "haunted_wood", bell)
		tube([Vector3(0, -0.05, 0), Vector3(0, -0.36, 0)], 0.01, "haunted_iron", bell)
		ball(0.032, Vector3(0, -0.4, 0), "haunted_iron", bell)
		var wheel := pivot(Vector3(0.25, 0.05, 0), bell)
		wheel.rotation.z = PI / 2.0
		lathe([Vector2(0.27, -0.015), Vector2(0.295, -0.02), Vector2(0.28, 0), Vector2(0.295, 0.02), Vector2(0.27, 0.015), Vector2(0.27, -0.015)], Vector3.ZERO, "haunted_wood", wheel)
		for k: int in 3:
			box(Vector3(0.56, 0.02, 0.03), Vector3.ZERO, "haunted_wood", wheel).rotation.y = PI / 3.0 * k
		var rope := pivot(out * RING)
		_ropes.append(rope)
		cylinder(0.009, 2.4, Vector3(0, 2.05, 0), "#a08a5e r0.95", rope)
		lathe([Vector2(0.009, 1.2), Vector2(0.024, 1.24), Vector2(0.026, 1.4)], Vector3.ZERO, "#7a2430 r0.95", rope)
		lathe([Vector2(0.026, 1.4), Vector2(0.026, 1.56)], Vector3.ZERO, "#d8c9a4 r0.95", rope)
		lathe([Vector2(0.026, 1.56), Vector2(0.024, 1.72), Vector2(0.009, 1.77)], Vector3.ZERO, "#2a3a6a r0.95", rope)
		tube([Vector3(0, 1.22, 0), Vector3(0, 0.8, 0), Vector3(0.03, 0.62, 0), Vector3(0.05, 0.7, 0.01), Vector3(0.02, 0.86, 0.01)], 0.009, "#a08a5e r0.95", rope)
		var plate := words(str(i + 1), 0.1, out * (RING + 0.12) + Vector3(0, 0.012, 0), Color("d8c49a"), "deco")
		plate.rotation = Vector3(-PI / 2.0, angle, 0)
		handle("Ring %s" % NAMES[i], Vector3(0.2, 0.9, 0.2), out * RING + Vector3(0, 1.35, 0), func(_by: Player) -> void: pull(i))
	set_process(false)


## The player rings one bell. It quiets anybody else who is ringing.
func pull(which: int) -> void:
	_queue.clear()
	is_haunted = false
	strike(which)
	rung = (rung + str(which + 1)).right(COUNT)
	for pattern: String in PATTERNS:
		if rung == pattern:
			rung = ""
			_answer(pattern)


func strike(which: int, loud := 0.0) -> void:
	var rope := _ropes[which]
	var down := create_tween().set_trans(Tween.TRANS_SINE)
	down.tween_property(rope, ^"position:y", -0.42, 0.22)
	down.tween_property(rope, ^"position:y", 0.16, 0.42)
	down.tween_property(rope, ^"position:y", 0.0, 0.3)
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	swing.tween_property(_bells[which], ^"rotation:x", 0.75, 0.2)
	swing.tween_property(_bells[which], ^"rotation:x", -0.5, 0.45)
	swing.tween_property(_bells[which], ^"rotation:x", 0.0, 0.5)
	sound("haunted_attic_rope", rope.position + Vector3(0, 1.2, 0), -18.0, randf_range(0.95, 1.1))
	swing.parallel().tween_callback(sound.bind("haunted_attic_bell", _bells[which].position, -3.0 + loud, pow(2.0, SEMITONES[which] / 12.0)))
	fact("haunted_attic_bell")
	if house() != null:
		house().tell(&"toll", {"bell": which + 1, "at": to_global(Vector3(0, BELL_Y, 0))})


## They take it up from the last row the player rang, hunt, and come home.
func _answer(pattern: String) -> void:
	_heard[pattern] = true
	Captions.say(self, {"123456": "Rounds. Stand clear.", "135246": "Queens. Somebody claps, once, in gloves.", "142536": "Tittums. They are enjoying this.", "654321": "Backward. That is for the family."}[pattern])
	if house() != null and house().is_at_peace() == false:
		house().gutter(global_position, 60.0 if pattern == "654321" else 8.0, 2.5)
	var row: Array[int] = []
	for letter: String in pattern:
		row.append(int(letter) - 1)
	_queue = [-1, -1, -1, -1]
	for change: int in 12:
		for i: int in range(change % 2, COUNT - 1, 2):
			var kept := row[i]
			row[i] = row[i + 1]
			row[i + 1] = kept
		_queue.append_array(row)
		if change % 2 == 1:
			_queue.append(-1)
	is_haunted = true
	_wait = 0.4
	set_process(true)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	if _queue.is_empty():
		is_haunted = false
		set_process(false)
		return
	_wait += PACE
	var next: int = _queue.pop_front()
	if next >= 0:
		strike(next, -4.0)


func capture() -> Variant:
	return _heard


func restore(state: Variant) -> void:
	for pattern: String in state:
		_heard[pattern] = true
