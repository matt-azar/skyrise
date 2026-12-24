class_name RestPlace
extends Prop
## A spot on a table where a course can be set down, such as before a guest. Stand it on
## the table top, or add one to a prop with `add_to`. What is served there is eaten by the
## player, or by nobody as soon as the player looks away.

## Something was set down, and then eaten by the player (true) or by nobody (false).
signal set_down(data: Dictionary)
signal eaten(data: Dictionary, by_player: bool)

const WAIT := 8.0 # Nobody is in a hurry.

## Nobody eats here if this is off, as at the pass.
@export var guest := true
## What it is called while it is empty.
@export var empty_prompt := "A place, laid for one"

var data: Dictionary = {}

var _drawn: Node3D
var _handle: Interactable
var _waiting := 0


## Adds a place to another prop. `at` is on its table top.
static func add_to(parent: Node3D, id: String, at: Vector3, for_guest := true) -> RestPlace:
	var made := RestPlace.new()
	made.name = id
	made.position = at
	made.guest = for_guest
	parent.add_child(made)
	return made


func _ready() -> void:
	remember()
	_handle = handle(empty_prompt, Vector3(0.32, 0.16, 0.32), Vector3(0, 0.08, 0), use)
	_show()


## True while there is something to eat on it.
func is_full() -> bool:
	return not data.is_empty() and float(data.left) > 0.0


func use(player: Player) -> void:
	var hands := Hands.of(player)
	var carried := hands.item
	if carried != null and String(carried.id).begins_with("dish:"):
		if not data.is_empty():
			Captions.say(self, "Clear the plate first." if not is_full() else "There is already something here.")
			return
		data = carried.data.duplicate(true)
		hands.discard()
		sound("hotel_china", Vector3.ZERO, -8.0)
		_show()
		set_down.emit(data)
		_wait_for_nobody()
	elif data.is_empty():
		Captions.say(self, "Laid for one. It wants a plate.")
	elif not is_full():
		hands.take(RestDish.held_from(data))
		data = {}
		sound("hotel_china", Vector3.ZERO, -12.0)
		_show()
	else:
		data["left"] = float(data.left) - RestDish.BITE
		sound("bite", Vector3.ZERO, -8.0)
		Captions.say(self, RestDish.taste(data))
		if float(data.left) < 0.05:
			_finish(true)
		else:
			_show()


func capture() -> Variant:
	return data


func restore(state: Variant) -> void:
	data = (state as Dictionary).duplicate(true)
	_show()
	_wait_for_nobody()


func _wait_for_nobody() -> void:
	var restaurant := Personne.of(self)
	if not guest or not is_full() or restaurant == null:
		return
	_waiting += 1
	var turn := _waiting
	await get_tree().create_timer(WAIT, false).timeout
	restaurant.when_unseen(self, Vector3.UP * 0.05, func() -> void:
		if turn == _waiting and is_full():
			_finish(false))


func _finish(by_player: bool) -> void:
	data["left"] = 0.0
	_show()
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.serve(String(data.course), float(data.quality))
	eaten.emit(data, by_player)


func _show() -> void:
	if _drawn != null:
		_drawn.queue_free()
		_drawn = null
	if not data.is_empty():
		_drawn = RestDish.draw(self, data)
	if _handle != null:
		_handle.prompt = empty_prompt if data.is_empty() else "Clear the plate" if not is_full() else "Eat the " + String(Personne.COURSES[data.course][0]).to_lower()
