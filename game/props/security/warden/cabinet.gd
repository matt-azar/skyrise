extends Prop
## Confiscated things, each with a tag. All of them still work.

const LOW := 0.65
const MIDDLE := 1.08
const HIGH := 1.52
## Name, what its tag says, where it stands, sound, loudness and pitch.
const THINGS: Array[Array] = [
	["yo-yo", "1. Yo-yo. It has kept its string.", Vector3(-0.7, HIGH, 0.05), "whoosh", 0.0, 1.0],
	["kazoo", "2. Kazoo. Confiscated in the middle of a phrase.", Vector3(-0.22, HIGH, 0.05), "security_warden_kazoo", -10.0, 1.0],
	["clockwork teeth", "3. Teeth. They stopped when they were asked to.", Vector3(0.24, HIGH, 0.05), "security_warden_teeth", -10.0, 1.0],
	["pocket oracle", "", Vector3(0.7, HIGH, 0.05), "click", -10.0, 0.7],
	["laughing bag", "5. Laughing bag. The battery is older than the joke.", Vector3(-0.7, MIDDLE, 0.05), "security_warden_laugh", -10.0, 1.0],
	["mustache", "6. Mustache. Taken from a portrait. The portrait has not asked for it back.", Vector3(-0.22, MIDDLE, 0.05), "", -10.0, 1.0],
	["snow globe", "7. Snow globe. It is this building. It snows on level 50 only.", Vector3(0.24, MIDDLE, 0.05), "security_warden_wind", -26.0, 1.8],
	["rubber duck", "8. Duck. It was facing the camera. It still is.", Vector3(0.7, MIDDLE, 0.05), "mall_squeak_1", -8.0, 1.2],
]
const ANSWERS: Array[String] = ["The oracle says: YES, BUT QUIETLY.", "The oracle says: ASK THE CHAIR.", "The oracle says: SOMEBODY KNOWS.",
	"The oracle says: NOT FROM THIS ANGLE.", "The oracle says: LOOK UP.", "The oracle says: IT IS YOUR MOVE."]

var asked := 0

var _made: Array[Node3D] = []
var _busy: Dictionary[int, bool] = {}
var _snow: Array[MeshInstance3D] = []
var _yo: Node3D
var _jaw: Node3D


func _ready() -> void:
	remember()
	words("CONFISCATED", 0.062, Vector3(0, 1.855, 0.216), Color("e8c878"), "deco")
	var card := pivot(Vector3(0, LOW, 0.08)) # The bottom shelf is kept free
	card.rotation.x = -0.35
	box(Vector3(0.3, 0.13, 0.002), Vector3(0, 0.066, 0), "#e8d9b0 r0.9", card)
	words("RESERVED", 0.05, Vector3(0, 0.085, 0.002), Color("a5402c"), "typed", card)
	words("for the next visitor", 0.024, Vector3(0, 0.04, 0.002), Color("3a2c20"), "typed", card)
	for i: int in THINGS.size():
		var at: Vector3 = THINGS[i][2]
		var thing := pivot(at)
		_made.append(thing)
		call("_make_%d" % i, thing)
		var tag := pivot(at + Vector3(0.11, 0.0, 0.1))
		tag.rotation = Vector3(-0.5, -0.12, 0)
		box(Vector3(0.05, 0.07, 0.002), Vector3(0, 0.036, 0), "#e8d9b0 r0.9", tag)
		words(str(i + 1), 0.05, Vector3(0, 0.034, 0.002), Color("a5402c"), "typed", tag)
		var use_it := handle("Try the " + String(THINGS[i][0]), Vector3(0.36, 0.3, 0.26), at + Vector3(0.02, 0.14, 0.02), func(_player: Player) -> void: play(i))
		use_it.name = "Thing%d" % (i + 1)


func play(i: int) -> void:
	if _busy.get(i, false):
		return
	_busy[i] = true
	var thing := _made[i]
	var words_said: String = THINGS[i][1]
	if i == 3:
		words_said = ANSWERS[asked % ANSWERS.size()]
		asked += 1
	Captions.say(self, words_said)
	var noise: String = THINGS[i][3]
	if noise == "whoosh":
		sound("click", thing.position, -14.0, 1.5)
	elif not noise.is_empty():
		sound(noise, thing.position, float(THINGS[i][4]), float(THINGS[i][5]))
	var moving := create_tween().set_trans(Tween.TRANS_SINE)
	var home := thing.position
	match i:
		0:
			for turn: int in 3:
				moving.tween_property(_yo, "position:y", 0.045, 0.32)
				moving.tween_property(_yo, "position:y", 0.2, 0.32)
		2:
			for bite: int in 11:
				moving.tween_property(_jaw, "rotation:x", -0.45, 0.075)
				moving.tween_property(_jaw, "rotation:x", 0.0, 0.075)
		6:
			moving.tween_property(thing, "rotation:z", 0.5, 0.25)
			moving.tween_property(thing, "rotation:z", 0.0, 0.3)
			for step: int in _snow.size():
				_snow[step].position.y = 0.15 - step % 5 * 0.012
				create_tween().tween_property(_snow[step], "position:y", 0.052, 2.0 + step % 4 * 0.6).set_delay(0.5)
		_:
			moving.tween_property(thing, "position", home + Vector3(0, 0.05, 0.03), 0.2)
			moving.tween_property(thing, "rotation:z", 0.16, 0.12)
			moving.tween_property(thing, "rotation:z", -0.16, 0.2)
			moving.tween_property(thing, "rotation:z", 0.0, 0.12)
			moving.tween_property(thing, "position", home, 0.25)
	moving.tween_callback(func() -> void: _busy[i] = false)


