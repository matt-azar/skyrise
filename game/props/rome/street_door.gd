class_name RomeStreetDoor
extends Prop
## Cinna's door. After his dream, or once his verse is signed, the citizens pound on it
## with their four questions: his name, where he is going, where he lives, and if he is
## married. Whatever is answered, his name is Cinna.
##
## The street is at -Z. The leaf hangs on the left, seen from the room.

signal answered(which: int)

const GROUP := &"rome_street_door"
const WIDE := 1.08
const TALL := 2.12
const SWING := -1.75
const WHO := "rome_street/"

var pounding := false
var visits := 0
var is_open := true

var _leaf: Node3D
var _solid: StaticBody3D
var _handle: Interactable
var _station: PropStation
var _voice: Voice
var _fire: OmniLight3D
var _cracks: Node3D
var _offering := 0
var _call := 0
var _thud := 0.0
var _shake := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_leaf = pivot(Vector3(-WIDE / 2.0, 0, 0))
	var made := BowlingAssembly.new()
	for i: int in 5:
		made.rounded(Vector3(WIDE / 5.0 - 0.008, TALL, 0.045), 0.006, Vector3(WIDE * (i + 0.5) / 5.0, TALL / 2.0 + 0.01, 0), "rome_timber_moving")
	for y: float in [0.32, 1.05, 1.8]:
		made.rounded(Vector3(WIDE - 0.08, 0.14, 0.03), 0.006, Vector3(WIDE / 2.0, y, 0.035), "rome_timber_moving")
		made.box(Vector3(0.5, 0.05, 0.008), Vector3(0.26, y, 0.054), "#34322f r0.6 m0.6")
	made.tube([Vector3(WIDE - 0.1, 1.0, 0.05), Vector3(WIDE - 0.1, 1.02, 0.09), Vector3(WIDE - 0.1, 1.16, 0.09), Vector3(WIDE - 0.1, 1.18, 0.05)], 0.009, "#34322f r0.6 m0.6")
	part(made.build(), Vector3.ZERO, _leaf)
	_solid = StaticBody3D.new()
	_leaf.add_child(_solid)
	Blocks.add_shape(_solid, "Shape", Vector3(WIDE, TALL, 0.07), Vector3(WIDE / 2.0, TALL / 2.0, 0))
	_handle = handle("", Vector3(0.5, 0.9, 0.16), Vector3(WIDE - 0.3, 1.1, 0), func(_player: Player) -> void: swing(not is_open), _leaf)
	_station = station("Answer them", "", Vector3(WIDE, 1.5, 0.2), Vector3(0, 1.3, 0.1), Vector3(0, 1.6, 0.95), Vector3(0, 1.5, 0))
	_station.enabled = false
	_station.collision_layer = 0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var which := Captions.picked(event)
		if which >= 0 and which < _offering:
			answered.emit(which))
	_voice = Voice.add_to(self, Vector3(0, 1.5, -0.6), 1.0)
	_cracks = pivot(Vector3.ZERO, _leaf) # Firebrands, seen between the boards.
	for i: int in 4:
		box(Vector3(0.007, TALL - 0.1, 0.03), Vector3(WIDE * (i + 1) / 5.0, TALL / 2.0, 0.0), "#ff8a3a g2.5", _cracks)
	_fire = lamp(Vector3(0, 1.2, -0.7), Color("ff8a3a"), 0.0, 4.0)
	_fire.hide()
	_cracks.hide()
	swing(true, true)
	set_process(false)


func swing(now: bool, instant := false) -> void:
	if pounding and now:
		return
	is_open = now
	_handle.prompt = "Shut the door" if now else "Open the door"
	for shape: Node in _solid.get_children():
		(shape as CollisionShape3D).set_deferred(&"disabled", now)
	var goal := SWING if now else 0.0
	if instant:
		_leaf.rotation.y = goal
		return
	sound("rome_street_door", Vector3(0, 1, 0), -8.0, 1.0 if now else 0.9)
	create_tween().tween_property(_leaf, "rotation:y", goal, 0.6).set_trans(Tween.TRANS_SINE)


## The crowd arrives, unless it is here already.
func pound() -> void:
	if pounding or not is_inside_tree():
		return
	if is_open:
		swing(false)
	pounding = true
	_handle.enabled = false
	_handle.collision_layer = 0
	_station.enabled = true
	_station.collision_layer = Interactable.LAYER
	_fire.show()
	_cracks.show()
	_thud = 0.7
	set_process(true)


