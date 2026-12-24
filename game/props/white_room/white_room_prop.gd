class_name WhiteRoomProp
extends Prop
## Base for props that belong to some ages of the white room. Between `first` and
## `last` the prop is there. Outside them it is gone, once nobody is looking.
## Override `_grow_old` to look different at each age instead.

@export var first := WhiteRoom.ARRIVED
@export var last := WhiteRoom.SLAB
## Where to look for it, from its origin.
@export var middle := Vector3(0, 0.6, 0)
## The player must be this far away for it to come or go.
@export var room_needed := 1.3

var room: WhiteRoom
var here := true

var _layers: Dictionary[CollisionObject3D, int] = {}
var _wanted := -1


## Call this at the end of _ready, when all the parts are made.
func live() -> void:
	room = WhiteRoom.of(self)
	if room == null:
		return
	room.aged.connect(_on_aged)
	room.restored.connect(func() -> void: _change(room.age, true))
	_change(room.age, true)


## What to do when the room is `age` years on. Nobody is looking.
func _grow_old(_age: int, _instant: bool) -> void:
	pass


func _on_aged(age: int) -> void:
	var waiting := _wanted >= 0
	_wanted = age
	if not waiting:
		room.when_unseen(self, middle, func() -> void:
			var to := _wanted
			_wanted = -1
			_change(to, false), room_needed)


func _change(age: int, instant: bool) -> void:
	_appear(age >= first and age <= last)
	_grow_old(age, instant)


func _appear(now: bool) -> void:
	if now == here:
		return
	here = now
	visible = now
	if now:
		for body: CollisionObject3D in _layers:
			if is_instance_valid(body):
				body.collision_layer = _layers[body]
		_layers.clear()
		return
	for node: Node in [self as Node] + find_children("*", "CollisionObject3D", true, false):
		var body := node as CollisionObject3D
		_layers[body] = body.collision_layer
		body.collision_layer = 0
