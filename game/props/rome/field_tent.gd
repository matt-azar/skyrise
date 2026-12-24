class_name RomeFieldTent
extends Prop
## Act 4, scene 1: Antony's table, brought to the war. A wax list of names, a stylus to
## prick them with, and an errand for somebody slight and unmeritable.
##
## The table is made in the data, with the wax tablet's board at BOARD. The will lies
## in a box across the field, and `RomeFieldBox` hands it out.

const BOARD := Vector3(0, 0.862, 0.06)
const TILT := 24.0
## Each name, what is said when it is pricked, and when it is let be.
const NAMES: Array[Array] = [
	["PVBLIVS", "Antony’s sister’s son. That was the price of the next one.", "Lepidus is told. Lepidus consented upon a condition."],
	["PAVLVS", "Lepidus’s brother. He did consent.", "Lepidus looks relieved, and then looks round to see who saw."],
	["CICERO", "He spoke Greek. It was Greek to everybody.", "He will say something about it. At length."],
	["LIGARIVS", "He got out of bed for this.", "He is sick again. It may pass."],
	["ARTEMIDORVS", "He wrote a list of names once, too.", "He goes on writing to people. Nobody reads it."],
	["CINNA", "Which one? It does not say.", "Either one. It has been a hard week for Cinnas."],
	["TITVS THE BAKER", "Nobody at this table has met him. He has a good corner house.", "He will never know. The bread is very ordinary."],
	["WHOEVER READS THIS", "There. You held quite still.", "You put the stylus down a moment. Nobody remarks on it."],
]

var post: PropStation
var fates: Array[int] = [] # 0 not decided, 1 pricked, 2 let be.
var errand := 0 # 1 sent, 2 done.

var _row := 0
var _rows: Array[Label3D] = []
var _spots: Array[MeshInstance3D] = []
var _stylus: Node3D
var _voice: Voice
var _dish: Interactable
var _will: Node3D
var _spoken := false


func _ready() -> void:
	fates.resize(NAMES.size())
	fates.fill(0)
	post = station("Look over the list", "W S: a name     E: prick it     Q: let it be     Esc: leave", Vector3(0.5, 0.2, 0.4), BOARD + Vector3(0, 0.08, 0.02), Vector3(0, 1.45, 0.4), BOARD + Vector3(0, 0.03, -0.01))
	post.field_of_view = 48.0
	post.pressed.connect(_on_pressed)
	post.began.connect(func() -> void: _show())
	post.finished.connect(func() -> void: _show())
	var board := pivot(BOARD)
	board.rotation.x = deg_to_rad(TILT)
	box(Vector3(0.4, 0.018, 0.46), Vector3(0, 0.009, 0), "#4a2f1c r0.7", board)
	box(Vector3(0.35, 0.004, 0.41), Vector3(0, 0.0185, 0), "#38140f r0.35", board)
	box(Vector3(0.3, 0.17, 0.02), BOARD + Vector3(0, -0.02, -0.17), "#4a2f1c r0.7") # What it leans on.
	var head := words("THESE MANY", 0.021, Vector3(0, 0.0215, -0.178), Color("c99f86"), "serif_bold", board)
	head.rotation.x = -PI / 2
	for i: int in NAMES.size():
		var z := -0.14 + i * 0.043
		var row := words(NAMES[i][0], 0.0205, Vector3(-0.125, 0.0215, z), Color("dcbba4"), "serif", board)
		row.rotation.x = -PI / 2
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_rows.append(row)
		var hole := cylinder(0.0055, 0.002, Vector3(-0.146, 0.0212, z), "#e8d4bb r0.8", board)
		hole.visible = false
		_spots.append(hole)
	_stylus = pivot(Vector3(0.1, 0.03, 0.1), board)
	tube([Vector3.ZERO, Vector3(0.035, 0.075, 0.055)], 0.0032, RomeField.GILT, _stylus)
	box(Vector3(0.012, 0.003, 0.014), Vector3(0.037, 0.079, 0.058), RomeField.GILT, _stylus)
	_voice = Voice.add_to(self, Vector3(0, 1.3, -0.5))
	_dish = handle("Ask what Lepidus is for", Vector3(0.3, 0.3, 0.3), Vector3(0.52, 0.86, 0.02), _on_errand)
	_will = pivot(Vector3(0.52, 0.76, 0.02))
	scroll(self, _will)
	_will.visible = false
	remember()
	_show()


