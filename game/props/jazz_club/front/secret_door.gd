class_name LullFrontSecretDoor
extends Prop
## The shop's west shelves, which swing for whoever pulls the one bolt without dust on it,
## and the steel door behind them. A voice asks for the word and lets anyone in, whatever they
## say or do not say. From the foyer both simply open.
##
## The origin is the middle of the opening on the floor. +Z is the shop, and -X is south.

const WIDE := 1.04
const DEEP := 0.28
const TALL := 2.3
const FRONT := 0.385 # The face of the shelves.
const SHELF_SWUNG := deg_to_rad(-140.0)
const DOOR_SWUNG := deg_to_rad(100.0)
const PATIENCE := 9.0 # Seconds before silence counts as an answer.
const HATCH := Vector3(0.5, 1.52, 0.027) # On the steel, from its hinge.
const ROWS: Array[float] = [0.14, 0.85, 1.56]
const BOLT := Vector3(0.118, 0.64, 0.2)
## The bolts that move: row, place, name and cloth. The first one opens the shelves.
const PULLS: Array[Array] = [
	[1, 5, "midnight velvet", "#1c2c74 r0.6", ""],
	[1, 2, "calico", "jazz_front_calico", "Calico. It coughs."],
	[1, 7, "tweed", "jazz_front_tweed", "Tweed. Nobody has pulled this since the war."],
	[2, 3, "dotted Swiss", "jazz_front_dots", "Dotted Swiss. The dust has dots of its own."],
	[2, 6, "ticking", "jazz_front_ticking", "Mattress ticking. It isn’t."],
	[0, 4, "gingham", "jazz_front_gingham", "Gingham. The dust is deeper than the check."],
]
const WORDS: Dictionary[String, String] = {
	"monday": "“Nine patch.”", "tuesday": "“Cut on the bias.”", "wednesday": "“Blind hem.”",
	"thursday": "“Selvage.”", "friday": "“French seam.”", "saturday": "“Loose thread.”",
}
const RIGHT := "tuesday"

var shelves_open := false
var door_open := false
var let_in := 0 # How often the voice has let the player in.
var asking := false

var _shelves: AnimatableBody3D
var _steel: AnimatableBody3D
var _shelf_handle: Interactable
var _velvet: Interactable
var _knock: Interactable
var _inside: Interactable
var _bolts: Array[Node3D] = []
var _shutter: Node3D
var _eyes: Node3D
var _voice: Voice
var _answers: Array[String] = []
var _left := 0.0
var _blink := 2.0
var _music: AudioStreamPlayer3D
var _tweens: Dictionary[AnimatableBody3D, Tween] = {}


func _ready() -> void:
	remember()
	_make_shelves()
	_make_steel()
	_voice = Voice.add_to(self, Vector3(0, 1.5, -0.3))
	_music = loop("loop_jazz_front_wall", Vector3(0, 1.2, -0.4), -13.0, 9.0)
	var timer := Timer.new()
	timer.wait_time = 0.6
	timer.autostart = true
	timer.timeout.connect(_listen)
	add_child(timer)
	LullFront.on_raid(self, func(_hiding: bool) -> void:
		_stop_asking()
		_show(false, false, true))
	set_process(false)
	set_process_unhandled_input(false)
	_describe()


# --- What it is made of

