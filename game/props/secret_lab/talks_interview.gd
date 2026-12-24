class_name LabTalksInterview
extends Prop
## The interview. Sitting in the chair starts a voice that was recorded long ago. It
## asks, waits, and takes numbers, nods, touches and silence for answers. Standing up
## stops it, and sitting down again goes on from there.
##
## The visitor's chair is the first seat, facing -Z, and the colonel's is the second.
## The questions are in data/secret_lab/talks_interview.json.

## Something was said or done on the record.
signal recorded

enum { AWAY, TALKING, WAITING, HALTED, OVER }

const GROUP := &"lab_talks_interview"
const TOP := 0.745
const SPEAKER := Vector3(0, 0.93, -0.27)
const MIC := Vector3(-0.17, TOP, 0.03)
## The one-way glass, from the table: its middle and half its size.
const GLASS := Vector3(0, 1.575, -2.05)
const GLASS_HALF := Vector2(1.35, 0.6)
const CHART := Vector3(0.7, 0.86, 0.0)
const OBJECTS: Array[String] = ["apple", "duck", "key", "stone", "photo", "glove"]
const OBJECT_NAMES: Dictionary[String, String] = {"apple": "the apple", "duck": "the duck", "key": "the key", "stone": "the warm stone", "photo": "the photograph", "glove": "the glove"}
const PAUSE := 0.35 # Between two lines.
const PATIENCE := 9.0
const FACE_NOD := 0.06 # How far the head has to go each way, in radians.
const NOD_SECONDS := 1.7

## Everything on the tape: ["t_open"] for a line, or ["", "By elevator"] for the visitor.
var record: Array = []
## What the visitor answered, by the question's id.
var answers: Dictionary = {}
var step := -1 # -1 before the introduction.
var done := false
## Chairs that somebody has sat in, by letter. "mine" is the colonel's.
var sat: Dictionary = {}
## Asides that have been made. Each is made only once.
var made: Dictionary = {}

var phase := AWAY
var _seat: Seat
var _voice: Voice
var _queue: Array = []
var _then := Callable()
var _gap := 0.0
var _waited := 0.0
var _answers: Array = []
var _moved := false # Something was touched during the question.
var _gaze := {"glass": 0.0, "ceiling": 0.0, "pens": 0.0}
var _swings: Array[Array] = [[], []] # When the head last turned back, by axis.
var _ends: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO] # The last turning point, and which way it went.
var _things: Dictionary[String, Node3D] = {}
var _button: Node3D
var _returns := 0
var _water: MeshInstance3D
var _poured := 0
var _glass_handle: Interactable
var _tissues: Node3D
var _lamp_out := false


static func of(node: Node) -> LabTalksInterview:
	return node.get_tree().get_first_node_in_group(GROUP) as LabTalksInterview if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_seat = get_node_or_null(^"Seat1") as Seat
	if _seat == null: # Made without its data, as in a test of scripts.
		_seat = Seat.new()
		_seat.position = Vector3(0, 0.46, 0.95)
		_seat.rotation.y = PI
		add_child(_seat)
	_seat.used.connect(func(_player: Player) -> void: _sit())
	var other := get_node_or_null(^"Seat2") as Seat
	if other != null:
		other.used.connect(func(_player: Player) -> void: note_seat("mine"))
	_voice = Voice.add_to(self, SPEAKER, 0.0)
	_voice.earshot = 6.0
	_voice.said.connect(_on_said)
	_make_speaker()
	_make_things()
	_make_button()
	_make_small_things()
	set_process(false)
	FloorManager.when_complete(_join)


func _join() -> void:
	var deck := _deck()
	if deck != null:
		deck.stopped_by_hand.connect(_on_deck_stopped)
		deck.started_by_hand.connect(_on_deck_started)


func capture() -> Variant:
	return {"record": record, "answers": answers, "step": step, "done": done, "sat": sat, "made": made, "poured": _poured}


func restore(state: Variant) -> void:
	record = (state.get("record", []) as Array).duplicate(true)
	answers = (state.get("answers", {}) as Dictionary).duplicate(true)
	step = int(state.get("step", -1))
	done = bool(state.get("done", false))
	sat = (state.get("sat", {}) as Dictionary).duplicate()
	made = (state.get("made", {}) as Dictionary).duplicate()
	_poured = int(state.get("poured", 0))
	_show_water()
	recorded.emit()


