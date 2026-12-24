class_name HauntedAlphabet
extends HauntedNursery
## Alphabet blocks in a row. They spell something. Knock them over, or do
## anything else in the house, and once nobody looks they answer.

const EDGE := 0.052
const COUNT := 8
const FACES: Array[String] = ["#c8b48a r0.7", "#b89a6a r0.7", "#d0bc94 r0.7"]
const INKS: Array[String] = ["8a2620", "24506a", "2f5a38", "a0701c"]
const SPARES := "QXZJVKWB"
const IDLE: Array[String] = ["PLAY", "HIDE", "COUNT", "STAY", "TEN MORE", "NOT YET", "UPSTAIRS", "AGAIN"]

var word := "PLAY"

var _blocks: Array[Node3D] = []
var _letters: Array = []
var _next := ""
var _fallen := false
var _idle := 0
var _handle: Interactable


func _ready() -> void:
	remember()
	for i: int in COUNT:
		var block := pivot(Vector3.ZERO)
		rounded(Vector3.ONE * EDGE, 0.004, Vector3.ZERO, FACES[i % 3], block)
		var ink := Color(INKS[i % 4])
		var faces: Array[Label3D] = []
		for turn: int in 4:
			var side := pivot(Vector3.ZERO, block)
			side.rotation.x = turn * PI / 2.0
			box(Vector3(EDGE * 0.86, 0.0025, 0.001), Vector3(0, EDGE * 0.41, EDGE / 2.0 + 0.0002), "#%s r0.6" % INKS[i % 4], side)
			box(Vector3(EDGE * 0.86, 0.0025, 0.001), Vector3(0, -EDGE * 0.41, EDGE / 2.0 + 0.0002), "#%s r0.6" % INKS[i % 4], side)
			faces.append(words("A", 0.034, Vector3(0, 0, EDGE / 2.0 + 0.001), ink, "serif_bold", side))
		_letters.append(faces)
		_blocks.append(block)
	_handle = handle("Knock over the blocks", Vector3(COUNT * EDGE * 1.06, EDGE * 2.2, EDGE * 2.0), Vector3(0, EDGE, 0), func(_by: Player) -> void: tumble())
	_spell(word)
	HauntedHouse.behind_back(self, 4.0, Vector3(0, 0.05, 0), _answer)
	FloorManager.when_complete(_listen)


func more() -> Variant:
	return word


func restore_more(saved: Variant) -> void:
	_spell(String(saved))


func _listen() -> void:
	var there := house()
	if there == null:
		return
	there.news.connect(_on_news)


func _on_news(what: StringName, about: Dictionary) -> void:
	match what:
		&"pip_hides":
			_next = "LOOK"
		&"pip_found":
			_next = "AGAIN" if int(about.get("times", 1)) < 3 else "THANKS"
		&"rested":
			_next = String(about.get("spirit", "bye")).to_upper().left(COUNT)
		&"knock":
			_next = "WHO"
		&"tea":
			_next = "SUGAR"
		&"drawn":
			_next = "PRETTY"
		&"bath":
			_next = "TOO HOT"
		&"weighed":
			_next = "TWO"
		&"wake":
			_next = "GOODBYE"


func tumble() -> void:
	if _fallen:
		say("You could stack them again. Or wait.")
		return
	_fallen = true
	sound(N + "blocks", Vector3.ZERO, -6.0)
	var dice := RandomNumberGenerator.new()
	for block: Node3D in _blocks:
		var to := Vector3(block.position.x * 1.1 + dice.randf_range(-0.02, 0.02), EDGE / 2.0, dice.randf_range(-0.05, 0.08))
		var tween := create_tween().set_parallel()
		tween.tween_property(block, ^"position", to, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(block, ^"rotation", Vector3(PI / 2.0 * dice.randi_range(1, 3), dice.randf_range(-1.0, 1.0), 0), 0.35)
	if _next.is_empty():
		_next = ["RUDE", "OW", "PICK UP", "NOT NICE"].pick_random()


func _answer() -> void:
	if away() > 12.0 or (_next.is_empty() and randf() > 0.06):
		return
	if _next.is_empty():
		_idle = (_idle + 1) % IDLE.size()
		_next = IDLE[_idle]
	_spell(_next)
	_next = ""
	sound(N + "block", Vector3.ZERO, -16.0)


## Letters in the front row, and what is left over in a pile behind.
func _spell(new_word: String) -> void:
	word = new_word.to_upper().left(COUNT)
	_fallen = false
	var spare := 0
	for i: int in COUNT:
		var block := _blocks[i]
		var letter := word[i] if i < word.length() and word[i] != " " else SPARES[i]
		for face: Label3D in _letters[i] as Array[Label3D]:
			face.text = letter
		if i < word.length() and word[i] != " ":
			block.position = Vector3((i - (word.length() - 1) / 2.0) * EDGE * 1.06, EDGE / 2.0, 0.03)
			block.rotation = Vector3(0, sin(i * 5.3 + word.length()) * 0.07, 0)
		else:
			block.position = Vector3((spare % 3 - 1) * EDGE * 1.3 + 0.05, EDGE * (0.5 if spare < 3 else 1.5), -0.055)
			block.rotation = Vector3(0, 0.5 + spare * 1.1, 0)
			spare += 1
