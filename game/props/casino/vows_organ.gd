class_name CasinoVowsOrgan
extends CasinoVowsProp
## The chapel's electric organ. It can be played from the keyboard with its tabs, and it
## plays itself for weddings, keys and all.

const GROUP := &"casino_vows_organ"
const KEY_TOP := 0.735
const FRONT := 0.36
const TABS: Array[Array] = [["DEEP\n16", "flute", -12, -8.0, "#8e2630"], ["FLUTE\n8", "flute", 0, -7.0, "#f1ebdd"], ["BRIGHT\n4", "flute", 12, -11.0, "#f1ebdd"], ["TWELFTH", "flute", 19, -17.0, "#f1ebdd"], ["REED\n8", "reed", 0, -15.0, "#d9a441"], ["TREMOLO", "", 0, 0.0, "#2fa39b"]]
const TREMOLO := 5
const TITLES: Array[String] = ["Bridal Chorus", "Ode to Joy", "Canon in D", "Bev's Own"]
## Seconds a beat, then [beats, notes]. Wagner, Beethoven and Pachelbel, cut to fit eleven minutes.
const TUNES: Array[Array] = [
	[0.56, [
		[1.0, [67]], [0.75, [72, 64, 48]], [0.25, [72]], [2.0, [72, 64, 60]], [1.0, [67]], [0.75, [74, 65, 43]], [0.25, [71]], [2.0, [72, 64, 48]],
		[1.0, [67]], [0.75, [72, 64, 48]], [0.25, [77]], [1.0, [77, 69, 53]], [0.75, [76, 67, 48]], [0.25, [74]], [1.0, [72, 64, 45]], [0.75, [71, 62, 43]], [0.25, [72]], [2.0, [74, 65, 43]],
		[1.0, [67]], [0.75, [72, 64, 48]], [0.25, [72]], [2.0, [72, 64, 60]], [1.0, [67]], [0.75, [74, 65, 43]], [0.25, [71]], [2.0, [72, 64, 48]],
		[1.0, [67]], [0.75, [72, 64, 48]], [0.25, [76]], [1.0, [79, 72, 52]], [0.75, [76, 67, 48]], [0.25, [72]], [1.0, [69, 65, 53]], [0.75, [74, 65, 43]], [0.25, [76]], [3.0, [72, 64, 48]]]],
	[0.44, [
		[1.0, [76, 67, 48]], [1.0, [76]], [1.0, [77, 65, 50]], [1.0, [79]], [1.0, [79, 71, 43]], [1.0, [77]], [1.0, [76, 67, 48]], [1.0, [74]], [1.0, [72, 64, 48]], [1.0, [72]], [1.0, [74, 65, 43]], [1.0, [76]], [1.5, [76, 67, 48]], [0.5, [74]], [2.0, [74, 65, 43]],
		[1.0, [76, 67, 48]], [1.0, [76]], [1.0, [77, 65, 50]], [1.0, [79]], [1.0, [79, 71, 43]], [1.0, [77]], [1.0, [76, 67, 48]], [1.0, [74]], [1.0, [72, 64, 48]], [1.0, [72]], [1.0, [74, 65, 43]], [1.0, [76]], [1.5, [74, 65, 43]], [0.5, [72]], [3.0, [72, 64, 48]]]],
	[0.62, [
		[2.0, [78, 69, 50]], [2.0, [76, 64, 45]], [2.0, [74, 66, 47]], [2.0, [73, 61, 42]], [2.0, [71, 62, 43]], [2.0, [69, 62, 50]], [2.0, [71, 62, 43]], [2.0, [73, 64, 45]],
		[1.0, [74, 66, 50]], [1.0, [78]], [1.0, [81, 73, 45]], [1.0, [79]], [1.0, [78, 71, 47]], [1.0, [74]], [1.0, [78, 69, 42]], [1.0, [76]], [1.0, [74, 67, 43]], [1.0, [71]], [1.0, [74, 66, 50]], [1.0, [81]], [1.0, [79, 71, 43]], [1.0, [83]], [1.0, [81, 73, 45]], [1.0, [79]], [3.0, [78, 74, 69, 50]]]],
	[0.3, [
		[1.5, [72, 64, 48]], [0.5, [76]], [1.0, [79, 55]], [1.0, [81, 64]], [1.5, [79, 71, 52]], [0.5, [76]], [2.0, [74, 67, 47]], [1.5, [77, 69, 50]], [0.5, [76]], [1.0, [74, 57]], [1.0, [72, 65]], [1.5, [71, 65, 43]], [0.5, [72]], [2.0, [74, 53]],
		[1.5, [72, 64, 48]], [0.5, [76]], [1.0, [79, 55]], [1.0, [81, 64]], [1.5, [82, 76, 48]], [0.5, [79]], [2.0, [81, 72, 53]], [1.0, [80, 65, 41]], [1.0, [77]], [1.0, [79, 72, 48]], [1.0, [76]], [1.0, [74, 65, 43]], [1.0, [71]], [2.0, [72, 64, 48]], [0.5, []], [0.5, [76, 72, 67]], [3.0, [82, 76, 72, 48]]]],
]