func questions() -> Array:
	return LabTalksKit.words().questions


## The question being asked, or nothing.
func question() -> Dictionary:
	return questions()[step] if step >= 0 and step < questions().size() else {}


func note_seat(letter: String) -> void:
	sat[letter] = int(sat.get(letter, 0)) + 1


# --- What is on the table

func _make_speaker() -> void:
	var at := Vector3(SPEAKER.x, TOP, SPEAKER.z)
	var parts: Array = [
		[LabTalksKit.soft(Vector3(0.36, 0.29, 0.2), 0.018, LabTalksKit.SAND), at + Vector3(0, 0.155, 0)],
		[LabTalksKit.soft(Vector3(0.31, 0.24, 0.012), 0.005, "#4d483d r0.95"), at + Vector3(0, 0.158, 0.098)],
		[LabTalksKit.pipe(0.17, 0.004, "#35322b r0.95", 24), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, 0.165, 0.105))]]
	for i: int in 9: # Bars over the cloth.
		parts.append([LabTalksKit.box(Vector3(0.31, 0.004, 0.006), LabTalksKit.ALUMINUM), at + Vector3(0, 0.058 + i * 0.025, 0.107)])
	for x: float in [-0.14, 0.14]:
		for z: float in [-0.07, 0.07]:
			parts.append([LabTalksKit.pipe(0.022, 0.012, LabTalksKit.RUBBER, 10), at + Vector3(x, 0.005, z)])
	# The microphone, on its small heavy foot.
	parts.append([LabTalksKit.lathe([[0, 0], [0.052, 0], [0.052, 0.008], [0.044, 0.016], [0.012, 0.021], [0.008, 0.03], [0, 0.031]], LabTalksKit.DARK, 24), MIC])
	parts.append([LabTalksKit.tube([Vector3(0, 0.02, 0), Vector3(0, 0.13, -0.006), Vector3(0, 0.15, 0.002)], 0.005, "chrome"), MIC])
	var head := Transform3D(Basis(Vector3.RIGHT, 1.05), MIC + Vector3(0, 0.168, 0.012))
	parts.append([LabTalksKit.soft(Vector3(0.05, 0.075, 0.034), 0.014, "#c4c6c4 r0.3 m0.85"), head])
	for i: int in 5:
		parts.append([LabTalksKit.box(Vector3(0.036, 0.004, 0.0365), LabTalksKit.DARK), head * Vector3(0, -0.02 + i * 0.01, 0)])
	parts.append([LabTalksKit.printed("mic", 0.011), LabTalksKit.at(MIC.x, TOP + 0.014, MIC.z + 0.0495, Vector3(-0.95, 0, 0))])
	# Its cord, and the pens' cord with a clip for a finger nobody has to use.
	parts.append([LabTalksKit.tube([MIC + Vector3(0, 0.006, -0.05), MIC + Vector3(-0.04, 0.004, -0.13), MIC + Vector3(-0.17, 0.004, -0.14), MIC + Vector3(-0.27, 0.004, -0.1)], 0.003, LabTalksKit.RUBBER, 6), Transform3D.IDENTITY])
	parts.append([LabTalksKit.tube([Vector3(0.52, TOP + 0.005, 0.1), Vector3(0.44, TOP + 0.004, 0.2), Vector3(0.52, TOP + 0.004, 0.33), Vector3(0.62, TOP + 0.004, 0.34)], 0.003, LabTalksKit.RUBBER, 6), Transform3D.IDENTITY])
	parts.append([LabTalksKit.soft(Vector3(0.05, 0.014, 0.022), 0.006, LabTalksKit.BAKELITE), Vector3(0.645, TOP + 0.008, 0.34)])
	parts.append([LabTalksKit.box(Vector3(0.03, 0.002, 0.012), LabTalksKit.ALUMINUM), Vector3(0.645, TOP + 0.0155, 0.34)])
	# The colonel's name, for whoever sits across from it.
	var plate := Vector3(0.36, TOP, -0.24)
	parts.append([LabTalksKit.box(Vector3(0.26, 0.05, 0.004), LabTalksKit.ALUMINUM), Transform3D(Basis(Vector3.RIGHT, -0.35), plate + Vector3(0, 0.028, 0))])
	parts.append([LabTalksKit.printed("tull", 0.05), Transform3D(Basis(Vector3.RIGHT, -0.35), plate + Vector3(0, 0.029, 0.0034))])
	parts.append([LabTalksKit.soft(Vector3(0.24, 0.012, 0.05), 0.004, "walnut"), plate + Vector3(0, 0.006, -0.004)])
	part(LabTalksKit.join(parts), Vector3.ZERO)
	handle("Touch the microphone", Vector3(0.1, 0.17, 0.09), MIC + Vector3(0, 0.12, 0.01), func(_player: Player) -> void:
		sound("lab_talks_pen_jump", MIC, -8.0, 0.6)
		_touched("the microphone")
		_poke(0.5)
		aside("microphone_again" if made.has("microphone") else "microphone"))


