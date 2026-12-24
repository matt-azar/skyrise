class_name GreenhouseListener
extends GreenhouseLiving
## Specimen 58, under its dome. Its flower turns to face the player, but never
## while they can see it. It hears what is said to it and does not answer.

const TOP := 0.62
const HEAD := 1.62
const NOTICE := 16.0
## Degrees it turns between two looks.
const STEP := 38.0
const TALK: Array[Array] = [
	["Hello.", "What are you?", "You turned around."],
	["I'm back.", "Were you waiting?", "Hold still."],
	["Who takes care of you?", "Is anyone else here?", "You look taller."],
	["Do you know my name?", "What do you hear?", "Good night."],
]

static var _body: ArrayMesh

var visits := 0
## Whether the player had it in view at the last look.
var seen := false

var _head: Node3D
var _flower: MeshInstance3D
var _plant: MeshInstance3D
var _handle: Interactable
var _said := 0
var _offered := 0.0
var _choices: Array = []


func _ready() -> void:
	visits = Garden.of(self).visits
	if _body == null:
		_body = _grow()
	_plant = part(_body, Vector3(0, TOP, 0))
	_head = pivot(Vector3(0, HEAD, 0))
	var neck := GreenhouseFlesh.new(6)
	var dark := Color("46304f")
	neck.stem([Vector3(0, -0.06, 0), Vector3(0, -0.015, 0.004), Vector3(0, 0.012, 0.025), Vector3(0, 0.012, 0.035)], 0.0105, 0.013, dark, 9)
	neck.blob(Vector3(0, 0.012, 0.04), Vector3(0.026, 0.026, 0.022), dark, 6, 12)
	for i: int in 3:
		var turned := Basis(Vector3.BACK, i * TAU / 3.0 + 0.5) * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.45)
		neck.leaf(Transform3D(turned, Vector3(0, 0.012, 0.04) + Basis(Vector3.BACK, i * TAU / 3.0 + 0.5) * Vector3(0, 0.018, 0)), 0.1, 0.03, 26.0, dark, Color("5a3f5e"), [0.6, 1.0, 0.7, 0.0], 12.0, 0.6)
	part(neck.mesh(), Vector3.ZERO, _head)
	_flower = part(_bloom(), Vector3(0, 0.012, 0.042), _head)
	_flower.rotation.x = PI / 2.0
	_flower.set_instance_shader_parameter(&"open", openness())
	_flower.set_instance_shader_parameter(&"lit", 0.03)
	lamp(Vector3(0, 2.05, 0), Color("cfe0ff"), 0.3, 1.5)
	_head.rotation.y = 2.4 # Last time it looked at something else.
	words("Specimen 58", 0.05, Vector3(0, 0.405, 0.4578), CREAM, "serif_bold")
	words("Turns toward the light.", 0.029, Vector3(0, 0.348, 0.4578), CREAM, "serif")
	_handle = handle("Say something", Vector3(0.96, 1.5, 0.96), Vector3(0, 1.1, 0), _offer)
	every(0.25, _look_round)
	set_process_unhandled_input(false)


## A little wider every visit, and never quite open.
func openness() -> float:
	return clampf((visits - 1) * 0.055, 0.0, 0.62)


## Where the flower faces, in degrees around the plant.
func heading() -> float:
	return rad_to_deg(_head.rotation.y)


## Moves only when the player is near, on this storey, and looking elsewhere.
func _look_round() -> void:
	if away() > NOTICE:
		return
	var player := visitor()
	seen = _in_view(player.camera)
	if not seen:
		var at := to_local(player.camera.global_position) - _head.position
		var way := atan2(at.x, at.z)
		_head.rotation.y = rotate_toward(_head.rotation.y, way, deg_to_rad(STEP))
		_head.rotation.x = clampf(-atan2(at.y, Vector2(at.x, at.z).length()), -0.35, 0.35)
	if not _choices.is_empty():
		_offered += 0.25
		if _offered > 14.0 or away() > 3.2:
			_withdraw()


## True if any part of the flower could be on screen. Being behind something
## counts as seen, so it can never be caught.
func _in_view(camera: Camera3D) -> bool:
	for offset: Vector3 in [Vector3.ZERO, Vector3(0.36, 0, 0), Vector3(-0.36, 0, 0), Vector3(0, 0, 0.36), Vector3(0, 0, -0.36), Vector3(0, 0.12, 0), Vector3(0, -0.2, 0)]:
		if camera.is_position_in_frustum(_head.global_position + offset):
			return true
	return false


