class_name CathedralCryptTomb
extends Prop
## A founder, worn smooth. Calling on all six in the order of their lives, with a sprig for each,
## is one of the verger's duties. What each remembers says who was there before.

const GROUP := &"cathedral_crypt_tomb"
const WHO: Array[String] = ["the boatman", "the mason", "the abbess", "the carpenter", "the bellfounder", "the lampkeeper"]
const NOW: Array[String] = ["The boatman, who found the rock empty. First.", "The mason, who came over in the boat.", "The abbess, who was carried to the mason's font.",
	"The carpenter, who was paid in eels.", "The bellfounder, who slept under the new roof.", "The lampkeeper, who still had their faces to look at. Last."]

@export var order := 0

var laid := false
var bloomed := false

var _candle: MultiMeshInstance3D
var _sprig: Node3D


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var wick: Array[Vector3] = [Vector3(0.40, 0.825, 1.06)]
	_candle = CathedralCryptFlames.add(self, wick, 1.3)
	handle("Lay a sprig", Vector3(0.8, 0.34, 1.7), Vector3(0, 0.95, 0.1), func(_player: Player) -> void: _call_on())
	_show()


func _call_on() -> void:
	if laid:
		Captions.say(self, NOW[order])
		return
	if not Hands.has(self, CathedralCryptSprigs.ID):
		Captions.say(self, "There is rosemary in a jar at the end of the room.")
		return
	var before := called()
	if order != before:
		Captions.say(self, "Not yet. Somebody here came before %s." % WHO[order])
		return
	laid = true
	sound("cathedral_crypt_sprig", Vector3(0, 0.95, 0), 0.0)
	sound("cathedral_crypt_light", Vector3(0.4, 0.83, 1.06), -10.0)
	Captions.say(self, NOW[order])
	_show()
	if before + 1 == WHO.size():
		_finish()


## How many have been called on.
func called() -> int:
	return get_tree().get_nodes_in_group(GROUP).filter(func(each: CathedralCryptTomb) -> bool: return each.laid).size()


func _finish() -> void:
	Hands.of(get_tree().get_first_node_in_group(&"player") as Player).discard()
	Cathedral.keep(self, "crypt")
	var here := Cathedral.of(self)
	for each: CathedralCryptTomb in get_tree().get_nodes_in_group(GROUP):
		if here != null:
			here.when_unseen(each, Vector3(0, 1.0, 0), each.bloom)


## The sprigs come into flower, once nobody is watching them.
func bloom() -> void:
	bloomed = true
	_show()


func _show() -> void:
	_candle.visible = laid
	if _sprig != null:
		_sprig.queue_free()
		_sprig = null
	if laid:
		_sprig = CathedralCryptSprigs.make_sprig(bloomed)
		_sprig.position = Vector3(0.11, 0.945, 0.02)
		_sprig.rotation = Vector3(PI / 2.0 - 0.08, 0.5, 0)
		add_child(_sprig)


func capture() -> Array:
	return [laid, bloomed]


func restore(state: Variant) -> void:
	laid = bool((state as Array)[0])
	bloomed = bool((state as Array)[1])
	_show()
