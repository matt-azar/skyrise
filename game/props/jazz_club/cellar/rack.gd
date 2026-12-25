class_name LullCellarRack
extends Prop
## A rack of dusty bottles. Some lie with their labels up, to be taken to the table and read.

## [which wine, x, height] of each that comes out.
@export var wines: Array = []

var _lying: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in wines.size():
		var which := int(wines[i][0])
		var at := Vector3(wines[i][1], wines[i][2], 0.0)
		var one := pivot(at + Vector3(0, 0.0, -0.13))
		one.rotation.x = PI / 2.0 # Neck to the front.
		var turned := pivot(Vector3.ZERO, one)
		turned.rotation.y = PI # The label up.
		LullCellarWine.build(turned, which)
		Blocks.light_from_probes(one)
		_lying.append(one)
		_handles.append(handle("Take the " + LullCellarWine.title(which), Vector3(0.12, 0.12, 0.2), at + Vector3(0, 0, 0.12), _use.bind(i)))


func _use(player: Player, i: int) -> void:
	var which := int(wines[i][0])
	sound("hotel_clink", _handles[i].position, -12.0, 0.8)
	if Hands.has(self, "%s:%d" % [LullCellarWine.ID, which]):
		Hands.of(player).discard()
		_lying[i].show()
		_handles[i].prompt = "Take the " + LullCellarWine.title(which)
		return
	_lying[i].hide() # If it was left somewhere, there is another behind it.
	_handles[i].prompt = "Put back the " + LullCellarWine.title(which)
	Hands.of(player).take(LullCellarWine.held(which))
