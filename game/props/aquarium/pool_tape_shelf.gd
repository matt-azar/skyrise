class_name PoolTapeShelf
extends Prop
## Shelves of recordings. Five boxes face out and can be taken to the recorder.

const GROUP := &"pool_tape_shelves"
const ROW := 1.268

var _boxes: Dictionary[String, Node3D] = {}
var _spots: Dictionary[String, Interactable] = {}


func _ready() -> void:
	add_to_group(GROUP)
	var number := 0
	for id: String in PoolTapeDeck.TAPES:
		var x := (number - 2) * 0.232
		var place := pivot(Vector3(x, ROW, 0.03))
		place.rotation = Vector3(-0.14, 0, 0)
		var facts := PoolTapeDeck.TAPES[id]
		rounded(Vector3(0.185, 0.185, 0.018), 0.003, Vector3(0, 0.0925, 0), String(facts.cover) + " r0.75", place)
		var card := PoolTapeDeck.cover(id)
		card.position = Vector3(0, 0.0925, 0.0095)
		place.add_child(card)
		Blocks.light_from_probes(place)
		_boxes[id] = place
		_spots[id] = handle("", Vector3(0.21, 0.23, 0.1), Vector3(x, ROW + 0.1, 0.05), _use.bind(id))
		number += 1
	FloorManager.when_complete(refresh)


## Shows the boxes that are neither carried nor on the recorder.
func refresh() -> void:
	if not is_inside_tree():
		return
	var carried := PoolTapeDeck.carried_tape(self)
	for id: String in _boxes:
		var loaded := get_tree().get_nodes_in_group(PoolTapeDeck.GROUP).any(func(deck: Node) -> bool: return (deck as PoolTapeDeck).tape == id)
		var here := not loaded and carried != id
		_boxes[id].visible = here
		_spots[id].enabled = here or carried == id
		_spots[id].prompt = "Put it back" if carried == id else "Take \"%s\"" % PoolTapeDeck.TAPES[id].title


func _use(player: Player, id: String) -> void:
	sound("page", Vector3(0, ROW, 0.1), -10.0, 0.75)
	if PoolTapeDeck.carried_tape(self) == id:
		Hands.of(player).discard()
	else:
		if not PoolTapeDeck.carried_tape(self).is_empty(): # One at a time, and the other goes home.
			Hands.of(player).discard()
		Hands.of(player).take(PoolTapeDeck.box_of(id))
	refresh()