func _process(delta: float) -> void:
	_fire.light_energy = 0.9 + sin(Time.get_ticks_msec() * 0.011) * 0.2 + sin(Time.get_ticks_msec() * 0.027) * 0.15
	_shake = move_toward(_shake, 0.0, delta * 5.0)
	_leaf.rotation.y = -_shake * 0.02 * absf(sin(_shake * 14.0))
	_thud -= delta
	if _thud <= 0.0:
		if _station.in_use():
			_thud = 999.0
		else:
			_thud = randf_range(3.0, 5.0)
			bang()


func bang() -> void:
	_shake = 1.0
	sound("rome_street_pound", Vector3(0, 1.4, -0.1), -3.0, randf_range(0.93, 1.05))


func _begin() -> void:
	_call += 1
	_question(_call)


func _end() -> void:
	_call += 1
	if _offering > 0:
		_offering = 0
		Captions.offer(self, [])
	_thud = 4.0
	_voice.quiet()
	answered.emit(-1)


## Says a line and waits for its end. False if the player walked away.
func _hear(line: String, mine: int) -> bool:
	_voice.speak(WHO + line)
	while _voice.is_speaking():
		await get_tree().process_frame
		if mine != _call or not is_inside_tree():
			return false
	return mine == _call


## Offers answers and waits for one. -1 if the player walked away.
func _choose(answers: Array, mine: int) -> int:
	Captions.offer(self, answers)
	_offering = answers.size()
	_station.say_hint("[1] [2] [3]  Answer      [Esc]  Step back from the door")
	var which: int = await answered
	if mine != _call or not is_inside_tree():
		return -1
	_offering = 0
	Captions.offer(self, [])
	if String(answers[which]).begins_with("“"):
		Captions.say(self, answers[which], 2.4)
		await get_tree().create_timer(1.9, false).timeout
	return which if mine == _call else -1


func _question(mine: int) -> void:
	bang()
	await get_tree().create_timer(0.8, false).timeout
	for line: String in ["name", "whither", "dwell", "married", "directly", "truly"]:
		if mine != _call or not await _hear(line, mine):
			return
	var said := await _choose(["“Wisely I say I am a bachelor.”", "“I am married, to my work.”", "Say nothing."], mine)
	if said < 0 or not await _hear("fools" if said == 0 else "directly", mine):
		return
	said = await _choose(["“Directly, I am going to Caesar’s funeral.”", "“Out.”", "“To bed, if it stays quiet.”"], mine)
	if said < 0 or not await _hear("friend", mine):
		return
	said = await _choose(["“As a friend.”", "“As an enemy.”", "“As a poet.”"], mine)
	if said < 0 or not await _hear("matter", mine) or not await _hear("briefly", mine):
		return
	said = await _choose(["“Briefly, I dwell by the Capitol.”", "“Here. You are pounding on it.”", "“In the hearts of my readers.”"], mine)
	if said < 0 or not await _hear("sir", mine):
		return
	said = await _choose(["“Truly, my name is Cinna.”", "“Truly, my name is Gaius.”", "“Truly, I am nobody.”"], mine)
	if said < 0:
		return
	bang()
	if said == 0:
		if not await _hear("pieces", mine):
			return
		said = await _choose(["“I am Cinna the poet, I am Cinna the poet.”", "“I am not Cinna the conspirator.”"], mine)
		if said < 0:
			return
		bang()
		if not await _hear("verses", mine):
			return
	if not await _hear("no_matter", mine):
		return
	for i: int in 3:
		bang()
		await get_tree().create_timer(0.45, false).timeout
	if mine != _call or not await _hear("brands", mine):
		return
	_go_away()


## The crowd goes off to burn somebody else's house.
func _go_away() -> void:
	pounding = false
	visits += 1
	set_process(false)
	_leaf.rotation.y = 0.0
	_station.enabled = false
	_station.collision_layer = 0
	_handle.enabled = true
	_handle.collision_layer = Interactable.LAYER
	var tween := create_tween()
	tween.tween_property(_fire, "light_energy", 0.0, 1.2)
	tween.tween_callback(func() -> void:
		_fire.hide()
		_cracks.hide())
	_station.leave()
	_handle.prompt = "Open the door"
	var desk := get_parent().find_child("StreetVerse", false, false) as RomeStreetVerse
	if desk != null:
		desk.tear()
	Captions.say(self, "Gone to burn someone else’s house. They took half the poem." if desk != null and desk.torn else "Gone to burn someone else’s house.", 4.0)
	Rome.play(self, "3.3")
	var rome := Rome.of(self)
	if rome != null:
		rome.tell(&"cinna", {"visits": visits})


func capture() -> Variant:
	return visits


func restore(state: Variant) -> void:
	visits = int(state)
