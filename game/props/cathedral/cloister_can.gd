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
		sound("metal_clink" if ResourceLoader.exists("res://art/sounds/metal_clink.ogg") else "clink", Vector3.ZERO, -14.0, 0.6)
	elif _here.visible:
		_here.hide()
		var can := make()
		Hands.of(player).take(can)
		Captions.say(self, "It is empty. The well is in the middle of the garden.")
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
	const TIN := "#5f7078 r0.45 m0.6"
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.095, 0), Vector2(0.1, 0.01), Vector2(0.092, 0.17), Vector2(0.098, 0.18), Vector2(0.09, 0.182), Vector2(0.085, 0.17), Vector2(0, 0.12)], Vector3.ZERO, TIN)
	made.tube([Vector3(-0.08, 0.05, 0), Vector3(-0.17, 0.11, 0), Vector3(-0.27, 0.21, 0)], 0.012, TIN)
	made.lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.036, 0.03), Vector2(0.03, 0.038), Vector2(0, 0.042)], Vector3(-0.285, 0.21, 0), CathedralCloister.BRASS, Vector3(0, 0, 48))
	made.tube([Vector3(0.09, 0.03, 0), Vector3(0.16, 0.08, 0), Vector3(0.16, 0.18, 0), Vector3(0.09, 0.235, 0), Vector3(-0.02, 0.25, 0), Vector3(-0.08, 0.18, 0)], 0.007, TIN)
	made.tube([Vector3(-0.09, 0.15, 0), Vector3(-0.2, 0.165, 0)], 0.005, TIN)
	var node := MeshInstance3D.new()
	node.mesh = made.build()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	to.add_child(node)
