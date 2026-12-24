class_name DecorCase
extends Prop
## A glass case of souvenirs. The player leans in to read the card, and in one
## of them can look at some film through a loupe.

## The words on each card.
const CARDS: Dictionary[String, Array] = {
	"camera": ["Hand-Cranked Camera", "Two turns a second, and count aloud.\nIt was put away with the crank straight down.\nIt never stays there."],
	"director": ["Chair and Megaphone", "Left on the stage after a personal\nappearance. He said he would send\nfor them."],
	"tickets": ["Tickets and Programs", "Opening night sold out at 600 seats.\nThe last ticket torn was No. 611."],
	"loupe": ["Twelve Frames", "Cut from The Bat Whispers, 1930.\nThe editor asked for an empty window.\nThe first seven are all right."],
	"model": ["The Halcyon in Miniature", "One inch to eight feet. Finished before\nthe house was. The maker put in one\npatron and would not say who."],
}
const PROMPTS: Dictionary[String, String] = {"loupe": "Use the loupe"}
const INK := Color(0.13, 0.08, 0.05)
const RED := Color(0.36, 0.05, 0.05)

@export_enum("camera", "director", "tickets", "loupe", "model") var contents := "camera"
## Where the shelf is. The tall case has a lower one.
@export var shelf := 0.9

var loupe: DecorLoupe

var _station: PropStation
var _crank: Node3D


func _ready() -> void:
	var inside := pivot(Vector3(0, shelf, 0))
	inside.name = "Inside"
	match contents:
		"director":
			_director(inside)
		"tickets":
			_tickets(inside)
		"loupe":
			_loupe_table(inside)
		"model":
			_model(inside)
		_:
			_camera(inside)
	_card(inside)
	var glow := lamp(Vector3(0, 1.42, 0.08), Color(1.0, 0.84, 0.6), 0.55, 1.5)
	glow.distance_fade_begin = 10.0
	glow.distance_fade_length = 3.0
	var eye := Vector3(0, 1.36, 0.64)
	var focus := Vector3(0, shelf + 0.16, 0.02)
	if loupe != null:
		focus = to_local(loupe.global_position)
		eye = focus + (loupe.basis.z * 0.4)
	elif shelf < 0.7:
		eye = Vector3(0, 1.2, 1.05)
		focus = Vector3(0, shelf + 0.4, 0)
	_station = station(PROMPTS.get(contents, "Look in the case"), "Mouse or [W] [A] [S] [D]  Slide the loupe" if loupe != null else "",
			Vector3(1.0, 1.5 - shelf, 0.5), Vector3(0, (1.5 + shelf) / 2.0, 0.02), eye, focus)
	_station.field_of_view = 40.0 if loupe != null else 50.0
	_station.event_name = &"item_read"
	_station.pressed.connect(_on_pressed)
	if loupe != null: # Its card is out of sight from there.
		_station.began.connect(func() -> void: Captions.say(self, String(CARDS.loupe[1]).replace("\n", " "), 7.0))
	Blocks.light_from_probes(self)


func _process(delta: float) -> void:
	if loupe != null and _station.in_use():
		var stick := _station.stick()
		if stick != Vector2.ZERO:
			loupe.slide(Vector2(stick.x, -stick.y) * delta * 0.09)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		_station.leave()
	elif loupe != null and event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).relative
		loupe.slide(Vector2(by.x, -by.y) * 0.00022)


func _card(inside: Node3D) -> void:
	var words_here: Array = CARDS[contents]
	var card := pivot(Vector3(0.0 if loupe == null else 0.31, 0.055, 0.185 if loupe == null else 0.12), inside)
	if contents in ["model", "director", "tickets"]:
		card.position.x = 0.3
	if contents == "director": # Read from farther away.
		card.scale = Vector3.ONE * 1.5
		card.position = Vector3(0.27, 0.075, 0.16)
	card.rotation.x = deg_to_rad(-48)
	var board := pivot(Vector3.ZERO, card)
	rounded(Vector3(0.216, 0.106, 0.008), 0.003, Vector3(0, 0, -0.005), "brass", board)
	box(Vector3(0.204, 0.094, 0.003), Vector3.ZERO, "#dccfa8 r0.85", board)
	DecorParts.merge(board)
	for line: int in 2:
		var said := words(words_here[line], 0.0145 if line == 0 else 0.0098, Vector3(0, 0.031 if line == 0 else -0.012, 0.0022), RED if line == 0 else INK,
				"deco" if line == 0 else "serif", card)
		said.shaded = true
		said.visibility_range_end = 5.0