var keys: HauntedOrganKeys
var voice: HauntedOrganVoice
var bench: CasinoVowsOrganStation
var tune := -1 ## What it is playing by itself, or -1.

var _down: Array[bool] = [false, true, true, false, false, true]
var _tabs: Array[Node3D] = []
var _pulls: Array[Interactable] = []
var _next := 0
var _wait := 0.0
var _left := 0.0
var _held: Array[int] = []
var _light: MeshInstance3D
var _song: Interactable
var _last := 3


static func of(node: Node) -> CasinoVowsOrgan:
	return node.get_tree().get_first_node_in_group(GROUP) as CasinoVowsOrgan if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	voice = HauntedOrganVoice.new()
	voice.position = Vector3(0, 0.6, 0.1)
	voice.volume_db = 2.0
	add_child(voice)
	keys = HauntedOrganKeys.new()
	keys.position = Vector3(-PianoKeys.PITCH, KEY_TOP + 0.012, FRONT)
	add_child(keys)
	keys.struck.connect(func(note: int, force: float) -> void:
		if voice.drawn.is_empty():
			Captions.say(self, "All the tabs are up. It breathes, but it doesn't speak.", 3.0)
			return
		voice.wind = 1.0
		voice.strike(note, force))
	keys.released.connect(voice.let_go)
	bench = CasinoVowsOrganStation.new()
	bench.name = "Station"
	bench.organ = self
	bench.keys = keys
	bench.voice = voice
	bench.position = Vector3(0, KEY_TOP + 0.03, FRONT - 0.06)
	add_child(bench)
	Blocks.add_shape(bench, "Shape", Vector3(1.24, 0.14, 0.24), Vector3.ZERO)
	bench.view = Marker3D.new()
	bench.add_child(bench.view)
	var eye := Vector3(0, 1.32, 0.92) - bench.position
	bench.view.transform = Transform3D(Basis.looking_at(Vector3(0, 0.86, 0.02) - bench.position - eye), eye)
	bench.field_of_view = 62.0
	bench.began.connect(stop)
	for i: int in TABS.size():
		_make_tab(i)
	words("THE LARK", 0.05, Vector3(-0.0, 1.07, -0.045), Color("c8452f"), "script")
	words("ELECTRIC CHAPEL ORGAN", 0.014, Vector3(0, 1.03, -0.045), Color("12595c"), "sign_light")
	_light = ball(0.012, Vector3(0.6, 1.06, -0.045), "#401510 r0.3")
	var book := pivot(Vector3(0, 1.31, -0.065))
	book.rotation.x = -0.24
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.19, 0.24, 0.003), Vector3(side * 0.097, 0, 0.0), "#f3ead2 r0.95", book)
		for stave: int in 4:
			for line: int in 5:
				box(Vector3(0.16, 0.0008, 0.0006), Vector3(side * 0.097, 0.07 - stave * 0.052 - line * 0.006, 0.0018), "#3a2a20 r0.9", book)
			for note: int in 8:
				box(Vector3(0.007, 0.005, 0.0006), Vector3(side * 0.097 - 0.07 + note * 0.02, 0.07 - stave * 0.052 - 0.003 * ((note * 5 + stave * 3) % 8), 0.002), INK, book)
	merge_parts(book)
	_song = handle("Turn the page and let it play", Vector3(0.42, 0.26, 0.08), Vector3(0, 1.31, -0.04), func(_player: Player) -> void:
		if tune >= 0:
			stop()
		else:
			_last = (_last + 1) % TUNES.size()
			Captions.say(self, "“%s.”" % TITLES[_last], 3.0)
			play(_last))
	_tune()
	set_process(false)


