class_name School
extends Prop
## The master clock in the school office, which runs the whole building: every
## clock follows its hands, and the bells ring at each time that has a peg in.
##
## The evening goes from 3:00 to 3:06 and then starts again, unless somebody
## moves the hands. Others find it with `School.of(self)`.

signal minute_passed(now: int)
signal rang

const GROUP := &"school"
const TIMES: Array[int] = [485, 495, 545, 595, 615, 665, 710, 760, 810, 860, 905, 906]
const NAMES: Array[String] = ["Come in", "First period", "Second period", "Recess", "Third period", "Lunch", "Fourth period", "Fifth period", "Sixth period", "Seventh period", "Go home", "Come in"]
const START := 900
const LAST := 906
const DAY := 1440
const DIAL := Vector3(0, 1.62, 0.125)
const PEG_ROW := Vector3(-0.33, 1.12, 0.13)
const HINT := "[W] [S]  Move the hands      [A] [D]  Choose a time      [Space]  Peg in or out      [R]  Ring      [Esc]  Step back"

var now := START
var pegs: Array[bool] = []
## What the floor remembers: "sat", "pass" and so on.
var memory: Dictionary = {}

var _station: PropStation
var _hands: Array[Node3D] = []
var _pegs: Array[Node3D] = []
var _mark: Node3D
var _card: Label3D
var _chosen := 10
var _left := 60.0
var _held := 0.0
var _speaking := false


static func of(from: Node) -> School:
	return from.get_tree().get_first_node_in_group(GROUP) as School


## "3:05" for 905.
static func written(minutes: int) -> String:
	return "%d:%02d" % [posmod(minutes / 60 - 1, 12) + 1, minutes % 60]


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	part(SchoolKit.picture("sign_clock", Vector2(0.44, 0.44)), DIAL)
	for i: int in 2:
		_hands.append(pivot(DIAL + Vector3(0, 0, 0.006 + i * 0.004)))
		var long: float = [0.11, 0.17][i]
		box(Vector3(0.02 - i * 0.008, long, 0.003), Vector3(0, long / 2.0 - 0.02, 0), "#1c1a17 r0.4", _hands[i])
	for i: int in TIMES.size():
		pegs.append(true)
		var x := i * 0.06
		words(written(TIMES[i]), 0.022, PEG_ROW + Vector3(x, 0.075, 0), Color("e9dfc2"), "bold").rotation.z = 0.9
		_pegs.append(pivot(PEG_ROW + Vector3(x, 0, 0)))
		cylinder(0.009, 0.05, Vector3(0, 0, 0.02), "#c22a1c r0.35", _pegs[i]).rotation.x = PI / 2.0
	_mark = box(Vector3(0.03, 0.006, 0.004), Vector3.ZERO, "#f3d15a r0.4 g1")
	_card = words("", 0.034, Vector3(0, 0.985, 0.128), Color("e9dfc2"), "sign")
	_station = station("Set the bells", HINT, Vector3(0.8, 1.1, 0.12), Vector3(0, 1.42, 0.1), Vector3(0, 1.45, 1.05), Vector3(0, 1.4, 0))
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Variant:
	return {"now": now, "pegs": pegs, "memory": memory}


func restore(state: Variant) -> void:
	now = int(state.now)
	pegs.assign(state.pegs)
	memory = state.memory
	_show()
	minute_passed.emit(now)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		advance(1)
		if now > LAST and now < LAST + 3: # Round again.
			now = START
			_show()
			minute_passed.emit(now)
	var turn := -_station.stick().y
	if absf(turn) < 0.5:
		_held = 0.0
		return
	_held += delta
	if _held > 0.35:
		_held -= 0.035
		advance(1 if turn > 0.0 else -1, true)


## Moves every hand in the school. Going forward past a peg rings the bells.
func advance(by: int, by_hand := false) -> void:
	_left = 60.0
	now = posmod(now + by, DAY)
	_show()
	minute_passed.emit(now)
	if by_hand:
		sound("school_clunk", DIAL, -12.0, 1.3)
	if by > 0 and is_pegged(now):
		ring()


func is_pegged(minutes: int) -> bool:
	for i: int in TIMES.size():
		if pegs[i] and TIMES[i] % 720 == minutes % 720:
			return true
	return false


func set_peg(which: int, into: bool) -> void:
	pegs[which] = into
	sound("click", _pegs[which].position, -8.0, 0.8 if into else 1.2)
	_show()


func ring() -> void:
	rang.emit()
	get_tree().call_group(&"school_bells", &"ring")


## Says something from the speaker nearest the player, and a little of it again,
## late, from the one farthest away.
func announce(id: String, late := "") -> bool:
	if _speaking:
		return false
	_speaking = true
	var speakers := get_tree().get_nodes_in_group(&"school_bells")
	var player := SchoolKit.player(self)
	if speakers.is_empty() or player == null:
		_speaking = false
		return false
	speakers.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	var near := speakers[0] as SchoolBell
	Sounds.play(near, "school_chime", Vector3.ZERO, -7.0)
	await get_tree().create_timer(2.2, false).timeout
	near.speak("school/" + id)
	if not late.is_empty():
		await get_tree().create_timer(near.lasts() + 3.4, false).timeout
		(speakers[-1] as SchoolBell).speak("school/" + late, true)
	_speaking = false
	return true


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward"):
		advance(1, true)
	elif event.is_action_pressed(&"back"):
		advance(-1, true)
	elif event.is_action_pressed(&"left"):
		_chosen = posmod(_chosen - 1, TIMES.size())
		_show()
	elif event.is_action_pressed(&"right"):
		_chosen = posmod(_chosen + 1, TIMES.size())
		_show()
	elif event.is_action_pressed(&"fire") and _station.is_held():
		set_peg(_chosen, not pegs[_chosen])
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_R:
		ring()


func _show() -> void:
	_hands[0].rotation.z = -TAU * (now % 720) / 720.0
	_hands[1].rotation.z = -TAU * (now % 60) / 60.0
	for i: int in pegs.size():
		_pegs[i].position = PEG_ROW + Vector3(i * 0.06, 0.0 if pegs[i] else -0.05, 0.0 if pegs[i] else 0.012)
	_mark.position = PEG_ROW + Vector3(_chosen * 0.06, -0.075, 0)
	_card.text = "%s   %s%s" % [written(TIMES[_chosen]), NAMES[_chosen], "" if pegs[_chosen] else "   (no bell)"]
