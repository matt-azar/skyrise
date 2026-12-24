class_name DinerShowPost
extends Prop
## A post between two spaces with two cast-metal speakers on coiled cords. Taking one
## hangs it on the window of the car on that side, and taking it again puts it back. If the
## car drives off with it, the cord pulls it loose, as it does every night.
##
## The origin is on the ground, and +X is the side of the car whose driver sits here.

const PAINT := "#aeb6b2 r0.42 m0.5"
const REACH := 3.3 # From the post to a window
const SLACK := 0.9 # How far a car can move before the cord pulls
const NEXT_LINE := 19.0
const LINES := 6

## The spaces on the -X side and on the +X side, or 0.
@export var west := 0
@export var east := 0
## Hung on the driver's window when the player first comes: somebody was watching.
@export var in_use := false
## This one's second speaker plays something else, very quietly.
@export var wrong := false

static var _body: ArrayMesh

var speakers: Array[DinerShowSpeaker] = []

var _hung: Array[bool] = [false, false]
var _started: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO] # Where the window was when it was hung
var _cars: Array[Node3D] = [null, null]
var _takes: Array[Interactable] = []
var _knobs: Array[Interactable] = []
var _dials: Array[MeshInstance3D] = []
var _cords: Array[MeshInstance3D] = []
var _voice: Voice
var _line := 0
var _wait := 4.0
var _restored: Dictionary = {}
var _complete := false


func _ready() -> void:
	remember()
	for i: int in 2:
		var speaker := DinerShowSpeaker.new()
		speaker.name = ["West", "East"][i]
		speaker.clear = 0.12 if wrong and i == 1 else 1.0
		add_child(speaker)
		speaker.add_child(MeshInstance3D.new())
		(speaker.get_child(0) as MeshInstance3D).mesh = _box_mesh()
		(speaker.get_child(0) as MeshInstance3D).visibility_range_end = 26.0
		speakers.append(speaker)
		var dial := part(Blocks.cylinder_mesh(Vector3(0.03, 0.016, 0.03), "#17191d r0.35"), Vector3(0, -0.062, 0.049), speaker)
		dial.rotation.x = PI / 2.0
		box(Vector3(0.003, 0.002, 0.012), Vector3(0, 0.008, -0.007), "#f1e7d0 r0.5", dial)
		_dials.append(dial)
		var take := handle("", Vector3(0.17, 0.13, 0.12), Vector3(0, 0.035, 0), func(_player: Player) -> void: _use(i), speaker)
		take.name = "Take"
		_takes.append(take)
		var knob := handle("", Vector3(0.11, 0.075, 0.13), Vector3(0, -0.066, 0.01), func(_player: Player) -> void: _turn(i), speaker)
		knob.name = "Knob"
		_knobs.append(knob)
		var cord := part(null, Vector3.ZERO)
		cord.visibility_range_end = 16.0
		_cords.append(cord)
		_put_back(i, true)
	if wrong:
		_voice = Voice.add_to(speakers[1], Vector3.ZERO, -13.0)
		_voice.earshot = 2.4
	var clock := Timer.new()
	clock.wait_time = 0.3
	clock.autostart = true
	clock.timeout.connect(_tick)
	add_child(clock)
	FloorManager.when_complete(_begin)


static func _box_mesh() -> ArrayMesh:
	if _body != null:
		return _body
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.15, 0.2, 0.078), 0.028, Vector3.ZERO, PAINT)
	made.rounded(Vector3(0.126, 0.118, 0.012), 0.005, Vector3(0, 0.028, 0.036), "#6c7472 r0.5 m0.5")
	for i: int in 6: # Louvers
		made.box(Vector3(0.112, 0.006, 0.012), Vector3(0, -0.014 + i * 0.017, 0.043), PAINT, Vector3(0.5, 0, 0))
	made.ball(Vector3(0.05, 0.05, 0.01), Vector3(-0.045, -0.062, 0.039), "#c4202b r0.35")
	made.box(Vector3(0.03, 0.003, 0.002), Vector3(0.045, -0.062, 0.04), "#f1e7d0 r0.5")
	for x: float in [-0.035, 0.035]: # The hook that goes over the glass
		made.tube([Vector3(x, 0.05, -0.038), Vector3(x, 0.12, -0.042), Vector3(x, 0.125, -0.07), Vector3(x, 0.07, -0.078)], 0.005, PAINT, 6)
	_body = made.build()
	return _body


func _begin() -> void:
	_complete = true
	if in_use:
		speakers[1].knob = 1
		_find_cars()
		_hang(1, true)
	if not _restored.is_empty():
		_put_as_saved()
	_update()


func _find_cars() -> void:
	for i: int in 2:
		_cars[i] = null
		var space := [west, east][i] as int
		if space == 0:
			continue
		for car: Node in get_tree().get_nodes_in_group(&"diner_cars"):
			if int(car.get(&"space")) == space and car.has_method(&"window") and _window(car as Node3D, i).origin.distance_to(global_position + Vector3.UP) < REACH:
				_cars[i] = car as Node3D


