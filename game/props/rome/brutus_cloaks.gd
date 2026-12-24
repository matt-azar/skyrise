class_name RomeBrutusCloaks
extends Prop
## Six pegs by the gate. After the knock, and only while nobody looks, six cloaks and six
## hats are hanging there. Their owners can be told by what is in the folds.

const NAMES: Array[String] = ["Cassius", "Casca", "Decius", "Cinna", "Metellus", "Trebonius"]
const FOUND: Array[String] = [
	"Ink on the right cuff, in four colors. It wants no more proof. Cassius.",
	"A belt that a sword hangs from, and no sword. He left it on the garden table. Casca.",
	"A list: trees for unicorns, glasses for bears, holes for elephants, flatterers for men. Decius.",
	"Candle wax on both gloves. He has been sticking something to a statue. Cinna.",
	"A petition for a brother, folded small. It has been refused before. Metellus Cimber.",
	"Two cups in a napkin. His part is to keep somebody talking outside. Trebonius.",
]
const GAP := 0.5
const PEG := 1.72

var has_come := false
var known: Array[bool] = [false, false, false, false, false, false]

var _hung: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _voice: Voice
var _time := 0.0
var _is_coming := false


func _ready() -> void:
	for i: int in 6:
		var at := Vector3((i - 2.5) * GAP, PEG, 0.05)
		var one := pivot(at)
		var cloak := RomeBrutusModels.add(one, "cloak_%d" % i, Vector3(0, -0.02, -0.03))
		cloak.scale = Vector3(1, 1, 1.25)
		var hat := RomeBrutusModels.add(one, "hat_%d" % i, Vector3(0.0, 0.13, 0.085))
		hat.rotation = Vector3(0.5, i * 1.1, 0.12 * sin(i * 2.0))
		hat.scale = Vector3.ONE * 0.92
		_hung.append(one)
		_handles.append(handle("", Vector3(0.44, 1.1, 0.28), at + Vector3(0, -0.5, 0.06), func(_player: Player) -> void: _look(i)))
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.4), -4.0)
	remember()
	_show()
	var rome := Rome.of(self)
	if rome != null:
		rome.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"brutus_knock":
				come())


func capture() -> Dictionary:
	return {"come": has_come, "known": known}


func restore(state: Dictionary) -> void:
	has_come = bool(state.get("come", false))
	var saved: Array = state.get("known", [])
	for i: int in mini(saved.size(), 6):
		known[i] = bool(saved[i])
	_show()


## Somebody has knocked. They are let in while nobody looks.
func come() -> void:
	if has_come or _is_coming:
		return
	_is_coming = true
	await get_tree().create_timer(1.2, false).timeout
	var rome := Rome.of(self)
	if rome == null:
		return
	rome.when_unseen(self, Vector3(0, 1.2, 0.2), func() -> void:
		has_come = true
		_show()
		sound("curtain", Vector3(0, 1.4, 0), -16.0, 0.8))


func _show() -> void:
	for i: int in 6:
		_hung[i].visible = has_come
		RomeBrutusModels.allow(_handles[i], has_come)
		_handles[i].prompt = NAMES[i] + "’ cloak" if known[i] and NAMES[i].ends_with("s") else NAMES[i] + "’s cloak" if known[i] else "Look in the folds"


func _look(i: int) -> void:
	sound("rustle", Vector3((i - 2.5) * GAP, 1.4, 0.1), -10.0, randf_range(0.8, 1.0))
	if not known.has(true):
		_voice.speak("rome_brutus/hats")
		await _voice.said
	known[i] = true
	_show()
	Captions.say(self, FOUND[i])


## Somebody knocks anyway, once the player has been in the orchard for a while.
func _process(delta: float) -> void:
	if has_come or _is_coming:
		set_process(false)
		return
	if RomeBrutusModels.player_near(self, 9.0):
		_time += delta
		if _time > 75.0:
			sound("rome_brutus_knock", Vector3(-3.5, 1.3, 0.1), -4.0)
			come()
