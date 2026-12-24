class_name MobyCabinTable
extends Prop
## The cabin table, laid in order of rank (chapter 34): Ahab at the head, then
## Starbuck, Stubb and, last down and first up, Flask. At the second bell it is
## the harpooneers'. Whoever sits down is told whose place it is, through the
## blinds of the pantry. The table, benches and plates are the prop's boxes and
## seats, in the order of PLACES.

enum { OFFICERS, HARPOONEERS }

const PLACES: Array[String] = ["ahab", "starbuck", "stubb", "flask", "tashtego", "queequeg", "daggoo"]
const FLASK := 3
const TOP := 0.765
const PLATES: Array[Vector3] = [Vector3(0, TOP, -0.98), Vector3(-0.36, TOP, -0.62), Vector3(0.36, TOP, -0.62), Vector3(0, TOP, 0.98),
	Vector3(-0.36, TOP, 0.5), Vector3(0.36, TOP, 0.5), Vector3(-0.3, TOP, 1.02)]
const MOUTHFULS: Array[int] = [6, 5, 5, 3, 7, 7, 2]
const PANTRY := Vector3(-1.7, 1.45, -2.7) ## The blinds he whispers through.
const SUSAN_STOPS := 6
const BEEF := "#5a2c20 r0.75"

@export var bell_after := 1.2

var sitting := OFFICERS
var eaten: Array[int] = [0, 0, 0, 0, 0, 0, 0]

var _seats: Array[Seat] = []
var _food: Array[Node3D] = []
var _bites: Array[Interactable] = []
var _joints: Array[Node3D] = []
var _susan: Node3D
var _butter: Interactable
var _turned := 0
var _reached := 0
var _voice: Voice
var _changing := false


func _ready() -> void:
	remember()
	_voice = Voice.add_to(self, PANTRY, -2.0)
	_voice.earshot = 7.0
	for i: int in PLATES.size():
		var helping := pivot(PLATES[i] + Vector3(0, 0.014, 0))
		helping.rotation.y = i * 1.1
		part(HotelParts.shared("moby_helping", _helping), Vector3.ZERO, helping)
		_food.append(helping)
		_bites.append(handle("Take a mouthful", Vector3(0.24, 0.09, 0.24), PLATES[i] + Vector3(0, 0.04, 0), _eat.bind(i)))
	for mesh: ArrayMesh in [HotelParts.shared("moby_joint", _joint), HotelParts.shared("moby_baron", _baron)]:
		_joints.append(part(mesh, Vector3(0.04, TOP, -0.44) if _joints.is_empty() else Vector3(0.0, TOP, -0.46)))
	_make_susan()
	FloorManager.when_complete(_find_seats)
	FloorManager.when_complete(_listen)
	MobyCabinKit.behind_back(self, 1.5, Vector3(0, TOP, 0), func() -> void:
		if _changing:
			_relay())
	_show()
	MobyCabinKit.only_near(self, 11.0)


func _listen() -> void:
	var ship := Pequod.of(self)
	if ship != null:
		ship.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"cabin_dinner":
				_changing = true)


func _find_seats() -> void:
	for node: Node in get_children():
		if node is Seat:
			var index := _seats.size()
			_seats.append(node)
			(node as Seat).used.connect(func(_player: Player) -> void: _sat_down(index))


## The place somebody is sitting at, or -1.
func seated() -> int:
	for i: int in _seats.size():
		if _seats[i].sitter != null:
			return i
	return -1


func _sat_down(index: int) -> void:
	sound("moby_cabin_chair", _seats[index].position, -12.0)
	await get_tree().create_timer(1.0, false).timeout
	if is_inside_tree() and seated() == index:
		_voice.speak("moby_cabin/seat_" + PLACES[index])


static func _helping() -> Array:
	return [HotelParts.turned(HotelParts.box(0.1, 0.018, 0.06, -0.015, 0, 0, BEEF, 0.008), Vector3(0, 14, 0)), HotelParts.turned(HotelParts.box(0.09, 0.016, 0.055, 0.0, 0.014, 0.015, "#6b372a r0.75", 0.007), Vector3(4, -18, 0)),
		HotelParts.box(0.1, 0.006, 0.012, -0.015, 0.012, -0.027, "#d8c9a4 r0.6", 0.003), [Shapes.sphere(Vector3(0.05, 0.04, 0.045), Blocks.material("#b99b62 r0.8"), 10), Transform3D(Basis.IDENTITY, Vector3(0.05, 0.02, -0.04))],
		[Shapes.sphere(Vector3(0.045, 0.036, 0.04), Blocks.material("#b99b62 r0.8"), 10), Transform3D(Basis.IDENTITY, Vector3(0.015, 0.018, -0.056))]]


