extends Prop
## Five unlabeled minerals and five tests. Work out which is which.

const NAMES: Array[String] = ["Quartz", "Calcite", "Fluorite", "Hematite", "Magnetite"]
const TESTS: Array[String] = ["Hand lens", "Steel nail", "Streak plate", "Drop of acid", "Magnet"]
## Which mineral lies in each tray, as an index into NAMES.
const ORDER: Array[int] = [2, 4, 0, 1, 3]
## What each test shows, by mineral and then by test.
const RESULTS: Array[Array] = [
	["Clear and glassy. It breaks in curves, like a bottle.", "The nail does not mark it.", "It scratches the plate and leaves no streak.", "The drop does not fizz.", "The magnet does not pull it."],
	["Clear. It breaks into slanted blocks.", "The nail leaves a groove.", "A white streak.", "It fizzes hard.", "The magnet does not pull it."],
	["Clear. The corners are broken off flat.", "The nail leaves a groove, if you press.", "A white streak.", "The drop does not fizz.", "The magnet does not pull it."],
	["Black, with a silver shine in places.", "The nail barely marks it.", "A red streak.", "The drop does not fizz.", "A very weak pull."],
	["Black, dull and heavy.", "The nail slides off.", "A black streak.", "The drop does not fizz.", "It snaps onto the magnet."],
]

## Names given so far, by tray. -1 is none.
var answers: Array[int] = [-1, -1, -1, -1, -1]
var tray := 0
var test := 0

var _station: PropStation
var _tags: Array[Label3D] = []
var _tools: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _stones: Array[Node3D] = []
var _ring: Node3D
var _naming := false
var _streaks: Array[MeshInstance3D] = []
var _tween: Tween


func _ready() -> void:
	remember()
	for i: int in 5:
		var at := Vector3((i - 2) * 0.24, 0.8, -0.08)
		_tray(at)
		var home := pivot(at + Vector3(0, 0.035, 0))
		_stone(ORDER[i], home)
		_stones.append(home)
		var card := box(Vector3(0.18, 0.045, 0.004), at + Vector3(0, 0.03, 0.105), "#efe6cf r0.8")
		card.rotation.x = -0.5
		_tags.append(words("", 0.026, Vector3(0, 0, 0.004), Color("2a2620"), "typed", card))
	_make_tools()
	_ring = pivot(Vector3.ZERO)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.094
	rim.outer_radius = 0.1
	rim.material = Blocks.material("#ffd27a g1.2")
	part(rim, Vector3.ZERO, _ring)
	_ring.visible = false
	_station = station("Test the minerals", "", Vector3(1.3, 0.3, 0.6), Vector3(0, 0.92, 0.0), Vector3(0, 1.36, 0.5), Vector3(0, 0.78, 0.05))
	_station.field_of_view = 70.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_naming = false
		_ring.visible = true
		fact("museum/mineral_test")
		_choose())
	_station.finished.connect(func() -> void:
		_ring.visible = false
		Captions.hush(self))
	lamp(Vector3(0, 1.75, 0.2), Color("fff0dc"), 1.1, 1.7)
	_show_tags()


func solved() -> int:
	var right := 0
	for i: int in 5:
		if answers[i] == ORDER[i]:
			right += 1
	return right


func result(of_tray: int, of_test: int) -> String:
	return RESULTS[ORDER[of_tray]][of_test]


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked >= 0 and picked < 5:
		if _naming:
			answer(picked)
		else:
			run_test(picked)
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		tray = posmod(tray + (1 if event.is_action_pressed(&"right") else -1), 5)
		_naming = false
		sound("click", Vector3(0, 0.8, 0), -16.0)
		_choose()
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		_naming = not _naming
		_choose()


func _choose() -> void:
	_ring.position = Vector3((tray - 2) * 0.24, 0.808, -0.08)
	_station.say_hint("[A] [D]  Next stone      [E]  " + ("Test it" if _naming else "Name it") + "      [Esc]  Step back")
	Captions.offer(self, NAMES if _naming else TESTS)


func run_test(which: int) -> void:
	test = which
	var tool_node := _tools[which]
	if _tween != null:
		_tween.kill()
		for i: int in 5:
			_tools[i].position = _homes[i]
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	var over := _ring.position + Vector3(0.0, 0.1, 0.02)
	_tween.tween_property(tool_node, "position", over, 0.3)
	_tween.tween_callback(func() -> void:
		sound(["click", "museum_scrape", "museum_scrape", "museum_plop", "click"][which], over, -12.0, 1.3 if which == 1 else 1.0)
		if which == 3 and ORDER[tray] == 1:
			sound("museum_fizz", over, -10.0)
		if which == 2:
			_streaks[tray].visible = ORDER[tray] != 0
		if which == 4 and ORDER[tray] == 4:
			_hop(_stones[tray])
		Captions.say(self, RESULTS[ORDER[tray]][which], 4.5))
	_tween.tween_property(tool_node, "position", over + Vector3(0.03, 0, 0), 0.25)
	_tween.tween_interval(0.5)
	_tween.tween_property(tool_node, "position", _homes[which], 0.35)


func answer(name_index: int) -> void:
	answers[tray] = name_index
	_naming = false
	sound("click", Vector3(0, 0.8, 0))
	_show_tags()
	_choose()
	if answers.has(-1):
		Captions.say(self, "You write %s on the card." % NAMES[name_index].to_lower())
	elif solved() == 5:
		sound("right", Vector3(0, 0.9, 0), -8.0)
		fact("museum/minerals_named")
		Captions.say(self, "All five are right.")
	else:
		sound("wrong", Vector3(0, 0.9, 0), -12.0)
		Captions.say(self, "%d of 5 are right. Test them again." % solved())