func _make_shelves() -> void:
	_shelves = AnimatableBody3D.new()
	_shelves.sync_to_physics = false
	_shelves.position = Vector3(-WIDE / 2.0, 0, FRONT)
	add_child(_shelves)
	Blocks.add_shape(_shelves, "Shape", Vector3(WIDE, TALL, DEEP), Vector3(WIDE / 2.0, TALL / 2.0, -DEEP / 2.0))
	var still := pivot(Vector3.ZERO, _shelves)
	var middle := WIDE / 2.0
	for side: float in [0.0, 1.0]:
		box(Vector3(0.028, TALL, DEEP), Vector3(0.014 + side * (WIDE - 0.028), TALL / 2.0, -DEEP / 2.0), LullFront.WOOD, still)
	box(Vector3(WIDE, TALL, 0.02), Vector3(middle, TALL / 2.0, -DEEP + 0.01), LullFront.WOOD, still)
	box(Vector3(WIDE, 0.12, DEEP - 0.02), Vector3(middle, 0.07, -DEEP / 2.0 - 0.01), LullFront.WOOD, still)
	for y: float in [0.13, 0.84, 1.55, TALL - 0.012]:
		box(Vector3(WIDE - 0.05, 0.022, DEEP - 0.01), Vector3(middle, y - 0.011, -DEEP / 2.0 - 0.005), LullFront.WOOD, still)
	rounded(Vector3(0.24, 0.006, 0.05), 0.0025, Vector3(0.7, 0.8405, -0.022), "#c9a27a r0.35", still) # Worn by hands.
	for strip: Vector3 in [Vector3(0.52, 0.1302, 0.96), Vector3(0.52, 1.5502, 0.96), Vector3(0.3, 0.8402, 0.52), Vector3(0.92, 0.8402, 0.16)]: # Dust, except there.
		box(Vector3(strip.z, 0.0012, 0.05), Vector3(strip.x, strip.y, -0.03), "#a29a88 r1", still)
	var paints: Array[String] = ["#7f8f74 r0.95", "jazz_front_stripe", "#b98a72 r0.95", "jazz_front_calico", "#d2c3a0 r0.95", "jazz_front_tweed", "#5f7487 r0.95", "jazz_front_gingham",
			"#96605a r0.95", "jazz_front_ticking", "#c0a35f r0.95", "jazz_front_dots", "#6d5f7a r0.95"]
	for row: int in 3:
		for i: int in 8:
			if PULLS.any(func(pull: Array) -> bool: return pull[0] == row and pull[1] == i):
				continue
			_bolt(still, _place(row, i) + Vector3(0, 0, -0.012 * ((i * 5 + row) % 3)), paints[(i * 5 + row * 3) % paints.size()], true)
	LullFront.merge(still)
	for pull: Array in PULLS:
		var at := _place(pull[0], pull[1])
		var root := pivot(at, _shelves)
		_bolt(root, Vector3.ZERO, pull[3], pull != PULLS[0])
		LullFront.merge(root)
		_bolts.append(root)
		var number := _bolts.size() - 1
		var pulled := handle("Pull the %s" % pull[2], Vector3(BOLT.x, BOLT.y, 0.06), Vector3(0, BOLT.y / 2.0, 0.02), func(_player: Player) -> void: _pull(number), root)
		if number == 0:
			_velvet = pulled
	_shelf_handle = handle("Close the shelves", Vector3(WIDE, 1.0, DEEP + 0.04), Vector3(middle, 1.2, -DEEP / 2.0), func(_player: Player) -> void: _show(false, false), _shelves)


func _place(row: int, i: int) -> Vector3:
	return Vector3(0.028 + (i + 0.5) * (WIDE - 0.056) / 8.0, ROWS[row] - 0.01, -0.012)


## A bolt standing on its end. Its front is at z = 0.
func _bolt(root: Node3D, at: Vector3, cloth: String, dusty: bool) -> void:
	var stand := Basis(Vector3.RIGHT, -PI / 2.0) # The flat outline lies on the shelf.
	var outline := LullFront.bolt_outline(BOLT.x - 0.006, BOLT.z)
	var made := part(Shapes.prism(outline, BOLT.y, Blocks.material(cloth)), Vector3.ZERO, root)
	made.transform = Transform3D(stand, at + Vector3(0, BOLT.y / 2.0, 0))
	var board := box(Vector3(0.022, BOLT.y + 0.014, BOLT.z * 0.55), at + Vector3(0, BOLT.y / 2.0 + 0.004, -BOLT.z / 2.0), "#cdbb93 r0.95", root)
	board.name = "Board"
	box(Vector3(BOLT.x * 0.42, 0.055, 0.001), at + Vector3(0, 0.1, 0.0012), "#e8dfc6 r0.9", root)
	if dusty:
		var dust := part(Shapes.prism(LullFront.bolt_outline(BOLT.x - 0.012, BOLT.z - 0.008), 0.004, Blocks.material("#a29a88 r1")), Vector3.ZERO, root)
		dust.transform = Transform3D(stand, at + Vector3(0, BOLT.y + 0.002, -0.004))