# Contents ---------------------------------------------------------------

func _camera(inside: Node3D) -> void:
	var all := pivot(Vector3(-0.02, 0, -0.05), inside)
	all.rotation.y = deg_to_rad(28)
	var still := pivot(Vector3.ZERO, all)
	rounded(Vector3(0.34, 0.03, 0.26), 0.008, Vector3(0, 0.015, 0), "#4a0c12 r0.9", still)
	rounded(Vector3(0.15, 0.2, 0.25), 0.006, Vector3(0, 0.135, -0.01), "walnut", still)
	for x: float in [-0.074, 0.074]: # Brass on every corner.
		for z: float in [-0.134, 0.114]:
			box(Vector3(0.012, 0.204, 0.012), Vector3(x, 0.135, z), "brass", still)
		box(Vector3(0.006, 0.008, 0.25), Vector3(x, 0.232, -0.01), "brass", still)
		box(Vector3(0.006, 0.008, 0.25), Vector3(x, 0.038, -0.01), "brass", still)
	var front: Array[Vector2] = [Vector2(0, 0), Vector2(0.046, 0), Vector2(0.046, 0.012), Vector2(0.034, 0.016), Vector2(0.034, 0.05), Vector2(0.04, 0.054), Vector2(0.04, 0.07), Vector2(0.031, 0.07), Vector2(0.028, 0.05)]
	lathe(front, Vector3(0, 0.14, 0.114), "brass", still).rotation.x = PI / 2.0
	ball(0.029, Vector3(0, 0.14, 0.152), "#0b1220 r0.05 m0.3", still)
	for z: float in [-0.072, 0.058]: # Two round magazines on top.
		cylinder(0.064, 0.07, Vector3(0, 0.3, z), "#17100d r0.45", still).rotation.z = PI / 2.0
		cylinder(0.05, 0.076, Vector3(0, 0.3, z), "#17100d r0.45", still).rotation.z = PI / 2.0
		cylinder(0.014, 0.084, Vector3(0, 0.3, z), "brass", still).rotation.z = PI / 2.0
	box(Vector3(0.05, 0.05, 0.13), Vector3(0, 0.255, -0.007), "#17100d r0.45", still)
	rounded(Vector3(0.028, 0.034, 0.17), 0.005, Vector3(-0.094, 0.2, -0.01), "brass", still) # The finder.
	cylinder(0.024, 0.01, Vector3(0.08, 0.12, -0.03), "brass", still).rotation.z = PI / 2.0
	cylinder(0.02, 0.005, Vector3(-0.077, 0.1, -0.05), "#e9dcba r0.5", still).rotation.z = PI / 2.0
	DecorParts.merge(still)
	_crank = pivot(Vector3(0.088, 0.12, -0.03), all)
	var arm := pivot(Vector3.ZERO, _crank)
	cylinder(0.008, 0.02, Vector3(0.004, 0, 0), "brass", arm).rotation.z = PI / 2.0
	rounded(Vector3(0.007, 0.085, 0.013), 0.003, Vector3(0.012, -0.036, 0), "brass", arm)
	cylinder(0.009, 0.045, Vector3(0.036, -0.072, 0), "walnut", arm).rotation.z = PI / 2.0
	DecorParts.merge(arm)
	# Nobody ever sees it move.
	var watcher := VisibleOnScreenNotifier3D.new()
	watcher.aabb = AABB(Vector3(-0.6, 0, -0.3), Vector3(1.2, 1.7, 0.6))
	watcher.screen_exited.connect(turn_crank)
	add_child(watcher)
	for i: int in 3: # Film cans beside it.
		var can := cylinder(0.075 - i * 0.004, 0.024, Vector3(-0.32 + i * 0.006, 0.012 + i * 0.025, -0.04), "#4c5a50 r0.5 m0.5", inside)
		can.name = "Can%d" % i
	var slate := rounded(Vector3(0.17, 0.13, 0.008), 0.003, Vector3(0.33, 0.075, -0.08), "#1b1d1c r0.9", inside)
	slate.rotation.x = -0.3
	words("SCENE  6\nTAKE  9", 0.026, Vector3(0.33, 0.077, -0.074), Color(0.82, 0.8, 0.72), "hand", inside).rotation.x = -0.3


func turn_crank() -> void:
	_crank.rotation.x += deg_to_rad(randf_range(50, 130))