func _make_things() -> void:
	var tray := Vector3(0, TOP, 0.27)
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.68, 0.008, 0.155), 0.003, "#8f9696 r0.35 m0.8"), tray + Vector3(0, 0.005, 0)],
		[LabTalksKit.box(Vector3(0.68, 0.014, 0.004), "#a9afae r0.35 m0.8"), tray + Vector3(0, 0.009, 0.077)], [LabTalksKit.box(Vector3(0.68, 0.014, 0.004), "#a9afae r0.35 m0.8"), tray + Vector3(0, 0.009, -0.077)],
		[LabTalksKit.box(Vector3(0.004, 0.014, 0.155), "#a9afae r0.35 m0.8"), tray + Vector3(0.338, 0.009, 0)], [LabTalksKit.box(Vector3(0.004, 0.014, 0.155), "#a9afae r0.35 m0.8"), tray + Vector3(-0.338, 0.009, 0)]]), Vector3.ZERO)
	for i: int in OBJECTS.size():
		var id := OBJECTS[i]
		var holder := pivot(tray + Vector3((i - 2.5) * 0.112, 0.009, 0))
		part(_thing(id), Vector3.ZERO, holder)
		_things[id] = holder
		handle("Touch " + OBJECT_NAMES[id], Vector3(0.1, 0.085, 0.14), holder.position + Vector3(0, 0.04, 0), func(_player: Player) -> void: touch(id))


