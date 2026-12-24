extends Prop
## The shelf by the door with the tapes pulled for tonight. Each can be carried
## off, and goes back in its own place.

const ACROSS := 4
const STEP := Vector2(0.33, 0.37)

@export var tapes: Array = []

var _cases: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}
var _out: Dictionary[String, Held] = {}
var _wait := 0.0


func _ready() -> void:
	var stock: Array = tapes if not tapes.is_empty() else TapeStock.ON_SHELF
	for i: int in stock.size():
		var id := String(stock[i])
		var at := Vector3((i % ACROSS - (ACROSS - 1) / 2.0) * STEP.x, 1.52 - (i / ACROSS) * STEP.y, 0.06)
		var spot := pivot(at)
		spot.rotation.x = -0.12
		TapeStock.case(spot, id)
		_cases[id] = spot
		_handles[id] = handle("", Vector3(0.28, 0.3, 0.1), at + Vector3(0, 0.13, 0.03), _use.bind(id))
	words("PULLED FOR TONIGHT", 0.075, Vector3(0, 2.17, 0.362), Color("#f3ead3"), "round")
	_look()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.3
		_look()


## A tape is gone from here while the player has it or it is in the player.
func _look() -> void:
	var decks := get_tree().get_nodes_in_group(TapeDeck.GROUP)
	var carried := Hands.carried(self)
	for id: String in _cases:
		if _out.has(id) and not is_instance_valid(_out[id]):
			_out.erase(id)
		var threaded: bool = decks.any(func(deck: Node) -> bool: return (deck as TapeDeck).tape == id)
		var home := not threaded and not _out.has(id) and not (carried != null and carried.id == StringName(TapeStock.PREFIX + id))
		_cases[id].visible = home
		var title := String(TapeStock.info(id).title).capitalize()
		_handles[id].enabled = home or TapeStock.is_tape(carried)
		_handles[id].prompt = ("Take " + title) if home else "Put the tape back"


func _use(player: Player, id: String) -> void:
	var hands := Hands.of(player)
	if TapeStock.is_tape(hands.item) and (not _cases[id].visible or TapeStock.name_of(hands.item) == id):
		hands.discard()
		sound("tv_clunk", _handles[id].position, -14.0, 1.3)
	elif _cases[id].visible:
		if TapeStock.is_tape(hands.item): # Swapping: the old one goes home.
			hands.discard()
		_out[id] = TapeStock.make(id)
		hands.take(_out[id])
		sound("tv_clunk", _handles[id].position, -14.0, 1.5)
	_look.call_deferred()