static func _joint() -> Array:
	return [HotelParts.lathe([Vector2(0.02, 0.0), Vector2(0.15, 0.004), Vector2(0.19, 0.02), Vector2(0.185, 0.024), Vector2(0.14, 0.01), Vector2(0, 0.01)], 0, 0, 0, "#7d7f80 r0.45 m0.8", Vector2(1.0, 0.72)),
		HotelParts.box(0.2, 0.09, 0.13, 0, 0.012, 0, BEEF, 0.04), HotelParts.box(0.205, 0.02, 0.1, 0, 0.086, 0, "#cdb98a r0.55", 0.009), HotelParts.turned(HotelParts.cylinder(0.026, 0.3, 0.03, -0.09, 0, "#ddd2b8 r0.5"), Vector3(0, 0, 84))]


## “A great baron of salt-junk, seemingly quarried out of the solid ox.”
static func _baron() -> Array:
	return [HotelParts.lathe([Vector2(0, 0), Vector2(0.2, 0.002), Vector2(0.235, 0.04), Vector2(0.222, 0.042), Vector2(0.19, 0.016), Vector2(0, 0.016)], 0, 0, 0, "moby_timber_loose"),
		HotelParts.turned(HotelParts.box(0.31, 0.19, 0.21, 0, 0.02, 0, BEEF, 0.06), Vector3(0, 12, 0)), HotelParts.turned(HotelParts.box(0.3, 0.05, 0.19, 0, 0.18, 0, "#cdb98a r0.55", 0.022), Vector3(0, 12, 0)),
		HotelParts.turned(HotelParts.box(0.018, 0.018, 0.2, 0.1, 0.24, 0.05, "#54585b r0.35 m0.85", 0.004), Vector3(-38, 30, 0)),
		HotelParts.turned(HotelParts.cylinder(0.045, 0.44, -0.02, -0.12, 0.01, "#ddd2b8 r0.5"), Vector3(0, 12, 82))]


func _make_susan() -> void:
	_susan = pivot(Vector3(0, TOP, 0.0))
	part(HotelParts.shared("moby_susan", func() -> Array:
		const WOOD := "moby_beam_loose"
		const PEWTER := "#7d7f80 r0.45 m0.8"
		var parts: Array = [HotelParts.lathe([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.09, 0.02), Vector2(0.05, 0.03), Vector2(0.05, 0.045), Vector2(0.23, 0.05), Vector2(0.24, 0.055), Vector2(0.24, 0.078), Vector2(0.23, 0.08), Vector2(0.226, 0.066), Vector2(0, 0.066)], 0, 0, 0, WOOD),
			# The castor: a stand with vinegar, pepper, mustard and something else
			HotelParts.cylinder(0.13, 0.012, 0, 0.066, 0, PEWTER), HotelParts.cylinder(0.01, 0.2, 0, 0.07, 0, PEWTER),
			HotelParts.tube([Vector3(-0.022, 0.27, 0), Vector3(-0.02, 0.295, 0), Vector3(0, 0.305, 0), Vector3(0.02, 0.295, 0), Vector3(0.022, 0.27, 0), Vector3(0, 0.262, 0), Vector3(-0.022, 0.27, 0)], 0.004, PEWTER)]
		for i: int in 4:
			var a := TAU * i / 4.0 + 0.4
			parts.append(HotelParts.lathe([Vector2(0, 0), Vector2(0.019, 0.001), Vector2(0.021, 0.05), Vector2(0.009, 0.075), Vector2(0.008, 0.095), Vector2(0.012, 0.1), Vector2(0.008, 0.115), Vector2(0, 0.118)], cos(a) * 0.042, 0.078, sin(a) * 0.042, ["#4a2418 r0.15", "#8a7a52 r0.2", "#a8842e r0.25", "#2c3a34 r0.15"][i]))
		# Butter at +Z, then around: molasses, salt, biscuit, pickles, cheese
		parts.append(HotelParts.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.055, 0.02), Vector2(0.05, 0.022), Vector2(0, 0.012)], 0, 0.066, 0.165, "#cfc7b2 r0.3"))
		parts.append(HotelParts.box(0.06, 0.032, 0.045, 0, 0.08, 0.165, "#e0b84c r0.5", 0.008))
		var ring: Array[Vector3] = []
		for i: int in 6:
			var a := TAU * i / 6.0
			ring.append(Vector3(sin(a) * 0.165, 0.066, cos(a) * 0.165))
		parts.append(HotelParts.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.036, 0.03), Vector2(0.02, 0.06), Vector2(0.024, 0.066), Vector2(0, 0.06)], ring[1].x, ring[1].y, ring[1].z, "#5b3a26 r0.35"))
		parts.append(HotelParts.lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.014, 0.012), Vector2(0.036, 0.03), Vector2(0.032, 0.032), Vector2(0, 0.022)], ring[2].x, ring[2].y, ring[2].z, PEWTER))
		for k: int in 4:
			parts.append(HotelParts.cylinder(0.075, 0.011, ring[3].x + 0.004 * (k % 2), ring[3].y + k * 0.0115, ring[3].z, "#b99a68 r0.95"))
		parts.append(HotelParts.lathe([Vector2(0, 0), Vector2(0.036, 0.002), Vector2(0.04, 0.05), Vector2(0.034, 0.06), Vector2(0.03, 0.05), Vector2(0, 0.045)], ring[4].x, ring[4].y, ring[4].z, "#6b7466 r0.35"))
		parts.append(HotelParts.turned(HotelParts.box(0.08, 0.035, 0.05, ring[5].x, ring[5].y, ring[5].z, "#c2974a r0.6", 0.006), Vector3(0, 30, 0)))
		return parts), Vector3.ZERO, _susan)
	handle("Turn the lazy Susan", Vector3(0.36, 0.2, 0.36), Vector3(0, TOP + 0.18, 0), func(_player: Player) -> void: spin())
	_butter = handle("Take some butter", Vector3(0.12, 0.08, 0.1), Vector3(0, 0.1, 0.2), func(_player: Player) -> void: reach(), _susan)