func _make_steel() -> void:
	for side: float in [-1.0, 1.0]: # Its frame.
		box(Vector3(0.05, 2.1, 0.22), Vector3(side * 0.478, 1.05, 0), "#1c2538 r0.5 m0.4")
	box(Vector3(1.0, 0.05, 0.22), Vector3(0, 2.078, 0), "#1c2538 r0.5 m0.4")
	_steel = AnimatableBody3D.new()
	_steel.sync_to_physics = false
	_steel.position = Vector3(-0.455, 0, -0.06)
	add_child(_steel)
	var size := Vector3(0.905, 2.045, 0.05)
	Blocks.add_shape(_steel, "Shape", size, Vector3(size.x / 2.0, 1.03, 0))
	var paint := "#28344f r0.42 m0.5"
	var still := pivot(Vector3.ZERO, _steel)
	box(size, Vector3(size.x / 2.0, 1.03, 0), paint, still)
	for face: float in [-1.0, 1.0]:
		for y: float in [0.16, 0.72, 1.28, 1.92]:
			box(Vector3(size.x - 0.02, 0.07, 0.012), Vector3(size.x / 2.0, y, face * 0.03), "#1f2940 r0.4 m0.6", still)
			for i: int in 8:
				ball(0.011, Vector3(0.06 + i * (size.x - 0.12) / 7.0, y, face * 0.037), LullFront.IRON, still)
	rounded(Vector3(0.05, 0.22, 0.03), 0.008, Vector3(0.82, 1.02, -0.04), LullFront.COPPER, still)
	tube([Vector3(0.82, 0.93, -0.05), Vector3(0.82, 0.93, -0.1), Vector3(0.82, 1.11, -0.1), Vector3(0.82, 1.11, -0.05)], 0.01, LullFront.COPPER, still)
	rounded(Vector3(0.14, 0.05, 0.03), 0.01, Vector3(0.8, 1.55, -0.045), LullFront.IRON, still)
	# The hatch: a black slot in a frame, and a shutter that slides to the right.
	box(Vector3(0.3, 0.1, 0.002), HATCH, "#050507 r1", still)
	for edge: float in [-1.0, 1.0]:
		box(Vector3(0.62, 0.016, 0.018), HATCH + Vector3(0.14, edge * 0.06, 0.006), LullFront.IRON, still)
		box(Vector3(0.016, 0.13, 0.018), HATCH + Vector3(0.14 + edge * 0.305, 0, 0.006), LullFront.IRON, still)
	box(Vector3(0.36, 0.13, 0.006), HATCH + Vector3(0, 0, -0.054), LullFront.IRON, still)
	LullFront.merge(still)
	var word := words("NO THREAD\nTODAY", 0.034, Vector3(0.5, 1.02, 0.028), Color("c9b48a"), "sign", _steel)
	word.modulate.a = 0.7
	_eyes = pivot(HATCH + Vector3(0, 0, 0.002), _steel)
	for side: float in [-1.0, 1.0]:
		var eye := pivot(Vector3(side * 0.034, 0, 0), _eyes)
		part(Shapes.sphere(Vector3(0.036, 0.02, 0.006), Blocks.material("#e4dccb r0.3 g0.35"), 14), Vector3.ZERO, eye)
		part(Shapes.sphere(Vector3(0.014, 0.0155, 0.004), Blocks.material("#241a14 r0.1"), 12), Vector3(0, 0, 0.0025), eye).name = "Iris"
	_eyes.hide()
	_shutter = pivot(HATCH + Vector3(0, 0, 0.005), _steel)
	box(Vector3(0.31, 0.106, 0.005), Vector3.ZERO, "#35425f r0.35 m0.6", _shutter)
	ball(0.012, Vector3(0.12, 0, 0.006), LullFront.COPPER, _shutter)
	_knock = handle("Knock", Vector3(size.x, 2.0, 0.05), Vector3(size.x / 2.0, 1.03, 0.03), func(_player: Player) -> void: _on_knock(), _steel)
	_inside = handle("Open the door", Vector3(size.x, 2.0, 0.07), Vector3(size.x / 2.0, 1.03, -0.05), func(_player: Player) -> void:
		if door_open:
			_show(shelves_open, false)
		else:
			_show(true, true), _steel)