## Caesar's will, rolled and sealed, lying across the origin.
static func scroll(prop: Prop, to: Node3D) -> void:
	var paper := prop.cylinder(0.018, 0.2, Vector3(0, 0.02, 0), "#d8c9a0 r0.95", to)
	paper.rotation.z = PI / 2
	var ribbon := prop.cylinder(0.0188, 0.02, Vector3(0, 0.02, 0), "#6e0d10 r0.7", to)
	ribbon.rotation.z = PI / 2
	var seal := prop.cylinder(0.014, 0.005, Vector3(0, 0.0215, 0.019), "#8a1a14 r0.35", to)
	seal.rotation.x = PI / 2


func capture() -> Dictionary:
	return {"fates": fates, "errand": errand}


func restore(state: Dictionary) -> void:
	var had: Array = state.get("fates", [])
	for i: int in mini(had.size(), fates.size()):
		fates[i] = clampi(int(had[i]), 0, 2)
	errand = clampi(int(state.get("errand", 0)), 0, 2)
	_show()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward", true):
		_row = posmod(_row - 1, NAMES.size())
	elif event.is_action_pressed(&"back", true):
		_row = posmod(_row + 1, NAMES.size())
	elif event.is_action_pressed(&"fire"):
		if fates.count(0) == 0:
			fates.fill(0) # The wax is smoothed over.
			_row = 0
			sound("rome_field_cloth", BOARD, -10.0)
			Captions.say(self, "The wax is warmed and smoothed. The same names go back on it.")
		else:
			_decide(1)
	elif event.is_action_pressed(&"extra"):
		_decide(2)
	_show()


func _decide(fate: int) -> void:
	if fates[_row] == 1: # A hole in wax can be smoothed, but not today.
		Captions.say(self, "It is pricked already.")
		return
	fates[_row] = fate
	sound("rome_field_stylus" if fate == 1 else "rome_field_cloth", BOARD, -4.0 if fate == 1 else -14.0)
	if fate == 1 and not _spoken:
		_spoken = true
		_voice.speak("rome_field/spot")
	else:
		Captions.say(self, NAMES[_row][fate])
	if fates.count(0) > 0:
		while fates[_row] != 0:
			_row = (_row + 1) % NAMES.size()
		return
	var pricked := fates.count(1)
	if pricked == 0:
		Captions.say(self, "A clean list. Antony takes the stylus and looks for a sharper one.", 5.0)
	else:
		_voice.speak("rome_field/pricked")
	post.say_hint("E: smooth the wax and begin again     Esc: leave")
	Rome.play(self, "4.1")


func _show() -> void:
	for i: int in _rows.size():
		var here := post.in_use() and i == _row
		_rows[i].modulate = Color("fff0d8") if here else Color("8d6a5a") if fates[i] == 1 else Color("dcbba4")
		_spots[i].visible = fates[i] == 1
	if post.in_use():
		_stylus.position = Vector3(-0.146, 0.03, -0.14 + _row * 0.043)
	else:
		_stylus.position = Vector3(0.12, 0.021, 0.12)
	_will.visible = errand == 2
	match errand:
		0:
			_dish.prompt = "Ask what Lepidus is for"
		1:
			_dish.prompt = "Hand over the will"
		2:
			_dish.prompt = "Wait to be thanked"


func _on_errand(player: Player) -> void:
	match errand:
		0:
			errand = 1
			_voice.speak("rome_field/errand")
			Captions.carry(self, "")
			player.hint_changed.emit("Caesar’s will is in the baggage, by the elevator")
		1:
			if Hands.has(self, "caesars_will"):
				Hands.of(player).discard()
				errand = 2
				sound("card", Vector3(0.5, 0.8, 0))
				_voice.speak("rome_field/slight")
			else:
				_voice.speak("rome_field/or_here")
				player.hint_changed.emit("Caesar’s will is in the baggage, by the elevator")
		2:
			Captions.say(self, "He is already looking at somebody else.")
	_show()