func _thing(id: String) -> ArrayMesh:
	match id:
		"apple":
			return LabTalksKit.join([[LabTalksKit.lathe([[0, 0.006], [0.014, 0.001], [0.027, 0.012], [0.036, 0.035], [0.033, 0.055], [0.02, 0.066], [0.006, 0.061], [0, 0.056]], "#a32a22 r0.35", 20), Vector3.ZERO],
				[LabTalksKit.tube([Vector3(0, 0.055, 0), Vector3(0.002, 0.068, 0.001), Vector3(0.007, 0.078, 0.002)], 0.0014, "#4a3420 r0.8", 5), Transform3D.IDENTITY],
				[LabTalksKit.ball(Vector3(0.026, 0.003, 0.012), "#5c7a34 r0.6", 8), LabTalksKit.at(0.017, 0.073, 0.002, Vector3(0, 0.4, 0.35))]])
		"duck":
			return LabTalksKit.join([[LabTalksKit.ball(Vector3(0.056, 0.046, 0.082), "#e0b430 r0.45"), Vector3(0, 0.025, 0)],
				[LabTalksKit.ball(Vector3(0.044, 0.044, 0.044), "#e0b430 r0.45"), Vector3(0, 0.06, 0.022)],
				[LabTalksKit.ball(Vector3(0.024, 0.009, 0.024), "#cf6a22 r0.5", 10), Vector3(0, 0.056, 0.046)],
				[LabTalksKit.ball(Vector3(0.02, 0.022, 0.026), "#e0b430 r0.45", 10), LabTalksKit.at(0, 0.042, -0.038, Vector3(0.6, 0, 0))],
				[LabTalksKit.ball(Vector3.ONE * 0.007, "#17130f r0.2", 8), Vector3(0.0155, 0.066, 0.036)], [LabTalksKit.ball(Vector3.ONE * 0.007, "#17130f r0.2", 8), Vector3(-0.0155, 0.066, 0.036)]])
		"key":
			var brass := "#b48a3c r0.3 m0.9"
			return LabTalksKit.join([[LabTalksKit.tube([Vector3(0, 0.004, -0.02), Vector3(0, 0.004, 0.05)], 0.0032, brass, 8), Transform3D.IDENTITY],
				[LabTalksKit.lathe([[0.011, -0.003], [0.016, -0.003], [0.016, 0.003], [0.011, 0.003], [0.011, -0.003]], brass, 18), Vector3(0, 0.004, -0.034)],
				[LabTalksKit.box(Vector3(0.014, 0.004, 0.005), brass), Vector3(0.008, 0.004, 0.046)], [LabTalksKit.box(Vector3(0.01, 0.004, 0.004), brass), Vector3(0.006, 0.004, 0.036)],
				[LabTalksKit.box(Vector3(0.022, 0.001, 0.034), "#d8c9a0 r0.9"), LabTalksKit.at(-0.026, 0.002, -0.02, Vector3(0, 0.5, 0))]])
		"stone":
			return LabTalksKit.join([[LabTalksKit.ball(Vector3(0.066, 0.034, 0.05), "#3a3742 r0.3"), Vector3(0, 0.017, 0)],
				[LabTalksKit.ball(Vector3(0.05, 0.0345, 0.004), "#b9a2ff g1.4", 12), LabTalksKit.at(0, 0.0173, 0.004, Vector3(0.0, 0.5, 0))]])
		"photo":
			return LabTalksKit.join([[LabTalksKit.box(Vector3(0.106, 0.001, 0.0876), "#efe9da r0.7"), LabTalksKit.at(0, 0.0015, 0, Vector3(0, 0.12, 0))],
				[LabTalksKit.printed("porch", 0.0866), Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.0025, 0))]])
	var wool := "#6b5848 r0.95"
	var parts: Array = [[LabTalksKit.soft(Vector3(0.062, 0.018, 0.06), 0.008, wool), Vector3(0, 0.01, 0.006)], [LabTalksKit.soft(Vector3(0.056, 0.022, 0.026), 0.008, "#57473a r0.95"), Vector3(0, 0.011, 0.046)]]
	for i: int in 4:
		parts.append([LabTalksKit.soft(Vector3(0.0135, 0.015, 0.05), 0.006, wool), LabTalksKit.at((i - 1.5) * 0.0155, 0.009, -0.042 + absf(i - 1.4) * 0.004, Vector3(0, (1.5 - i) * 0.07, 0))])
	parts.append([LabTalksKit.soft(Vector3(0.015, 0.015, 0.042), 0.006, wool), LabTalksKit.at(0.036, 0.009, -0.008, Vector3(0, -0.6, 0))])
	return LabTalksKit.join(parts)


func _make_button() -> void:
	var at := Vector3(0.42, TOP, 0.29)
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.12, 0.03, 0.12), 0.006, "#cfc9b4 r0.45"), at + Vector3(0, 0.015, 0)],
		[LabTalksKit.lathe([[0.03, 0.03], [0.036, 0.03], [0.036, 0.036], [0.03, 0.036], [0.03, 0.03]], LabTalksKit.ALUMINUM, 20), at + Vector3(0, 0, -0.01)],
		[LabTalksKit.printed("no_press", 0.0195), LabTalksKit.at(at.x, at.y + 0.0308, at.z + 0.043, Vector3(-PI / 2.0, 0, 0))]]), Vector3.ZERO)
	_button = pivot(at + Vector3(0, 0.031, -0.01))
	part(LabTalksKit.lathe([[0, 0], [0.028, 0], [0.028, 0.012], [0.022, 0.018], [0, 0.0205]], "#a03028 r0.35", 20), Vector3.ZERO, _button)
	handle("Press the button", Vector3(0.11, 0.08, 0.1), at + Vector3(0, 0.05, -0.005), func(_player: Player) -> void: press_button())