# --- Opening and shutting

func _pull(number: int) -> void:
	var root := _bolts[number]
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(root, "position:z", 0.055, 0.22)
	tween.parallel().tween_property(root, "rotation:x", 0.1, 0.22)
	tween.tween_interval(0.2)
	tween.tween_property(root, "position:z", -0.012, 0.35)
	tween.parallel().tween_property(root, "rotation:x", 0.0, 0.35)
	sound("jazz_front_fold", Vector3(0, 1.1, 0.3), -8.0, 0.9)
	if number > 0:
		LullFront.puff(root, Vector3(0, BOLT.y, 0.03))
		Captions.say(self, PULLS[number][4])
		return
	sound("click", Vector3(0, 1.1, 0.2), -6.0, 0.6)
	await get_tree().create_timer(0.4, false).timeout
	if is_inside_tree() and not shelves_open:
		_show(true, door_open)


## Puts both doors where they should be.
func _show(shelves: bool, door: bool, instant := false) -> void:
	if door:
		_stop_asking()
	if shelves != shelves_open or instant:
		if not instant:
			sound("jazz_front_shelves", Vector3(0, 1.0, 0.25), -3.0, 1.0 if shelves else 1.1)
		shelves_open = shelves
		_swing(_shelves, SHELF_SWUNG if shelves else 0.0, 1.7, instant)
	if door != door_open or instant:
		if not instant:
			sound("jazz_front_bolts" if door else "jazz_front_steel_shut", Vector3(0, 1.1, 0), -3.0)
		door_open = door
		_swing(_steel, DOOR_SWUNG if door else 0.0, 1.1, instant, 0.55 if door else 0.0)
	_describe()


