class_name LullCellarCutting
extends Prop
## The table where raw spirit is let down with water until the hydrometer says it is gin,
## then tasted and bottled. Water cannot be taken out again, and nobody minds.

const MARKS: Array[int] = [160, 140, 120, 100, 90, 80, 60, 40]
const STEP := 0.00165 # Meters of stem for one degree of proof.
const GLASS := Vector3(-0.02, 0.9, 0.02)
const SURFACE := 0.345 # How high the spirit stands in the glass.
const JUG := Vector3(0.24, 0.9, 0.0)
const DEMIJOHN := Vector3(-0.5, 0.9, -0.02)
const READY := Vector3(0.52, 0.9, 0.16)
const HINT := "Hold [Space]  Add water      [D]  Taste it      [A]  Bottle it      [Esc]  Step back"

var batch: Dictionary = {}
var proof := 0.0
var bottles := 0

var _station: PropStation
var _float: Node3D
var _jug: Node3D
var _pour: MeshInstance3D
var _spirit: MeshInstance3D
var _full: Node3D
var _ready_bottle: Node3D
var _spot: Interactable
var _bottle_handle: Interactable
var _shown := 0.0
var _noise: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.055, 0.01), Vector2(0.034, 0.02), Vector2(0.034, 0.39), Vector2(0.042, 0.4)]), Blocks.material("#c8dcd8 r0.05 a0.25"), 20), GLASS)
	_spirit = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.031, 0), Vector2(0.031, SURFACE - 0.02), Vector2(0, SURFACE - 0.02)]), Blocks.material("#dfe9ea r0.03 a0.4"), 20), GLASS + Vector3(0, 0.02, 0))
	_float = pivot(GLASS + Vector3(0, SURFACE, 0))
	var weld := BowlingAssembly.new() # Its 100 mark is at its origin, level with the spirit at 100 proof.
	weld.lathe([Vector2(0, -0.225), Vector2(0.008, -0.222), Vector2(0.0105, -0.205), Vector2(0.0105, -0.2)], Vector3.ZERO, "#3a3c40 r0.3 m0.8", Vector3.ZERO, 12)
	weld.lathe([Vector2(0.0105, -0.2), Vector2(0.0135, -0.19), Vector2(0.0135, -0.13), Vector2(0.0075, -0.11), Vector2(0.0075, 0.118), Vector2(0, 0.122)], Vector3.ZERO, "#efe6c6 r0.25", Vector3.ZERO, 14)
	for i: int in 13:
		var at := (100.0 - (160 - i * 10)) * STEP
		weld.cylinder(0.0077, 0.0009, Vector3(0, -at, 0), "#a5281f r0.6" if i == 7 else "#26221e r0.6", Vector3.ZERO, 14)
	part(weld.build(), Vector3.ZERO, _float)
	for mark: int in MARKS:
		RomeStreet.paint(words(str(mark), 0.0085, Vector3(0, (mark - 100.0) * STEP + 0.0054, 0.0079), Color("a5281f") if mark == 90 else Color("26221e"), "serif_bold", _float))
	_jug = pivot(JUG)
	var jug := BowlingAssembly.new()
	jug.lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.075, 0.03), Vector2(0.078, 0.09), Vector2(0.05, 0.15), Vector2(0.046, 0.18), Vector2(0.053, 0.2), Vector2(0.05, 0.2)], Vector3.ZERO, "#e8e6dc r0.25", Vector3.ZERO, 22)
	jug.lathe([Vector2(0.05, 0.2), Vector2(0.044, 0.18), Vector2(0.044, 0.165), Vector2(0, 0.165)], Vector3.ZERO, "#7f9aa6 r0.1", Vector3.ZERO, 22)
	jug.lathe([Vector2(0.0535, 0.193), Vector2(0.0555, 0.197), Vector2(0.0535, 0.202)], Vector3.ZERO, "#27407a r0.3", Vector3.ZERO, 22)
	jug.prism(PackedVector2Array([Vector2(0, -0.014), Vector2(-0.03, 0.012), Vector2(0, 0.012)]), 0.03, Vector3(-0.046, 0.19, 0), "#e8e6dc r0.25")
	jug.tube([Vector3(0.048, 0.175, 0), Vector3(0.1, 0.17, 0), Vector3(0.105, 0.1, 0), Vector3(0.074, 0.06, 0)], 0.008, "#e8e6dc r0.25")
	part(jug.build(), Vector3.ZERO, _jug)
	_pour = cylinder(0.003, 0.1, GLASS + Vector3(0, 0.4, 0), "#dbe8ee r0.02 a0.7 g0.2")
	_pour.hide()
	_station = station("Cut the gin with water", HINT, Vector3(0.52, 0.45, 0.4), Vector3(0.1, 1.1, 0.1), Vector3(0.05, 1.42, 0.78), Vector3(0.05, 1.17, 0.0))
	_station.field_of_view = 42.0
	_station.pressed.connect(_press)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_spot = handle("", Vector3(0.3, 0.45, 0.4), DEMIJOHN + Vector3(0, 0.2, 0.06), _use_demijohn)
	_bottle_handle = handle("Take a bottle", Vector3(0.3, 0.34, 0.3), READY + Vector3(0.02, 0.16, -0.05), func(player: Player) -> void: _take_bottle(player))
	_noise = loop("loop_pour", GLASS, -14.0, 7.0)
	set_process(false)
	_show()