func _make_small_things() -> void:
	# Water, a glass and paper handkerchiefs.
	var jug := Vector3(-0.52, TOP, 0.28)
	part(LabTalksKit.lathe([[0.045, 0.004], [0.052, 0.03], [0.05, 0.09], [0.034, 0.15], [0.034, 0.175], [0.042, 0.19]], LabTalksKit.GLASS, 18), jug)
	part(LabTalksKit.join([[LabTalksKit.lathe([[0, 0.005], [0.043, 0.005], [0.049, 0.03], [0.047, 0.088], [0, 0.088]], "#c9dcda r0.05 a0.35", 16), Vector3.ZERO],
		[LabTalksKit.tube([Vector3(-0.048, 0.06, 0), Vector3(-0.082, 0.075, 0), Vector3(-0.08, 0.13, 0), Vector3(-0.036, 0.155, 0)], 0.005, "#d5e2e0 r0.05 a0.5", 8), Transform3D.IDENTITY]]), jug)
	var cup := Vector3(-0.43, TOP, 0.31)
	part(LabTalksKit.lathe([[0, 0.004], [0.026, 0.004], [0.026, 0.0], [0.028, 0.0], [0.033, 0.095]], LabTalksKit.GLASS, 16), cup)
	_water = part(LabTalksKit.pipe(0.055, 0.06, "#c9dcda r0.05 a0.4"), cup + Vector3(0, 0.035, 0))
	_glass_handle = handle("", Vector3(0.24, 0.2, 0.13), Vector3(-0.485, TOP + 0.09, 0.3), func(_player: Player) -> void:
		if _poured == 0:
			_poured = 3
			sound("lab_talks_pour", cup, -12.0, 1.1)
		else:
			_poured -= 1
			sound("slurp", cup, -14.0)
		_show_water()
		_touched("the water")
		aside("water"))
	_show_water()
	var tissues := Vector3(-0.78, TOP, 0.28)
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.23, 0.07, 0.12), 0.004, "#a9b6a4 r0.8"), tissues + Vector3(0, 0.035, 0)], [LabTalksKit.box(Vector3(0.13, 0.001, 0.03), "#3a3c36 r0.9"), tissues + Vector3(0, 0.0705, 0)]]), Vector3.ZERO)
	_tissues = pivot(tissues + Vector3(0, 0.07, 0))
	part(LabTalksKit.join([[LabTalksKit.lathe([[0.004, 0], [0.018, 0.02], [0.034, 0.05]], "#f1eee4 r0.95", 7), Transform3D.IDENTITY], [LabTalksKit.lathe([[0.034, 0.05], [0.016, 0.02], [0.002, 0.0]], "#e4e0d4 r0.95", 7), Transform3D.IDENTITY]]), Vector3.ZERO, _tissues)
	handle("Take a tissue", Vector3(0.22, 0.14, 0.12), tissues + Vector3(0, 0.07, 0), func(player: Player) -> void:
		sound("lab_talks_tissue", tissues, -8.0)
		var pull := create_tween()
		pull.tween_property(_tissues, "position:y", tissues.y + 0.11, 0.1)
		pull.tween_property(_tissues, "position:y", tissues.y + 0.07, 0.2)
		Hands.of(player).take(_tissue())
		_touched("a tissue")
		aside("tissue"))


func _tissue() -> Held:
	var held := Held.new(&"lab_talks_tissue", "Tissue", Vector3(0.09, 0.05, 0.09))
	held.verb = "Dab"
	held.add_child(_plain(LabTalksKit.lathe([[0.004, 0], [0.02, 0.016], [0.05, 0.028], [0.046, 0.034], [0.012, 0.03], [0, 0.026]], "#f1eee4 r0.95", 9)))
	held.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "lab_talks_tissue", Vector3(0, -0.1, -0.3), -10.0)
		Captions.say(player, "Better.")
		Hands.of(player).discard()
	return held