func _swing(leaf: AnimatableBody3D, angle: float, seconds: float, instant: bool, after := 0.0) -> void:
	if _tweens.has(leaf):
		_tweens[leaf].kill()
	leaf.collision_layer = 0 # It passes through the player instead of trapping them.
	if instant:
		leaf.rotation.y = angle
		_settle(leaf)
		return
	var tween := create_tween()
	_tweens[leaf] = tween
	if after > 0.0:
		tween.tween_interval(after)
	tween.tween_property(leaf, "rotation:y", angle, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(_settle.bind(leaf))


## Solid again once nobody is standing in it.
func _settle(leaf: AnimatableBody3D) -> void:
	while is_inside_tree() and _blocked(leaf):
		await get_tree().create_timer(0.2, false, true).timeout
		if _tweens.has(leaf) and _tweens[leaf].is_running():
			return
	leaf.collision_layer = 1


func _blocked(leaf: AnimatableBody3D) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D if is_inside_tree() else null
	if player == null:
		return false
	var at := leaf.to_local(player.global_position)
	var back := -DEEP if leaf == _shelves else -0.03
	return at.x > -0.36 and at.x < WIDE + 0.36 and at.z > back - 0.36 and at.z < 0.4 and absf(at.y) < 2.0


func _describe() -> void:
	_velvet.collision_layer = 0 if shelves_open else Interactable.LAYER
	_shelf_handle.collision_layer = Interactable.LAYER if shelves_open else 0
	_knock.prompt = "Close the door" if door_open else "Knock"
	_inside.prompt = "Close the door" if door_open else "Open the door"


# --- The voice

func _on_knock() -> void:
	if door_open:
		_show(shelves_open, false)
		return
	if asking:
		return
	sound("jazz_front_knock", Vector3(0, 1.3, 0.1), -3.0)
	asking = true
	await get_tree().create_timer(1.3, false).timeout
	if not asking or not is_inside_tree():
		return
	sound("jazz_front_hatch", Vector3(0, 1.5, 0.1), -4.0)
	create_tween().tween_property(_shutter, "position:x", HATCH.x + 0.29, 0.22)
	_eyes.show()
	var club := Lull.of(self)
	if club != null and club.hiding:
		_let_in("raid", "")
		return
	if let_in > 0 and club != null and club.has_marked("password") and let_in % 3 != 0:
		_let_in("again_%d" % (let_in % 2 + 1), "")
		return
	_voice.speak("jazz_front/ask_%d" % (let_in % 3 + 1))
	var others: Array[String] = ["monday", "wednesday", "friday", "saturday"]
	others.shuffle()
	_answers = [RIGHT, "thursday", others[0]]
	_answers.shuffle()
	_answers.append("looking")
	Captions.offer(self, _answers.map(func(id: String) -> String: return WORDS.get(id, "Just looking.")))
	_left = PATIENCE
	set_process(true)
	set_process_unhandled_input(true)


func _unhandled_input(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked < 0 or picked >= _answers.size() or not asking:
		return
	get_viewport().set_input_as_handled()
	_let_in(_answers[picked], _answers[picked])


func _process(delta: float) -> void:
	_left -= delta
	_look(delta)
	if not LullFront.player_near(self, Vector3(0, 0, 0.6), 4.5):
		_stop_asking()
	elif _left <= 0.0:
		_let_in("silence", "")


## Whatever they said, the door opens.
func _let_in(line: String, said: String) -> void:
	set_process_unhandled_input(false)
	Captions.offer(self, [])
	_left = INF
	let_in += 1
	_voice.speak("jazz_front/" + line)
	if said == RIGHT:
		var club := Lull.of(self)
		if club != null:
			(club.memory.get_or_add("front", {}) as Dictionary)["knew_the_word"] = true
	await get_tree().create_timer(2.4, false).timeout
	if not is_inside_tree() or not asking:
		return
	Lull.mark(self, "password")
	_show(true, true)


func _stop_asking() -> void:
	if not asking:
		return
	asking = false
	Captions.offer(self, [])
	set_process(false)
	set_process_unhandled_input(false)
	_eyes.hide()
	create_tween().tween_property(_shutter, "position:x", HATCH.x, 0.25)


## The eyes follow whoever is there, and blink.
func _look(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := _eyes.to_local(camera.global_position).normalized()
	for eye: Node in _eyes.get_children():
		(eye.get_node(^"Iris") as Node3D).position = Vector3(clampf(at.x, -0.8, 0.8) * 0.01, clampf(at.y, -0.7, 0.7) * 0.004, 0.0025)
	_blink -= delta
	_eyes.scale.y = 0.08 if _blink < 0.0 else 1.0
	if _blink < -0.12:
		_blink = randf_range(1.2, 4.0)


## Music comes through the wall while the band isn't playing in the hall for the player to hear.
func _listen() -> void:
	var band := LullBand.of(self)
	var club := Lull.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var wanted := not door_open and player != null and to_local(player.global_position).z > 0.0 and LullFront.player_near(self, Vector3.ZERO, 9.0) \
			and not (band != null and band.playing) and not (club != null and club.hiding)
	if wanted != _music.playing:
		_music.playing = wanted


func capture() -> Dictionary:
	return {"shelves": shelves_open, "door": door_open, "let_in": let_in}


func restore(state: Dictionary) -> void:
	let_in = int(state.get("let_in", 0))
	_show(bool(state.get("shelves", false)), bool(state.get("door", false)), true)
