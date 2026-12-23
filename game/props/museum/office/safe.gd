class_name MuseumSafe
extends Prop
## A wall safe behind a picture. The dial wants three numbers in order. The
## combination is on a card in the catalogue.

const NUMBERS: Array[int] = [19, 6, 31]
const MARKS := 40
const HINT := "[A] [D]  Turn the dial     [E]  Set this number     [Q]  Start over"

var picture_open := false
var is_open := false
var entered: Array[int] = []
var mark := 0

var _picture: Node3D
var _door: Node3D
var _dial: Node3D
var _station: PropStation
var _pull: Interactable
var _swing: Interactable
var _inside: Node3D
var _turned := 0.0
var _tries: Label3D


func _ready() -> void:
	remember()
	_inside = pivot(Vector3(0, 1.42, -0.12))
	box(Vector3(0.4, 0.012, 0.22), Vector3(0, -0.02, 0), "#4b5652 r0.6", _inside)
	_door = pivot(Vector3(-0.215, 1.5, 0.012))
	rounded(Vector3(0.43, 0.37, 0.03), 0.008, Vector3(0.215, 0, 0), "#36423e r0.35 m0.5", _door)
	_dial = pivot(Vector3(0.215, 0.02, 0.02), _door)
	cylinder(0.062, 0.012, Vector3.ZERO, "chrome", _dial).rotation.x = PI / 2.0
	cylinder(0.054, 0.014, Vector3.ZERO, "#151716 r0.4", _dial).rotation.x = PI / 2.0
	cylinder(0.02, 0.035, Vector3(0, 0, 0.012), "chrome", _dial).rotation.x = PI / 2.0
	for i: int in MARKS:
		var way := Vector3(sin(TAU * i / MARKS), cos(TAU * i / MARKS), 0)
		var long := 0.009 if i % 5 == 0 else 0.004
		var tick := box(Vector3(0.0012, long, 0.001), way * (0.052 - long / 2.0) + Vector3(0, 0, 0.0075), "#efe9da", _dial)
		tick.rotation.z = -TAU * i / MARKS
		if i % 5 == 0:
			words(str(i), 0.009, way * 0.036 + Vector3(0, 0, 0.0078), Color("efe9da"), "sign", _dial).rotation.z = -TAU * i / MARKS
	box(Vector3(0.004, 0.014, 0.003), Vector3(0.215, 0.092, 0.018), "#b0302a", _door)
	_tries = words("", 0.02, Vector3(0.215, -0.075, 0.018), Color("c8a860"), "typed", _door)
	_picture = pivot(Vector3(-0.42, 1.5, 0.05))
	rounded(Vector3(0.84, 0.64, 0.03), 0.01, Vector3(0.42, 0, 0), "museum_brass", _picture)
	var view := QuadMesh.new()
	view.size = Vector2(0.76, 0.56)
	view.material = Blocks.material("museum_off_world")
	part(view, Vector3(0.42, 0, 0.0165), _picture)
	_swing = handle("", Vector3(0.84, 0.64, 0.05), Vector3(0.42, 0, 0), func(_player: Player) -> void: swing_picture(not picture_open), _picture)
	_station = station("Turn the dial", HINT, Vector3(0.36, 0.32, 0.05), Vector3(0, 1.5, 0.05), Vector3(0, 1.53, 0.42), Vector3(0, 1.5, 0))
	_station.pressed.connect(_on_pressed)
	_pull = handle("Close the safe", Vector3(0.43, 0.37, 0.06), Vector3(0.215, 0, 0), func(_player: Player) -> void: _set_open(not is_open), _door)
	_put_things()
	swing_picture(false, true)
	_set_open(false, true)


func capture() -> Dictionary:
	return {"picture": picture_open, "open": is_open}


func restore(state: Dictionary) -> void:
	swing_picture(bool(state.get("picture", false)), true)
	_set_open(bool(state.get("open", false)), true)


func _physics_process(delta: float) -> void:
	if not _station.in_use():
		return
	_turned += _station.stick().x * delta * 13.0
	while absf(_turned) >= 1.0:
		turn_dial(int(signf(_turned)))
		_turned -= signf(_turned)


func turn_dial(steps: int) -> void:
	mark = posmod(mark + steps, MARKS)
	_dial.rotation.z = TAU * mark / MARKS
	sound("click", _dial.position, -22.0, 1.8)


func set_number() -> void:
	entered.append(mark)
	sound("museum_off_type_stop", Vector3(0, 1.5, 0), -8.0, 0.7)
	_tries.text = "  ".join(entered.map(func(number: int) -> String: return str(number)))
	if entered.size() < NUMBERS.size():
		return
	var good := entered == NUMBERS
	entered = []
	if good:
		_station.leave()
		_set_open(true)
		Captions.say(self, "The bolts draw back.")
		fact("museum/safe")
	else:
		sound("wrong", Vector3(0, 1.5, 0), -16.0)
		_tries.text = "- - -"


func swing_picture(open: bool, instant := false) -> void:
	picture_open = open
	_swing.prompt = "Swing the map back" if open else "Look behind the map"
	_station.enabled = open and not is_open
	var turn := deg_to_rad(-125.0) if open else 0.0
	if instant:
		_picture.rotation.y = turn
	else:
		sound("door_open", _picture.position, -16.0, 1.6)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_picture, "rotation:y", turn, 0.5)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and _station._armed:
		set_number()
	elif event.is_action_pressed(&"extra"):
		entered = []
		_tries.text = ""


func _set_open(open: bool, instant := false) -> void:
	is_open = open
	_pull.enabled = open
	_tries.text = ""
	_station.enabled = picture_open and not open
	for thing: Node in _inside.find_children("*", "Area3D", true, false):
		(thing as Interactable).enabled = open
	_inside.visible = open
	var turn := deg_to_rad(-108.0) if open else 0.0
	if instant:
		_door.rotation.y = turn
	else:
		sound("museum_off_thud", Vector3(0, 1.5, 0), -10.0, 1.5)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", turn, 0.7)


func _put_things() -> void:
	var paper := Document.new()
	paper.text = "museum_office/hall_plan"
	paper.position = Vector3(-0.08, 0.0, 0.03)
	paper.scale = Vector3.ONE * 0.62
	paper.rotation_degrees.y = 6.0
	_inside.add_child(paper)
	# A hand mirror, tagged like any other specimen.
	var mirror := pivot(Vector3(0.12, 0.0, 0.0), _inside)
	mirror.rotation_degrees.x = -12.0
	lathe([Vector2(0, 0), Vector2(0.056, 0), Vector2(0.056, 0.01), Vector2(0, 0.01)], Vector3(0, 0.075, 0), "museum_brass", mirror).rotation.x = PI / 2.0
	cylinder(0.047, 0.002, Vector3(0, 0.075, 0.011), "#e8eeee r0.02 m1", mirror).rotation.x = PI / 2.0
	rounded(Vector3(0.016, 0.07, 0.01), 0.004, Vector3(0, -0.0, 0.004), "museum_brass", mirror)
	handle("Look at the specimen", Vector3(0.13, 0.17, 0.06), Vector3(0, 0.06, 0), func(_player: Player) -> void:
		Captions.say(self, "A hand mirror. The tag reads: \"Hall of the Present, No. 1. Changes with the visitor.\""), mirror)