func _plain(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	return node


func _show_water() -> void:
	_water.visible = _poured > 0
	_water.scale.y = maxf(_poured, 1) / 3.0
	_water.position.y = TOP + 0.005 + 0.03 * _water.scale.y
	_glass_handle.prompt = "Drink the water" if _poured > 0 else "Pour some water"


# --- Doing things

func touch(id: String) -> void:
	var holder := _things[id]
	var home := holder.position.y if holder.position.y < TOP + 0.02 else TOP + 0.009
	var lift := create_tween().set_trans(Tween.TRANS_SINE)
	lift.tween_property(holder, "position:y", home + 0.055, 0.22)
	lift.parallel().tween_property(holder, "rotation:y", holder.rotation.y + randf_range(0.5, 1.1), 0.5)
	lift.tween_property(holder, "position:y", home, 0.2)
	lift.tween_callback(func() -> void: sound("lab_talks_thing_down", holder.position, -14.0))
	match id:
		"duck":
			sound("lab_talks_duck", holder.position, -10.0, randf_range(0.95, 1.05))
		"stone":
			sound("lab_talks_stone", holder.position, -8.0)
	_poke(1.0 if id == "stone" else 0.5)
	if _is_asking("touch"):
		_answer(id, "(Touches %s.)" % OBJECT_NAMES[id], question().touch[id])
	else:
		_touched(OBJECT_NAMES[id])
		if not answers.has("tray"):
			aside("tray")


func press_button() -> void:
	sound("lab_talks_button", _button.position, -4.0)
	var down := create_tween()
	down.tween_property(_button, "position:y", TOP + 0.024, 0.05)
	down.tween_property(_button, "position:y", TOP + 0.031, 0.15)
	_poke(0.9)
	made["pressed"] = int(made.get("pressed", 0)) + 1
	if _is_asking("button"):
		_answer("pressed", "(Presses the button.)", question().pressed)
	else:
		_touched("the button")
		if not answers.has("button"):
			aside("button")


func _is_asking(kind: String) -> bool:
	return phase == WAITING and String(question().get("kind", "")) == kind


## Something moved that wasn't an answer. It counts against ten seconds of silence.
func _touched(_what: String) -> void:
	_moved = true
	if _is_asking("hush"):
		_answer("broken", "(Touches %s.)" % _what, question().broken)


## The lamp over the table was switched. The voice has a line for that.
func lamp_changed(lit: bool) -> void:
	if not lit:
		aside("lamp")


# --- The conversation

func _sit() -> void:
	phase = TALKING
	_waited = 0.0
	set_process(true)
	_forget_head()
	var pens := _pens()
	if pens != null:
		pens.attached = true
	var deck := _deck()
	if deck != null and not deck.running:
		deck.sound("lab_talks_deck_key", Vector3.ZERO, -10.0)
		deck.run(true)
	var words := LabTalksKit.words()
	if done:
		_say(words.again, func() -> void: phase = OVER)
		return
	var player := _seat.sitter
	if player != null:
		player.hint_changed.emit("[1] [2] [3]  Answer      Nod or shake your head      Walk to stand up")
	if step < 0:
		_say(words.intro, func() -> void: _ask_next(0))
	else:
		_say((words.back as Array)[mini(_returns, (words.back as Array).size() - 1)], func() -> void: _ask_next(step))
		_returns += 1


func _get_up() -> void:
	set_process(false)
	phase = AWAY
	_queue.clear()
	_then = Callable()
	Captions.offer(self, [])
	_answers = []
	if _voice.is_speaking():
		_voice.quiet()
	var pens := _pens()
	if pens != null:
		pens.attached = false
	var deck := _deck()
	if deck != null and deck.running:
		deck.sound("lab_talks_deck_key", Vector3.ZERO, -12.0, 0.9)
		deck.run(false)


## Says lines one after the other, then goes on.
func _say(lines: Array, then: Callable) -> void:
	phase = TALKING
	_queue = lines.duplicate()
	_then = then
	_gap = PAUSE


func _on_said(id: String) -> void:
	if phase == TALKING:
		record.append([id.get_slice("/", 1)])
		recorded.emit()
	_gap = PAUSE


func _ask_next(number: int) -> void:
	step = number
	if step >= questions().size():
		_say(LabTalksKit.words().end, _finish_interview)
		return
	var pens := _pens()
	if pens != null: # It knows what is coming.
		pens.hunch()
	_moved = false
	var ask: Dictionary = question()
	if ask.get("kind", "") == "button" and made.has("pressed"):
		answers[ask.id] = "early"
		_say([ask.early], func() -> void: _ask_next(step + 1))
		return
	_say(_lines_for(ask), _wait)


## The words of a question. Some depend on what the visitor has done.
func _lines_for(ask: Dictionary) -> Array:
	match String(ask.get("kind", "")):
		"notes":
			return [_note()]
		"chairs":
			if sat.has("mine"):
				return [ask.colonel]
			return ask.ask if not sat.is_empty() else [ask.plain]
		"pie":
			if Facts.has("device_used:lab_talks.pie"):
				return [ask.eaten]
	return ask.ask


func _replies_for(ask: Dictionary) -> Array:
	match String(ask.get("kind", "")):
		"chairs":
			if sat.has("mine"):
				return ask.colonel_replies
			return ask.replies if not sat.is_empty() else ask.plain_replies
		"pie":
			if Facts.has("device_used:lab_talks.pie"):
				return ask.eaten_replies
	return ask.replies


## What the colonel's notes say about where the visitor has been.
func _note() -> String:
	var known: Array[String] = []
	for entry: Dictionary in LabTalksKit.words().notes:
		for level: Variant in entry.levels:
			if Facts.has("floor_entered:%d" % int(level)):
				known.append(String(entry.line))
				break
	if known.size() > 1: # Everybody has been in the lobby.
		known.erase("t_note_lobby")
	return "t_note_none" if known.is_empty() else known[int(Facts.value("device_used:lab_talks.note", 0)) % known.size()]


func _wait() -> void:
	phase = WAITING
	_waited = 0.0
	_forget_head()
	_gaze.glass = 0.0
	var ask := question()
	_answers = ask.get("answers", [])
	Captions.offer(self, _answers)


## Takes an answer: what to remember it by, what the tape has, and what to say to it.
func _answer(key: Variant, on_tape: String, reply: Array) -> void:
	if phase != WAITING:
		return
	var quick := _waited < 0.8 and step > 0 and not _answers.is_empty() and not made.has("quick")
	Captions.offer(self, [])
	answers[question().id] = key
	record.append(["", on_tape])
	recorded.emit()
	_answers = []
	_poke(0.75 if key is int else 0.4)
	var lines := reply.duplicate()
	if quick:
		made["quick"] = true
		lines.push_front(LabTalksKit.words().asides.quick)
	_say(lines, func() -> void: _ask_next(step + 1))


func choose(number: int, how := "") -> void:
	var ask := question()
	if phase != WAITING or number < 0 or number >= _answers.size():
		return
	sound("lab_talks_visitor_%d" % (1 + number % 3), Vector3(0, 1.1, 0.8), -22.0)
	_answer(number, how if not how.is_empty() else String(_answers[number]), _replies_for(ask)[number])


func _finish_interview() -> void:
	done = true
	phase = OVER
	sound("lab_talks_deck_key", Vector3(-0.68, TOP, 0), -5.0)
	var deck := _deck()
	if deck != null:
		deck.run(false)
	recorded.emit()
	SecretLab.stamp(self, "interview")
	fact("lab_talks.interview")


## Something the voice notices while it waits. Each is said once in a visit's lifetime.
func aside(id: String) -> bool:
	if phase != WAITING or made.has(id) or _voice.is_speaking() or not LabTalksKit.words().asides.has(id):
		return false
	made[id] = true
	_waited = minf(_waited, 5.0)
	_voice.speak("lab_talks/" + String(LabTalksKit.words().asides[id]))
	return true


func _unhandled_input(event: InputEvent) -> void:
	if phase != WAITING or _seat.sitter == null or _seat.sitter.station != null:
		return
	var picked := Captions.picked(event)
	if picked < 0:
		return
	if _is_asking("hush"):
		_answer("broken", "(Says a number.)", question().broken)
	elif picked < _answers.size():
		get_viewport().set_input_as_handled()
		choose(picked)


func _process(delta: float) -> void:
	var player := _seat.sitter
	if player == null:
		_get_up()
		return
	if _voice.is_speaking():
		var deck := _deck()
		if deck != null:
			deck.hear(randf_range(0.25, 0.85))
		return
	if phase == TALKING:
		_gap -= delta
		if _gap > 0.0:
			return
		if not _queue.is_empty():
			_voice.speak("lab_talks/" + String(_queue.pop_front()))
		elif _then.is_valid():
			var then := _then
			_then = Callable()
			then.call()
	elif phase == WAITING:
		_waited += delta
		_watch_head(player)
		if phase == WAITING:
			_watch_eyes(player, delta)
		if phase == WAITING:
			_watch_clock()


func _watch_clock() -> void:
	var ask := question()
	var patience := float(ask.get("wait", PATIENCE))
	if _waited > 5.5 and _waited < 6.5 and step > 1 and not _answers.is_empty():
		aside("slow")
	if _waited < patience:
		return
	match String(ask.get("kind", "")):
		"hush":
			_answer("kept", "(Says nothing, for ten seconds.)", ask.silence)
		"button":
			_answer("left", "(Leaves the button alone.)", ask.silence)
		"look":
			_answer("away", "(Doesn't look at the glass.)", ask.silence)
		_:
			_answer("silent", "(Says nothing.)", ask.silence)


# --- Nods, shakes and looks

func _forget_head() -> void:
	_swings = [[], []]
	if _seat.sitter != null:
		_ends = [Vector2(_seat.sitter.pitch, 0), Vector2(_seat.sitter.yaw, 0)]


## A head that goes there and back again on one axis is an answer.
func _watch_head(player: Player) -> void:
	for axis: int in 2:
		var now := player.pitch if axis == 0 else player.yaw
		var from := _ends[axis]
		var gone := angle_difference(from.x, now)
		if absf(gone) >= FACE_NOD and (from.y == 0.0 or signf(gone) != signf(from.y)):
			_ends[axis] = Vector2(now, signf(gone))
			_swings[axis].append(_waited)
		elif from.y != 0.0 and signf(gone) == signf(from.y): # Still going the same way.
			_ends[axis].x = now
		_swings[axis] = (_swings[axis] as Array).filter(func(at: float) -> bool: return _waited - at < NOD_SECONDS)
	var nods: int = _swings[0].size()
	var shakes: int = _swings[1].size()
	if maxi(nods, shakes) < 3 or nods == shakes:
		return
	var nodded := nods > shakes
	_forget_head()
	_poke(0.3)
	var ask := question()
	if ask.get("kind", "") == "hush":
		_answer("broken", "(Nods.)" if nodded else "(Shakes its head.)", ask.broken)
	elif ask.has("nod"):
		choose(int(ask.nod if nodded else ask.shake), "(Nods.)" if nodded else "(Shakes its head.)")


func _watch_eyes(player: Player, delta: float) -> void:
	var from := to_local(player.camera.global_position)
	var way := (global_basis.inverse() * -player.camera.global_basis.z).normalized()
	var on_glass := false
	if way.z < -0.01:
		var hit := from + way * ((GLASS.z - from.z) / way.z)
		on_glass = absf(hit.x - GLASS.x) < GLASS_HALF.x and absf(hit.y - GLASS.y) < GLASS_HALF.y
	_gaze.glass = _gaze.glass + delta if on_glass else 0.0
	_gaze.ceiling = _gaze.ceiling + delta if way.y > 0.62 else 0.0
	_gaze.pens = _gaze.pens + delta if way.dot((CHART - from).normalized()) > 0.985 else 0.0
	if _is_asking("look"):
		if _gaze.glass > 0.9 and _waited > 0.9:
			_answer("looked", "(Looks at the glass.)", question().seen)
	elif _gaze.glass > 3.5 and not answers.has("glass"):
		aside("glass")
	if phase != WAITING:
		return
	if _gaze.ceiling > 2.5:
		aside("ceiling")
	elif _gaze.pens > 3.5:
		aside("pens")


# --- The machines beside it

func _pens() -> LabTalksPolygraph:
	return get_tree().get_first_node_in_group(LabTalksPolygraph.GROUP) as LabTalksPolygraph


func _deck() -> LabTalksDeck:
	return get_tree().get_first_node_in_group(LabTalksDeck.GROUP) as LabTalksDeck


func _poke(strength: float) -> void:
	var pens := _pens()
	if pens != null:
		pens.poke(strength)


func _on_deck_stopped() -> void:
	if _seat.sitter == null or phase == AWAY or phase == OVER:
		return
	_queue.clear()
	_then = Callable()
	_answers = []
	Captions.offer(self, [])
	if _voice.is_speaking():
		_voice.quiet()
	phase = HALTED
	if not made.has("stopped"): # It says so all the same.
		made["stopped"] = true
		await get_tree().create_timer(1.6, false).timeout
		if phase == HALTED:
			_voice.speak("lab_talks/" + String(LabTalksKit.words().asides.stopped))


func _on_deck_started() -> void:
	if _seat.sitter == null or phase != HALTED:
		return
	if _voice.is_speaking():
		_voice.quiet()
	if step < 0:
		_say(LabTalksKit.words().intro, func() -> void: _ask_next(0))
	else:
		_ask_next(step)