## Where a speaker hangs in the world. The driver's window belongs to the post east of
## which the car stands, and the passenger's to the other.
func _window(car: Node3D, i: int) -> Transform3D:
	var marker := car.call(&"window") as Marker3D
	var body := marker.get_parent() as Node3D
	var at := marker.transform
	if i == 0: # Mirrored to the other side of the car
		at = Transform3D(at.basis.rotated(Vector3.UP, PI), Vector3(-at.origin.x, at.origin.y, at.origin.z))
	# Toward the hood, clear of a tray, with the grille to the seats
	var along := 0.37 if i == 1 else -0.37
	return body.global_transform * at * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(0.035, 0.02, along))


func is_hung(i: int) -> bool:
	return _hung[i]


func _use(i: int) -> void:
	if _hung[i]:
		_put_back(i)
		sound("diner_show_hook", to_local(speakers[i].global_position), -8.0)
	else:
		_find_cars()
		if _cars[i] == null:
			Captions.say(self, "No car in this space. It works from here too.")
			speakers[i].knob = maxi(speakers[i].knob, 2)
		else:
			_hang(i)
			sound("diner_show_hook", to_local(speakers[i].global_position), -8.0)
	_update()


func _hang(i: int, quietly := false) -> void:
	if _cars[i] == null:
		return
	_hung[i] = true
	var at := _window(_cars[i], i)
	_started[i] = at.origin
	speakers[i].global_transform = at.orthonormalized()
	if not quietly:
		speakers[i].knob = maxi(speakers[i].knob, 2)
	_draw_cord(i)


func _put_back(i: int, quietly := false) -> void:
	_hung[i] = false
	var out := -1.0 if i == 0 else 1.0
	speakers[i].transform = Transform3D(Basis(Vector3.UP, out * PI / 2.0), Vector3(out * 0.115, 1.03, 0))
	if not quietly:
		speakers[i].knob = 0
	_draw_cord(i)


## A coiled cord that sags from the junction box to the speaker.
func _draw_cord(i: int) -> void:
	var out := -1.0 if i == 0 else 1.0
	var from := Vector3(out * 0.05, 0.86, 0.045)
	var to := to_local(speakers[i].to_global(Vector3(0, -0.1, -0.01)))
	var long := from.distance_to(to)
	var sag := 0.3 if not _hung[i] else maxf(0.12, 0.42 - long * 0.12)
	var turns := 13
	var path: Array[Vector3] = [from]
	for step: int in turns * 6 + 1:
		var t := float(step) / (turns * 6)
		var middle := from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		var a := TAU * t * turns
		var ends := smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.92, t)
		path.append(middle + Vector3(cos(a), sin(a), sin(a)) * 0.012 * ends)
	path.append(to)
	_cords[i].mesh = Shapes.tube(PackedVector3Array(path), 0.0035, Blocks.material("#23262b r0.6"), 3)


func _turn(i: int) -> void:
	speakers[i].turn()
	sound("click", to_local(speakers[i].global_position), -14.0)
	_update()


func _update() -> void:
	for i: int in 2:
		_takes[i].prompt = "Put the speaker back" if _hung[i] else "Take the speaker"
		_knobs[i].prompt = speakers[i].words_for_knob()
		_dials[i].rotation.z = lerpf(2.2, -2.2, speakers[i].knob / 3.0)


func _tick() -> void:
	for i: int in 2:
		if not _hung[i]:
			continue
		if not is_instance_valid(_cars[i]):
			_put_back(i)
			continue
		var at := _window(_cars[i], i)
		if at.origin.distance_to(speakers[i].global_position) < 0.02:
			continue
		if at.origin.distance_to(_started[i]) > SLACK:
			_put_back(i)
			_update()
			sound("diner_show_twang", Vector3(0, 1, 0), -4.0)
			fact("diner_speaker_pulled")
		else:
			speakers[i].global_transform = at.orthonormalized()
			_draw_cord(i)
	if wrong and speakers[1].knob > 0:
		_talk()


## Not the film. Somebody who is watching it with her.
func _talk() -> void:
	_wait -= 0.3
	if _wait > 0.0 or _voice.is_speaking():
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.camera.global_position.distance_to(speakers[1].global_position) > 2.4:
		return
	_wait = NEXT_LINE
	_voice.speak("diner_show/beside_%d" % (_line + 1))
	_line = (_line + 1) % LINES


func capture() -> Variant:
	return {"hung": _hung, "knobs": [speakers[0].knob, speakers[1].knob], "line": _line}


func restore(state: Variant) -> void:
	_restored = state as Dictionary
	if _complete:
		_put_as_saved()


func _put_as_saved() -> void:
	var saved := _restored
	_restored = {}
	_find_cars()
	_line = int(saved.get("line", 0)) % LINES
	for i: int in 2:
		if bool((saved.get("hung", [false, false]) as Array)[i]) and _cars[i] != null:
			_hang(i, true)
		else:
			_put_back(i, true)
		speakers[i].knob = int((saved.get("knobs", [0, 0]) as Array)[i]) % DinerShowSpeaker.STEPS.size()
	_update()