func capture() -> Variant:
	return _down


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), _down.size()):
		_down[i] = bool(state[i])
		_pose(i)
	_tune()


func _make_tab(i: int) -> void:
	var tab := pivot(Vector3(-0.4 + i * 0.16, 0.945, -0.04))
	rounded(Vector3(0.13, 0.085, 0.022), 0.007, Vector3(0, -0.035, 0.012), "%s r0.35" % TABS[i][4], tab)
	var label := words(TABS[i][0], 0.022 if i != 3 else 0.019, Vector3(0, -0.035, 0.0245), Color("17130f") if i in [1, 2, 3, 4] else Color("ffe9c0"), "sign", tab)
	label.line_spacing = -6.0
	label.visibility_range_end = 5.0
	_tabs.append(tab)
	_pulls.append(handle("", Vector3(0.145, 0.11, 0.07), tab.position + Vector3(0, -0.035, 0.03), func(_player: Player) -> void: flip(i)))
	_pose(i)


func _pose(i: int) -> void:
	_tabs[i].rotation.x = -0.34 if not _down[i] else 0.12
	_pulls[i].prompt = ("Lift %s" if _down[i] else "Press %s") % String(TABS[i][0]).replace("\n", " ").to_lower()


func flip(i: int) -> void:
	_down[i] = not _down[i]
	sound("click", _tabs[i].position, -10.0, 0.9 + i * 0.05)
	_pose(i)
	_tune()


## Flips the tab nearest to a line of sight. False if there is none.
func flip_along(from: Vector3, way: Vector3) -> bool:
	for i: int in _tabs.size():
		var at := _tabs[i].to_global(Vector3(0, -0.035, 0.02))
		if at.distance_to(from + way * way.dot(at - from)) < 0.052:
			flip(i)
			return true
	return false


func swell(now: bool) -> void:
	voice.volume_db = 7.0 if now else 2.0


func _tune() -> void:
	voice.drawn.clear()
	for i: int in TREMOLO:
		if _down[i]:
			voice.drawn.append([TABS[i][1], TABS[i][2], TABS[i][3]])
	voice.tremulant = _down[TREMOLO]


# --- By itself


## Plays a tune, for at most `seconds` if given.
func play(which: int, seconds := 0.0) -> void:
	stop()
	voice.warm_up()
	if voice.drawn.is_empty():
		flip(1)
	tune = which
	_next = 0
	_wait = 0.1
	_left = seconds if seconds > 0.0 else 999.0
	_light.material_override = Blocks.material("#ffb23a g3")
	_song.prompt = "Stop the organ"
	set_process(true)


func stop() -> void:
	for note: int in _held:
		keys.release(note)
	_held.clear()
	tune = -1
	_light.material_override = Blocks.material("#401510 r0.3")
	_song.prompt = "Turn the page and let it play"
	set_process(false)


func _process(delta: float) -> void:
	_wait -= delta
	_left -= delta
	if _wait > 0.0:
		return
	for note: int in _held:
		keys.release(note)
	_held.clear()
	var steps: Array = TUNES[tune][1]
	if _next >= steps.size() or _left <= 0.0:
		stop()
		return
	var step: Array = steps[_next]
	_next += 1
	_wait += float(step[0]) * float(TUNES[tune][0])
	for note: int in step[1]:
		keys.press(note, 0.6)
		_held.append(note)