func _director(inside: Node3D) -> void:
	# The folded chair, leaning on the back of the case.
	var chair := pivot(Vector3(-0.1, 0.0, -0.13), inside)
	chair.rotation = Vector3(deg_to_rad(-7), 0, deg_to_rad(3))
	for side: float in [-1.0, 1.0]:
		var x := side * 0.075
		rounded(Vector3(0.028, 0.84, 0.03), 0.006, Vector3(side * 0.21, 0.42, 0), "wood", chair) # Uprights.
		rounded(Vector3(0.03, 0.03, 0.09), 0.008, Vector3(side * 0.21, 0.58, 0.035), "wood", chair)
		var leg := rounded(Vector3(0.026, 0.5, 0.018), 0.005, Vector3(x * 0.3, 0.24, 0.024 + side * 0.01), "wood", chair)
		leg.rotation.z = side * 0.72
		rounded(Vector3(0.12, 0.026, 0.03), 0.006, Vector3(side * 0.17, 0.015, 0.02), "wood", chair)
	cylinder(0.008, 0.05, Vector3(0, 0.24, 0.03), "brass", chair).rotation.x = PI / 2.0
	for i: int in 7: # The seat, hanging in a fold, and the back drawn tight.
		var t := (i - 3) / 3.0
		box(Vector3(0.062, 0.05, 0.01), Vector3(t * 0.17, 0.455 - 0.05 * (1.0 - t * t), 0.03), "#7a1218 r0.95", chair).rotation.z = t * 0.5
	box(Vector3(0.45, 0.17, 0.008), Vector3(0, 0.735, 0.018), "#7a1218 r0.95", chair)
	DecorParts.merge(chair)
	words("DIRECTOR", 0.075, Vector3(0, 0.735, 0.0235), Color(0.9, 0.82, 0.62), "deco", chair)
	# The megaphone stands on its bell.
	var horn := pivot(Vector3(0.29, 0.0, -0.09), inside)
	lathe([Vector2(0.115, 0), Vector2(0.12, 0.004), Vector2(0.118, 0.012), Vector2(0.026, 0.4), Vector2(0.034, 0.425), Vector2(0.03, 0.428), Vector2(0.02, 0.4)],
			Vector3.ZERO, "#17100d r0.35", horn)
	lathe([Vector2(0.1201, 0.002), Vector2(0.1225, 0.006), Vector2(0.1195, 0.014), Vector2(0.1185, 0.012)], Vector3.ZERO, "brass", horn)
	lathe([Vector2(0.0935, 0.12), Vector2(0.095, 0.121), Vector2(0.079, 0.186), Vector2(0.077, 0.186)], Vector3.ZERO, "#7a1218 r0.95", horn)
	lathe([Vector2(0.0268, 0.4), Vector2(0.036, 0.424), Vector2(0.034, 0.43), Vector2(0.026, 0.428)], Vector3.ZERO, "brass", horn)
	tube([Vector3(0, 0.22, 0.068), Vector3(0, 0.235, 0.115), Vector3(0, 0.31, 0.1), Vector3(0, 0.32, 0.045)], 0.007, "brass", horn)
	DecorParts.merge(horn)
	# A cap on the floor of the case.
	var cap := pivot(Vector3(-0.24, 0.0, 0.1), inside)
	part(Shapes.sphere(Vector3(0.24, 0.13, 0.26), Blocks.material("#6b5a40 r1")), Vector3(0, 0.035, 0), cap)
	part(Shapes.sphere(Vector3(0.17, 0.018, 0.14), Blocks.material("#6b5a40 r1")), Vector3(0.02, 0.014, 0.12), cap)
	ball(0.011, Vector3(0, 0.1, 0), "#6b5a40 r1", cap)
	DecorParts.merge(cap)


