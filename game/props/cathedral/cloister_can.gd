class_name CathedralCloisterCan
extends Prop
## The watering can on the potting bench. The well fills it, and it holds enough for three beds.

const ID := &"cathedral_can"
const BEDS := 3.0

var _here: Node3D
var _take: Interactable


func _ready() -> void:
	_here = pivot(Vector3.ZERO)
	_shape(_here)
	_take = handle("Take the watering can", Vector3(0.4, 0.32, 0.24), Vector3(0, 0.15, 0), _used)
	FloorManager.when_complete(func() -> void:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null:
			_look())


func _process(_delta: float) -> void:
	if not _here.visible: # Someone has it, or left it lying somewhere.
		_look()


func _look() -> void:
	var held := Hands.has(self, ID)
	_take.prompt = "Put back the watering can" if held else "Take the watering can"
	CathedralCloister.allow(_take, held or _here.visible)


func _used(player: Player) -> void:
	if Hands.has(self, ID):
		Hands.of(player).discard()
		_here.show()
		sound("clink", Vector3.ZERO, -14.0, 0.6)
	elif _here.visible:
		_here.hide()
		var can := make()
		Hands.of(player).take(can)
		Captions.say(self, "The can is empty. Fill it at the well.")
	_look()


static func make() -> Held:
	var can := Held.new(ID, "Watering can", Vector3(0.2, 0.26, 0.4))
	can.data = {"water": 0.0}
	can.pose = Transform3D(Basis.from_euler(Vector3(0.06, 0.25 - PI / 2.0, 0)), Vector3(0.24, -0.42, -0.5))
	var body := Node3D.new()
	can.add_child(body)
	_shape(body)
	return can


## Points its spout along -x.
static func _shape(to: Node3D) -> void:
	var can := (load("res://art/models/watering_can_metal_01/watering_can_metal_01.gltf") as PackedScene).instantiate() as Node3D
	can.rotation.y = -PI / 2.0
	for node: Node in can.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	to.add_child(can)
