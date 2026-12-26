extends Prop
## Coat hooks in the passage: two coats and a hat, with things in their pockets.

const COATS: Array[Array] = [
	[0, "White coat", "coat_white", ["There is a thermometer case in the pocket.", "The collar is marked E. Farrow."]],
	[2, "Blue coat", "coat_blue", ["There is a bus ticket in the pocket.", "The collar is marked C. Dray."]],
	[4, "Hat", "", ["The card in the band reads T. Crane."]],
]
const CLOTHES := "res://art/models/hospital_clothes/hospital_clothes.glb"
const HAT := "res://art/models/basement_fedora_gray/basement_fedora_gray.gltf"

var _gone: Array[int] = []
var _shapes: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in COATS.size():
		var at := Vector3(-0.5 + int(COATS[i][0]) * 0.2, 1.645, 0.09)
		var coat := pivot(at)
		if i == 2:
			_hat(coat, Vector3(0, -0.055, 0.07), Vector3(38, 0, 0))
		else:
			MadeModel.add(coat, CLOTHES, COATS[i][2], Vector3(0, 0.03, 0.02), Vector3(0, 4 - i * 4, 0), 0.9)
		_shapes.append(coat)
		var size := Vector3(0.3, 0.3, 0.26) if i == 2 else Vector3(0.38, 0.95, 0.22)
		_handles.append(handle("", size, at + Vector3(0, 0.02 if i == 2 else -0.44, 0.03), func(player: Player) -> void: _use(i, player)))
	_show()


func _show() -> void:
	for i: int in COATS.size():
		_shapes[i].visible = i not in _gone
		_handles[i].prompt = ("Hang up the " if i in _gone else "Take the ") + String(COATS[i][1]).to_lower()


func _use(i: int, player: Player) -> void:
	sound("hotel_coat", _shapes[i].position, -10.0)
	if i in _gone:
		if Hands.has(self, "hospital_front_coat:%d" % i):
			Hands.of(player).discard()
		_gone.erase(i)
	else:
		_gone.append(i)
		Hands.of(player).take(_carried(i))
	_show()


func _carried(i: int) -> Held:
	var held := Held.new(StringName("hospital_front_coat:%d" % i), COATS[i][1], Vector3(0.36, 0.12, 0.28))
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.42, -0.55))
	if i == 2:
		_hat(held, Vector3(0, 0.02, 0), Vector3.ZERO)
		held.verb = "Look in the band"
	else:
		MadeModel.add(held, CLOTHES, "fold_linen_thick" if i == 0 else "fold_cobalt", Vector3.ZERO, Vector3.ZERO, 0.98)
		held.verb = "Check the pockets"
	var says: Array = COATS[i][3]
	held.data["looked"] = 0
	held.on_use = func(by: Player) -> void:
		Captions.say(by, says[int(held.data.looked) % says.size()])
		held.data.looked = int(held.data.looked) + 1
	return held


func _hat(parent: Node3D, at: Vector3, turn: Vector3) -> void:
	var hat := (load(HAT) as PackedScene).instantiate() as Node3D
	hat.position = at
	hat.rotation_degrees = turn
	parent.add_child(hat)