func capture() -> Dictionary:
	return {"answers": answers.duplicate()}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("answers", [])
	for i: int in mini(saved.size(), 5):
		answers[i] = int(saved[i])
	_show_tags()


func _show_tags() -> void:
	for i: int in 5:
		_tags[i].text = "Sample %s" % "ABCDE"[i] if answers[i] < 0 else NAMES[answers[i]] + ("" if answers.has(-1) or answers[i] == ORDER[i] else " ?")


func _hop(stone: Node3D) -> void:
	var up := create_tween()
	up.tween_property(stone, "position:y", 0.875, 0.06)
	up.tween_interval(0.35)
	up.tween_property(stone, "position:y", 0.835, 0.08)


func _tray(at: Vector3) -> void:
	rounded(Vector3(0.2, 0.02, 0.2), 0.008, at + Vector3(0, 0.01, 0), "museum_walnut")
	cylinder(0.085, 0.004, at + Vector3(0, 0.022, 0), "#17201d r0.95")


func _stone(kind: int, home: Node3D) -> void:
	var grower := MuseumCrystals.new(80 + kind)
	var look: Material
	match kind:
		0:
			grower.rock(Transform3D(Basis.IDENTITY, Vector3(0, 0.022, 0)), Vector3(0.1, 0.07, 0.08), 0.5, 0.0, 7)
			look = MuseumCrystals.material("crystal", {"deep": "#5a6268", "pale": "#f2f7fa", "glow": 0.12, "cloudy": 0.0, "grain": 30.0})
		1:
			var lean := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0.28, 0.95, 0.1), Vector3(0.22, 0, 1)), Vector3(0, 0.026, 0))
			grower.cube(lean, Vector3(0.08, 0.055, 0.062))
			look = MuseumCrystals.material("crystal", {"deep": "#6a6458", "pale": "#fbf5e6", "glow": 0.12, "cloudy": 0.0, "grain": 24.0})
		2:
			grower.diamond(Transform3D(Basis.from_euler(Vector3(0.6, 0.3, 0.75)), Vector3(0, 0.03, 0)), Vector3.ONE * 0.098)
			look = MuseumCrystals.material("crystal", {"deep": "#56606a", "pale": "#e4f0f2", "glow": 0.12, "cloudy": 0.0, "grain": 27.0})
		3:
			grower.rock(Transform3D(Basis.IDENTITY, Vector3(0, 0.022, 0)), Vector3(0.1, 0.07, 0.08), 0.35, 0.3, 11, false)
			look = Blocks.material("#2b2a2c r0.3 m0.7")
		4:
			for i: int in 4:
				grower.diamond(Transform3D(Basis.from_euler(Vector3(i, i * 1.7, 0.3)), Vector3(sin(i * 2.0) * 0.02, 0.022, cos(i * 2.0) * 0.018)), Vector3.ONE * 0.062)
			look = Blocks.material("#1c1c1e r0.55 m0.5")
	part(grower.mesh(look), Vector3.ZERO, home)


func _make_tools() -> void:
	for i: int in 5:
		var made := pivot(Vector3((i - 2) * 0.22, 0.815, 0.17))
		_tools.append(made)
		_homes.append(made.position)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.032
	rim.outer_radius = 0.039
	rim.material = Blocks.material("museum_brass")
	part(rim, Vector3.ZERO, _tools[0])
	cylinder(0.033, 0.004, Vector3.ZERO, "glass", _tools[0])
	tube([Vector3(0.036, 0, 0.0), Vector3(0.1, 0, 0.02)], 0.007, "#1a1814 r0.4", _tools[0])
	tube([Vector3(-0.05, 0, 0), Vector3(0.05, 0, 0.01)], 0.003, "steel", _tools[1])
	cylinder(0.008, 0.003, Vector3(-0.05, 0, 0), "steel", _tools[1]).rotation.z = PI / 2.0
	rounded(Vector3(0.12, 0.012, 0.07), 0.004, Vector3.ZERO, "#f2efe8 r0.8", _tools[2])
	for i: int in 5:
		var streak := box(Vector3(0.013, 0.001, 0.045), Vector3((i - 2) * 0.022, 0.0068, 0), ["#fdfdfd", "#ffffff", "#ffffff", "#7a2418 r0.9", "#141414 r0.9"][ORDER[i]], _tools[2])
		streak.visible = false
		_streaks.append(streak)
	lathe([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.021, 0.045), Vector2(0.008, 0.055), Vector2(0.008, 0.066)], Vector3(0, -0.012, 0), "#6a4a1c r0.1 a0.75", _tools[3])
	lathe([Vector2(0, 0), Vector2(0.01, 0), Vector2(0.012, 0.022), Vector2(0, 0.032)], Vector3(0, 0.054, 0), "#1a1a1a r0.7", _tools[3])
	tube([Vector3(-0.022, 0, 0.04), Vector3(-0.022, 0, -0.01), Vector3(-0.012, 0, -0.03), Vector3(0.012, 0, -0.03), Vector3(0.022, 0, -0.01), Vector3(0.022, 0, 0.04)], 0.009, "#b02018 r0.35", _tools[4])
	for x: float in [-0.022, 0.022]:
		cylinder(0.0095, 0.016, Vector3(x, 0, 0.046), "steel", _tools[4]).rotation.x = PI / 2.0
	for i: int in 5:
		words(str(i + 1), 0.022, _homes[i] + Vector3(0, -0.012, 0.06), Color("d9b468"), "sign").rotation.x = -PI / 2.0