## Turns the tray. It is not in the nature of things for the butter to stop at Flask.
func spin() -> void:
	var stops := 2
	if posmod(_turned + stops, SUSAN_STOPS) == 0 and seated() == FLASK:
		stops += 1
	_turned += stops
	sound("moby_cabin_susan", Vector3(0, TOP, 0), -8.0)
	var tween := create_tween()
	tween.tween_property(_susan, "rotation:y", TAU * _turned / SUSAN_STOPS, 1.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if stops == 3:
		Captions.say(self, "The butter goes by, slows, thinks better of it, and stops at Mr. Stubb.")


func reach() -> void:
	if seated() == FLASK:
		_reached += 1
		match _reached:
			1:
				Captions.say(self, "“… Flask, alas! was a butterless man!”")
			2:
				Captions.say(self, "Nobody is looking. Flask would know.")
			_:
				sound("moby_cabin_chew", Vector3(0, TOP, 0.9), -10.0)
				Captions.say(self, "“… nevertheless, strange to say, Ahab never forbade him.”")
		return
	sound("moby_cabin_plate", Vector3(0, TOP, 0), -14.0)
	Captions.say(self, "A little. Twenty cents the pound it was.")


func _eat(_player: Player, place: int) -> void:
	if eaten[place] >= MOUTHFULS[place]:
		return
	eaten[place] += 1
	sound("moby_cabin_chew", PLATES[place], -10.0, randf_range(0.94, 1.06))
	var left := MOUTHFULS[place] - eaten[place]
	_show()
	if left > 0:
		if place == FLASK:
			Captions.say(self, ["", "Two.", "One."][eaten[place]] if eaten[place] < 2 else "One more. Quickly.")
		return
	if place == FLASK:
		await get_tree().create_timer(0.9, false).timeout
		if not is_inside_tree():
			return
		sound("moby_cabin_chair_above", Vector3(0.5, TOP, -0.6), 0.0)
		Captions.say(self, "A chair scrapes. Mr. Stubb is done, and it is against holy usage for him to go up before you. That was dinner.", 6.0)
	else:
		Captions.say(self, ["Salt beef. He carves it, and eats none.", "Salt beef, cut tenderly, chewed noiselessly.", "Salt beef. It wants pepper, and conversation.", "",
				"Salt beef, with a fork mark in the table beside it.", "Salt beef, and good. There is something to be said for appetite.", "A comparatively small mouthful. It was meant to be."][place])


func _relay() -> void:
	_changing = false
	sitting = HARPOONEERS if sitting == OFFICERS else OFFICERS
	eaten.fill(0)
	_reached = 0
	sound("moby_cabin_pewter", Vector3(0, TOP, 0), -8.0)
	_show()


func _show() -> void:
	for i: int in PLACES.size():
		var laid := (i <= FLASK) == (sitting == OFFICERS)
		var left := 1.0 - eaten[i] / float(MOUTHFULS[i])
		_food[i].visible = laid and left > 0.0
		_food[i].scale = Vector3.ONE * (0.55 + 0.45 * left) * (1.35 if i > FLASK and i != 6 else 1.0)
		MobyCabinKit.enable(_bites[i], _food[i].visible)
	_joints[0].visible = sitting == OFFICERS
	_joints[1].visible = sitting == HARPOONEERS


func capture() -> Dictionary:
	return {"sitting": sitting, "eaten": eaten.duplicate()}


func restore(state: Dictionary) -> void:
	sitting = int(state.get("sitting", OFFICERS))
	var before: Array = state.get("eaten", [])
	for i: int in mini(before.size(), eaten.size()):
		eaten[i] = int(before[i])
	_show()
