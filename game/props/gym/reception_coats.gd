extends Prop
## Coat hooks. Two things hang there, and either can be worn. Anything small the player carries can be hung up too.

const Pieces := preload("res://game/props/mall/pieces.gd")
const PARTS: Array[String] = ["Raincoat", "TrackTop"]
const COATS: Array[Array] = [[1, "Raincoat", "There are two ticket stubs in the pocket."], [4, "Track top", "It says LAPWING across the back. The pockets are empty."]]

var gone: Array = []

var _shapes: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in COATS.size():
		var at := Vector3(-0.63 + int(COATS[i][0]) * 0.21, 1.62, 0.1)
		var coat := pivot(at)
		part(Pieces.of("gym_coats", PARTS[i]), Vector3.ZERO, coat)
		_shapes.append(coat)
		_handles.append(handle("", Vector3(0.42, 0.9, 0.2), at + Vector3(0, -0.42, 0.02), func(player: Player) -> void: _use(i, player)))
	_show()


func capture() -> Variant:
	return gone


func restore(state: Variant) -> void:
	gone = (state as Array).map(func(i: Variant) -> int: return int(i))
	_show()


func _show() -> void:
	for i: int in COATS.size():
		var title := String(COATS[i][1]).to_lower()
		_shapes[i].visible = i not in gone
		_handles[i].prompt = ("Hang up the " if i in gone else "Take the ") + title


func _use(i: int, player: Player) -> void:
	sound("rustle", _shapes[i].position, -10.0)
	if i in gone:
		if Hands.has(self, "gym_coat:%d" % i):
			Hands.of(player).discard()
		gone.erase(i)
	else:
		gone.append(i)
		var coat := Held.new(StringName("gym_coat:%d" % i), COATS[i][1], Vector3(0.4, 0.12, 0.3))
		coat.pose = Transform3D(Basis.IDENTITY, Vector3(0.22, -0.42, -0.55))
		part(Pieces.of("gym_coats", PARTS[i] + "Folded"), Vector3.ZERO, coat)
		coat.verb = "Check the pockets"
		var says: String = COATS[i][2]
		coat.on_use = func(by: Player) -> void: Captions.say(by, says)
		Hands.of(player).take(coat)
	_show()