func _offer(_player: Player) -> void:
	_choices = TALK[(visits + _said) % TALK.size()]
	_offered = 0.0
	_handle.enabled = false
	Captions.offer(self, _choices)
	set_process_unhandled_input(true)


func _unhandled_input(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked < 0 or picked >= _choices.size():
		return
	get_viewport().set_input_as_handled()
	answer(picked)


func answer(picked: int) -> void:
	var line: String = _choices[picked]
	_withdraw()
	_said += 1
	Captions.say(self, "“%s”" % line)
	fact("greenhouse_listener")
	# It thinks first. The last line of each set gets the longest answer.
	after(1.3 + picked * 0.5, _tremble.bind(0.5 + picked * 0.35))


func _tremble(strength: float) -> void:
	sound("greenhouse_rustle", Vector3(0, 1.1, 0), -13.0, 0.8)
	for shaken: MeshInstance3D in [_plant, _head.get_child(0) as MeshInstance3D]:
		var shake := func(amount: float) -> void: shaken.set_instance_shader_parameter(&"tremble", amount)
		var tween := create_tween()
		tween.tween_method(shake, 0.0, strength, 0.25)
		tween.tween_method(shake, strength, 0.0, 1.3)


func _withdraw() -> void:
	_choices = []
	_handle.enabled = true
	Captions.offer(self, [])
	set_process_unhandled_input(false)


func _exit_tree() -> void:
	if not _choices.is_empty() and visitor() != null:
		Captions.offer(self, [])


## One stem with a slow bend, long dark leaves, and pale gravel around it.
static func _grow() -> ArrayMesh:
	var kit := GreenhouseFlesh.new(58)
	var dark := Color("33213a")
	var path: Array[Vector3] = []
	for i: int in 13:
		var part := i / 12.0
		path.append(Vector3(0.045 * sin(part * TAU) * (1.0 - part * 0.4), part * (HEAD - TOP - 0.055), 0.03 * sin(part * PI * 1.5) * (1.0 - part)))
	path[12].x = 0.0
	path[12].z = 0.0
	kit.stem(path, 0.019, 0.0105, Color("2e2138"), 9, 0.0, Color("4a3354"))
	var blade: Array[float] = [0.18, 0.55, 0.9, 1.0, 0.86, 0.6, 0.3, 0.0]
	for i: int in 9:
		var at := path[0].lerp(path[1], 0.3) if i < 5 else path[2 + (i - 5) * 2]
		var long := kit.vary(0.5, 0.05) if i < 5 else 0.36 - (i - 5) * 0.045
		kit.leaf(Flora.aim(at, i * 137.0 + 20.0, 74.0 if i < 5 else 52.0), long, 0.085 if i < 5 else 0.052, 96.0 if i < 5 else 84.0,
				Color("29483d") if i % 2 else Color("2f3b52"), Color("6a4a70"), blade, 20.0, 1.4)
	for i: int in 90:
		var far := 0.36 * sqrt(kit.random.randf())
		var turn := kit.random.randf_range(0, TAU)
		var size := kit.random.randf_range(0.012, 0.026)
		kit.blob(Vector3(sin(turn) * far, 0.0, cos(turn) * far), Vector3(size, size * 0.6, size), kit.shade(Color("b9b3a2"), 0.2), 3, 6)
	return kit.mesh()


static func _bloom() -> ArrayMesh:
	var pale := Color("ddd2c6")
	return GreenhouseFlesh.petals([
		{"count": 4, "length": 0.29, "width": 0.135, "base": 0.013, "color": Color("8d7090"), "tip": pale, "seam": 0.4, "shut": [15, -31], "open": [24, 40], "turn": 0.5},
		{"count": 4, "length": 0.28, "width": 0.13, "base": 0.01, "rise": 0.006, "color": Color("b79db0"), "tip": Color("f3ecdf"), "seam": 0.3, "shut": [12, -26], "open": [16, 22], "delay": 0.3},
		{"count": 3, "length": 0.22, "width": 0.1, "base": 0.006, "rise": 0.01, "color": Color("7b4a66"), "tip": Color("c99ab0"), "shut": [6, -14], "open": [9, 8], "delay": 0.6},
	])