func _tickets(inside: Node3D) -> void:
	var still := pivot(Vector3.ZERO, inside)
	var rolls: Array[Array] = [[-0.33, 0.05, 0.085, "#cf7a62 r0.9"], [-0.2, -0.1, 0.07, "#dccb9c r0.9"], [-0.34, -0.12, 0.06, "#7f9a8c r0.9"]]
	for roll: Array in rolls: # Rolls on their sides, wound in rings.
		for ring: int in 3:
			cylinder(roll[2] * (1.0 - ring * 0.22), 0.062 + ring * 0.003, Vector3(roll[0], 0.033, roll[1]), roll[3] if ring % 2 == 0 else "#8d6b4c r0.9", still)
		cylinder(0.014, 0.0705, Vector3(roll[0], 0.034, roll[1]), "#17100d r0.45", still)
	box(Vector3(0.42, 0.012, 0.012), Vector3(0.14, 0.012, 0.02), "brass", still) # A rest for the programs.
	box(Vector3(0.42, 0.24, 0.01), Vector3(0.14, 0.115, -0.108), "walnut", still).rotation.x = deg_to_rad(-26)
	DecorParts.merge(still)
	var printed: Array[Dictionary] = []
	var lean := Basis(Vector3.RIGHT, deg_to_rad(-26))
	for i: int in 3:
		printed.append({"at": Vector3(0.0 + i * 0.14, 0.128 + (i % 2) * 0.006, -0.094 + i * 0.002), "size": Vector2(0.15, 0.225), "part": Rect2(0.5 if i != 1 else 0.75, 0, 0.25, 0.5),
				"turn": lean * Basis(Vector3.BACK, (1 - i) * 0.07)})
	for i: int in 8: # A run of tickets that has come off its roll.
		var along := i * 0.052
		printed.append({"at": Vector3(-0.235 + along, 0.006 + 0.012 * absf(sin(i * 1.3)), 0.055 + 0.02 * sin(i * 0.7)), "size": Vector2(0.0525, 0.079),
				"part": Rect2(0.5 + (i % 4) * 0.125, 0.5, 0.125, 0.25), "turn": Basis(Vector3.UP, -0.12 * cos(i * 0.7)) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.UP, 0.16 * sin(i * 1.3 + 0.6))})
	for i: int in 3: # Loose stubs.
		printed.append({"at": Vector3(0.25 + i * 0.06, 0.003 + i * 0.001, 0.05 + (i % 2) * 0.03), "size": Vector2(0.0525, 0.079),
				"part": Rect2(0.5 + (i + 1) * 0.125, 0.75, 0.125, 0.25), "turn": Basis(Vector3.UP, 0.5 - i * 0.55) * Basis(Vector3.RIGHT, -PI / 2.0)})
	part(DecorParts.pictures(printed, DecorParts.paper("papers", 0.14)), Vector3.ZERO, inside)


func _loupe_table(inside: Node3D) -> void:
	loupe = DecorLoupe.new()
	loupe.name = "LightTable"
	loupe.position = Vector3(-0.04, 0.15, 0.0)
	loupe.rotation.x = deg_to_rad(-52)
	inside.add_child(loupe)
	loupe.build(self)
	var still := pivot(Vector3.ZERO, inside)
	box(Vector3(0.3, 0.13, 0.05), Vector3(-0.04, 0.065, -0.09), "walnut", still)
	# An empty reel, and scissors that somebody was in the middle of using.
	for x: float in [-0.385, -0.345]:
		cylinder(0.105, 0.003, Vector3(x, 0.107, -0.1), "metal", still).rotation.z = PI / 2.0
	cylinder(0.035, 0.04, Vector3(-0.365, 0.107, -0.1), "metal_dark", still).rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var blade := box(Vector3(0.011, 0.003, 0.11), Vector3(0.28 + side * 0.008, 0.004, -0.09), "chrome", still)
		blade.rotation.y = side * 0.16
		part(Shapes.tube(_ring_path(0.019), 0.0035, Blocks.material("#17100d r0.45"), 6), Vector3(0.28 - side * 0.02, 0.006, -0.015), still)
	DecorParts.merge(still)


func _ring_path(radius: float) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in 17:
		path.append(Vector3(cos(TAU * i / 16.0) * radius, 0, sin(TAU * i / 16.0) * radius * 1.3))
	return path


