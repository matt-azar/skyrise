class_name KeptPlace
extends Node
## Where a thing stands that there is only one of. While the player has it, or it lies
## about on the floor, its place is empty. It can be put back, and it is there again
## once it is used up or the floor is loaded anew.
##
##     KeptPlace.of(handle("Take the lantern", ...), [_lantern], "rome_lantern")

const TICK := 0.2

## May be set to say that the thing is in use somewhere, such as in a machine.
var elsewhere := Callable()

var _handle: Interactable
var _looks: Array[Node3D] = []
var _id := ""
var _take: Array[Callable] = []
var _taking := ""
var _gone: WeakRef
var _wait := 0.0


## `take` is a handle that gives the player something with this id, and `looks` what is seen of it there.
static func of(take: Interactable, looks: Array[Node3D], id: String) -> void:
	take.add_child(make(take, looks, id))


## The same, for a place that needs `elsewhere`. Add it to the handle yourself.
static func make(take: Interactable, looks: Array[Node3D], id: String) -> KeptPlace:
	var made := KeptPlace.new()
	made.name = "KeptPlace"
	made._handle = take
	made._looks = looks
	made._id = id
	made._taking = take.prompt
	for link: Dictionary in take.used.get_connections():
		made._take.append(link.callable as Callable)
		take.used.disconnect(link.callable as Callable)
	take.used.connect(made._on_used)
	return made


func _ready() -> void:
	_adopt() # It may be brought back from another floor.
	refresh()
	if elsewhere.is_valid():
		FloorManager.when_complete(refresh)


## What the player carries is the thing itself.
func _adopt() -> void:
	var held := Hands.carried(self)
	if held != null and held.id == _id:
		_gone = weakref(held)


func is_away() -> bool:
	var held := _gone.get_ref() as Held if _gone != null else null
	return (held != null and not held.is_queued_for_deletion()) or (elsewhere.is_valid() and bool(elsewhere.call()))


func refresh() -> void:
	if elsewhere.is_valid(): # It may just have been taken out again.
		_adopt()
	var away := is_away()
	var here := Hands.carried(self) if away else null
	var back: bool = here != null and _gone != null and here == _gone.get_ref()
	for look: Node3D in _looks:
		look.visible = not away
	_handle.prompt = "Put %s back" % _taking.trim_prefix("Take ") if back else _taking
	# Its shapes, as the layer belongs to whoever opens the drawer it lies in.
	for shape: Node in _handle.get_children():
		if shape is CollisionShape3D:
			(shape as CollisionShape3D).set_deferred(&"disabled", away and not back)
	set_process(away)


func _on_used(player: Player) -> void:
	var held := Hands.of(player).item
	if _gone != null and held != null and held == _gone.get_ref():
		Hands.of(player).discard()
		_gone = null
		Sounds.play(_handle, "click", Vector3.ZERO, -16.0, 0.8)
	elif is_away():
		return
	else:
		var before := held
		for action: Callable in _take:
			action.call(player)
		held = Hands.of(player).item
		if held != null and held != before and held.id == _id:
			_gone = weakref(held)
	refresh()


func _process(delta: float) -> void:
	_wait += delta
	if _wait >= TICK:
		_wait = 0.0
		refresh()