func _make_0(home: Node3D) -> void: # A stand with a hook, so that it can go up and down.
	tube([Vector3(-0.07, 0.0, 0), Vector3(-0.07, 0.25, 0), Vector3(-0.05, 0.27, 0), Vector3(0, 0.27, 0)], 0.005, "hotel_brass", home)
	cylinder(0.04, 0.008, Vector3(-0.07, 0.004, 0), "hotel_brass", home)
	box(Vector3(0.002, 0.22, 0.002), Vector3(0, 0.16, 0), "#efe8d2 r0.9", home)
	_yo = pivot(Vector3(0, 0.2, 0), home)
	for side: float in [-1.0, 1.0]:
		var half := lathe([Vector2(0, 0), Vector2(0.034, 0.002), Vector2(0.036, 0.012), Vector2(0.02, 0.02), Vector2(0, 0.021)], Vector3(side * 0.004, 0, 0), "#c23a2a r0.25", _yo)
		half.rotation.z = -side * PI / 2.0


func _make_1(home: Node3D) -> void:
	var body := lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.017, 0.03), Vector2(0.02, 0.09), Vector2(0.012, 0.13), Vector2(0, 0.13)], Vector3(-0.065, 0.024, 0), "#c79a34 r0.3 m0.5", home)
	body.rotation.z = -PI / 2.0
	cylinder(0.014, 0.016, Vector3(-0.02, 0.05, 0), "#a5402c r0.3", home)


func _make_2(home: Node3D) -> void:
	for upper: bool in [true, false]:
		var jaw := pivot(Vector3(0, 0.05, -0.03), home)
		if not upper:
			_jaw = pivot(Vector3(0, 0.05, -0.03), home)
			jaw = _jaw
		var way := 1.0 if upper else -1.0
		rounded(Vector3(0.08, 0.018, 0.07), 0.008, Vector3(0, way * 0.026, 0.035), "#d0626a r0.4", jaw)
		for k: int in 6:
			rounded(Vector3(0.0115, 0.02, 0.012), 0.003, Vector3(-0.03 + k * 0.012, way * 0.011, 0.062), "#f4efdf r0.25", jaw)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.026, 0.014, 0.05), 0.005, Vector3(side * 0.022, 0.007, 0), "#d9a93c r0.4", home)
	cylinder(0.012, 0.006, Vector3(0.05, 0.05, -0.02), "chrome", home).rotation.z = PI / 2.0


func _make_3(home: Node3D) -> void:
	ball(0.06, Vector3(0, 0.066, 0), "#121314 r0.12", home)
	var eye := lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.028, 0.004), Vector2(0, 0.006)], Vector3(0, 0.074, 0.054), "#2a4a8a r0.1 g0.3", home)
	eye.rotation.x = PI / 2.0 - 0.15
	lathe([Vector2(0.028, 0), Vector2(0.04, 0), Vector2(0.036, 0.014), Vector2(0.03, 0.014)], Vector3.ZERO, "hotel_brass", home)


func _make_4(home: Node3D) -> void:
	lathe([Vector2(0, 0), Vector2(0.05, 0.002), Vector2(0.062, 0.035), Vector2(0.05, 0.08), Vector2(0.018, 0.105), Vector2(0.034, 0.13), Vector2(0, 0.118)], Vector3.ZERO, "#b0532e r0.9", home)
	lathe([Vector2(0.018, 0), Vector2(0.023, 0.003), Vector2(0.018, 0.009)], Vector3(0, 0.1, 0), "#e8d9b0 r0.9", home)
	words("HA", 0.05, Vector3(0, 0.045, 0.063), Color("f0dfae"), "round", home)


func _make_5(home: Node3D) -> void:
	box(Vector3(0.14, 0.1, 0.006), Vector3(0, 0.055, 0), "#efe8d2 r0.9", home).rotation.x = -0.25
	for side: float in [-1.0, 1.0]:
		tube([Vector3(0, 0.056, 0.008), Vector3(side * 0.02, 0.062, 0.01), Vector3(side * 0.04, 0.052, 0.012), Vector3(side * 0.055, 0.06, 0.008)], 0.0085, "#1c1613 r0.95", home)


func _make_6(home: Node3D) -> void:
	lathe([Vector2(0, 0), Vector2(0.056, 0), Vector2(0.05, 0.03), Vector2(0.044, 0.04), Vector2(0, 0.04)], Vector3.ZERO, "pent_walnut", home)
	for tier: int in 4:
		box(Vector3(0.024 - tier * 0.004, 0.022, 0.024 - tier * 0.004), Vector3(0, 0.05 + tier * 0.02, 0), "#5a6f78 r0.5 g0.15", home)
	for i: int in 18:
		var turn := i * 2.4
		var reach := 0.014 + 0.022 * fmod(i * 0.618, 1.0)
		_snow.append(ball(0.0022, Vector3(cos(turn) * reach, 0.052, sin(turn) * reach), "#ffffff r0.8 g0.4", home))
	ball(0.055, Vector3(0, 0.09, 0), "#dfeef0 r0.03 a0.16", home)


func _make_7(home: Node3D) -> void:
	var yellow := "#e8b820 r0.35"
	part(Shapes.sphere(Vector3(0.09, 0.065, 0.12), Blocks.material(yellow)), Vector3(0, 0.034, -0.01), home)
	ball(0.032, Vector3(0, 0.09, 0.022), yellow, home)
	part(Shapes.sphere(Vector3(0.03, 0.012, 0.03), Blocks.material("#d8662a r0.4")), Vector3(0, 0.085, 0.055), home)
	for side: float in [-1.0, 1.0]:
		ball(0.0045, Vector3(side * 0.014, 0.1, 0.049), "#141414 r0.1", home)


func capture() -> int:
	return asked


func restore(state: Variant) -> void:
	asked = int(state)