## Puts a run of the still on the table.
func set_down(run: Dictionary) -> void:
	batch = run.duplicate(true)
	proof = float(batch.get("proof", 140.0))
	_shown = proof
	bottles = 0
	sound("hotel_clink", DEMIJOHN, -8.0, 0.6)
	_show()


func _use_demijohn(player: Player) -> void:
	var item := Hands.of(player).item
	if item != null and item.id == LullCellarStill.DEMIJOHN:
		var run: Dictionary = item.data
		Hands.of(player).discard()
		var still := get_tree().get_first_node_in_group(&"jazz_cellar_still") as LullCellarStill
		if still != null:
			still.batch = {}
			still._amounts = [0.0, 0.0, 0.0]
			still._show()
		set_down(run)
		Captions.say(self, "%d proof. Let it down with water." % roundi(proof))
	elif batch.is_empty():
		Captions.say(self, "A ring on the wood where a demijohn stands. It is still at the still.")
	else:
		Captions.say(self, "%d proof, and patient." % roundi(proof))


func _begin() -> void:
	if batch.is_empty():
		_station.say_hint("Nothing to cut. It comes from the still.      [Esc]  Step back")
	else:
		_station.say_hint(HINT)
	set_process(true)


func _end() -> void:
	set_process(false)
	_tip(0.0)
	_noise.stop()
	_pour.hide()
	_shown = proof
	_show()


func _process(delta: float) -> void:
	var pouring := _station.is_held() and not batch.is_empty() and proof > 32.0
	_tip(move_toward(_jug.rotation.z, 0.95 if pouring else 0.0, delta * 3.2))
	var running := pouring and _jug.rotation.z > 0.85
	_pour.visible = running
	if running != _noise.playing:
		_noise.playing = running
	if running:
		add_water(delta * 0.11)
	_shown = lerpf(_shown, proof, 1.0 - exp(-delta * 2.5)) # It takes a moment to settle.
	_place(sin(Time.get_ticks_msec() * 0.006) * 0.0012 if running else 0.0)


## Lets it down. `share` is water as a share of the raw spirit.
func add_water(share: float) -> void:
	var raw := float(batch.get("proof", 140.0))
	proof = raw / (raw / maxf(proof, 1.0) + share)
	batch["cut"] = proof


func _tip(angle: float) -> void:
	_jug.rotation.z = angle
	_jug.position = JUG + (GLASS + Vector3(0.21, 0.385, 0.0) - JUG) * clampf(angle / 0.95, 0.0, 1.0)


func _press(event: InputEvent) -> void:
	if event.is_echo() or batch.is_empty():
		return
	if event.is_action_pressed(&"right"):
		taste()
	elif event.is_action_pressed(&"left"):
		bottle_it()


func words_now() -> String:
	var tasted := batch.duplicate()
	tasted["proof"] = proof
	return LullCellarGin.describe(tasted)


func taste() -> void:
	sound("bowling_bar_sip", GLASS, -8.0)
	Captions.say(self, words_now(), 7.0)


func bottle_it() -> void:
	sound("jazz_cellar_cork", READY, -7.0)
	bottles += 1
	Lull.mark(self, "gin")
	fact("jazz_cellar_gin")
	_show()
	_station.say_hint("Bottled. It wants a label: the press is next door.      [Esc]  Take the bottle")
	Captions.say(self, words_now(), 6.0)


## What a bottle from this batch is.
func about() -> Dictionary:
	return {"name": "", "color": "", "botanicals": LullCellarGin.kinds(batch.get("botanicals", []) as Array), "words": words_now(), "proof": roundi(proof)}


func _take_bottle(player: Player) -> void:
	if bottles == 0:
		Captions.say(self, "Six clean bottles, waiting." if batch.is_empty() else "Six clean bottles. Cut the gin first.")
		return
	sound("hotel_clink", READY, -10.0)
	Hands.of(player).take(LullCellarBottle.held(about()))


func _place(bob := 0.0) -> void:
	_float.position.y = GLASS.y + SURFACE - (_shown - 100.0) * STEP + bob


func _show() -> void:
	var has := not batch.is_empty()
	for old: Node3D in [_full, _ready_bottle]:
		if old != null:
			old.queue_free()
	_full = null
	_ready_bottle = null
	if has:
		_full = LullCellarStill.demijohn(clampf(float(batch.get("hearts", 0.5)) + 0.1, 0.1, 1.0))
		_full.position = DEMIJOHN
		add_child(_full)
		Blocks.light_from_probes(_full)
	if has and bottles > 0:
		_ready_bottle = LullCellarBottle.make(about())
		_ready_bottle.position = READY
		add_child(_ready_bottle)
		Blocks.light_from_probes(_ready_bottle)
	_spirit.visible = has
	_float.visible = has
	_place()
	_spot.prompt = "Set down the demijohn" if not has else "Look at the demijohn"
	_bottle_handle.prompt = "Take the bottle" if bottles > 0 else "Look at the bottles"


func capture() -> Variant:
	return {"batch": batch, "proof": proof, "bottles": bottles}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	batch = saved.get("batch", {})
	proof = float(saved.get("proof", 0.0))
	bottles = int(saved.get("bottles", 0))
	_shown = proof
	_show()