## The house cut in half, with the screen on the left.
func _model(inside: Node3D) -> void:
	const LONG := 0.76
	const DEEP := 0.26
	var all := pivot(Vector3(0, 0, -0.07), inside)
	var still := pivot(Vector3.ZERO, all)
	rounded(Vector3(LONG + 0.08, 0.03, DEEP + 0.06), 0.006, Vector3(0, 0.015, 0), "walnut", still)
	box(Vector3(LONG, 0.36, 0.012), Vector3(0, 0.21, -DEEP / 2.0), "#4a0c12 r0.9", still)
	box(Vector3(0.012, 0.36, DEEP), Vector3(-LONG / 2.0, 0.21, 0), "#4a0c12 r0.9", still)
	box(Vector3(0.012, 0.36, DEEP), Vector3(LONG / 2.0, 0.21, 0), "#4a0c12 r0.9", still)
	box(Vector3(LONG + 0.02, 0.012, DEEP * 0.62), Vector3(0, 0.392, -DEEP * 0.19), "walnut", still)
	for i: int in 9: # Gilt ribs up the wall, and lamps between them.
		var x := -LONG / 2.0 + 0.05 + i * 0.083
		box(Vector3(0.008, 0.35, 0.008), Vector3(x, 0.21, -DEEP / 2.0 + 0.009), "brass", still)
		if i < 8:
			box(Vector3(0.007, 0.02, 0.006), Vector3(x + 0.041, 0.25, -DEEP / 2.0 + 0.009), "#ffd9a0 r0.5 g2.4", still)
	var ramp := Shapes.prism(PackedVector2Array([Vector2(-0.3, 0.03), Vector2(0.374, 0.03), Vector2(0.374, 0.1), Vector2(-0.3, 0.036)]), DEEP - 0.01, Blocks.material("#4a1f1f r1"))
	part(ramp, Vector3.ZERO, still)
	box(Vector3(0.07, 0.03, DEEP - 0.01), Vector3(-0.338, 0.045, 0), "wood", still) # The stage.
	for z: float in [-0.108, 0.108]:
		box(Vector3(0.02, 0.29, 0.02), Vector3(-0.325, 0.19, z), "brass", still)
	box(Vector3(0.02, 0.02, 0.235), Vector3(-0.325, 0.33, 0), "brass", still)
	box(Vector3(0.21, 0.012, DEEP - 0.01), Vector3(0.265, 0.215, 0), "walnut", still) # The balcony.
	box(Vector3(0.006, 0.03, DEEP - 0.01), Vector3(0.162, 0.232, 0), "brass", still)
	box(Vector3(0.06, 0.09, 0.1), Vector3(0.342, 0.3, 0), "#17100d r0.45", still) # The booth.
	box(Vector3(0.004, 0.014, 0.018), Vector3(0.31, 0.3, 0), "#ffe7b8 r0.5 g3", still)
	DecorParts.merge(still)
	var picture: Array[Dictionary] = [{"at": Vector3(-0.368, 0.19, 0), "size": Vector2(0.19, 0.142), "part": Rect2(0.5 + 0.08 * 0.5, 0.09 * 0.5, 0.84 * 0.5, 0.7 * 0.5),
			"turn": Basis(Vector3.UP, PI / 2.0)}]
	part(DecorParts.pictures(picture, DecorParts.paper("cards_moon", 1.3)), Vector3.ZERO, all)
	var beam := Shapes.prism(PackedVector2Array([Vector2(0.31, 0.303), Vector2(-0.366, 0.255), Vector2(-0.366, 0.125), Vector2(0.31, 0.297)]), 0.1, Blocks.material("#ffe2a8 r1 a0.07 g0.35"))
	part(beam, Vector3.ZERO, all).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Every seat in the house.
	var chair := pivot(Vector3.ZERO)
	box(Vector3(0.013, 0.004, 0.011), Vector3(0, 0.008, 0), "#8e1620 r0.8", chair)
	box(Vector3(0.004, 0.018, 0.011), Vector3(0.007, 0.012, 0), "#8e1620 r0.8", chair)
	var seat := ManagerParts.merged(chair)
	chair.free()
	var places: Array[Transform3D] = []
	for row: int in 14:
		for number: int in 16:
			var x := -0.25 + row * 0.044
			places.append(Transform3D(Basis.IDENTITY, Vector3(x, 0.036 + (x + 0.3) / 0.674 * 0.064, _seat_z(number))))
	for row: int in 3:
		for number: int in 16:
			places.append(Transform3D(Basis.IDENTITY, Vector3(0.195 + row * 0.036, 0.222 + row * 0.006, _seat_z(number))))
	ManagerParts.many(seat, places, all)
	var patron := pivot(places[5 * 16 + 8].origin, all) # Row F, the ninth along.
	ball(0.0048, Vector3(-0.001, 0.026, 0), "#e9dcba r0.8", patron)
	cylinder(0.005, 0.014, Vector3(-0.001, 0.015, 0), "#15131a r0.9", patron)


## Seats in two blocks with an aisle down the middle.
func _seat_z(number: int) -> float:
	return (number - 7.5) * 0.0132 + (0.012 if number > 7 else -0.012)
