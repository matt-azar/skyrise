extends Prop
## Numbered hooks in the booth, facing +Z. A key fits the car in the bay with its
## number. A key that is gone for good is back on its hook the next time.

const COLUMNS := 10
const STEP := Vector2(0.092, 0.13)
const FIRST := 1
const COUNT := 40

## The bays whose keys hang here.
@export var bays: Array = []

var _keys: Dictionary[String, Node3D] = {}


func _ready() -> void:
	var size := Vector2(COLUMNS * STEP.x + 0.08, COUNT / COLUMNS * STEP.y + 0.16)
	box(Vector3(size.x, size.y, 0.025), Vector3(0, 0, 0.0125), "#6b4322 r0.55")
	box(Vector3(size.x - 0.03, size.y - 0.03, 0.004), Vector3(0, 0, 0.027), "#2f4a44 r0.8")
	words("KEYS", 0.055, Vector3(0, size.y / 2.0 - 0.05, 0.031), Color("f2e6c6"), "bold")
	var hooks := MultiMesh.new()
	hooks.transform_format = MultiMesh.TRANSFORM_3D
	hooks.mesh = Blocks.cylinder_mesh(Vector3(0.006, 0.026, 0.006), "brass")
	hooks.instance_count = COUNT
	for i: int in COUNT:
		var at := _hook(i)
		hooks.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.25), at + Vector3(0, 0, 0.012)))
		words(str(FIRST + i), 0.022, at + Vector3(0, 0.026, 0.002), Color("d9cdb0"), "sign").visibility_range_end = 6.0
	var node := MultiMeshInstance3D.new()
	node.multimesh = hooks
	node.visibility_range_end = 10.0
	add_child(node)
	for bay: String in bays:
		_hang(bay)
	Blocks.light_from_probes(self)
	remember()


func _hook(i: int) -> Vector3:
	return Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * STEP.x, 0.13 - (i / COLUMNS) * STEP.y, 0.03)


func _hang(bay: String) -> void:
	var spot := pivot(_hook(int(bay) - FIRST) + Vector3(0, -0.004, 0.02))
	build_key(spot, bay)
	_keys[bay] = spot
	var touch := handle("Key %s" % bay, Vector3(0.075, 0.11, 0.05), Vector3(0, -0.035, 0), func(player: Player) -> void: _on_used(player, bay), spot)
	touch.name = "Touch"


static func build_key(parent: Node3D, bay: String) -> void:
	for part_of: Array in [[Vector3(0.022, 0.024, 0.002), Vector3(0, -0.014, 0), "brass"], [Vector3(0.007, 0.034, 0.002), Vector3(0, -0.042, 0), "brass"], [Vector3(0.03, 0.045, 0.003), Vector3(0.012, -0.05, 0.004), "#b3482a r0.5"]]:
		var node := MeshInstance3D.new()
		node.mesh = Blocks.box_mesh(part_of[0], part_of[2])
		node.position = part_of[1]
		node.visibility_range_end = 9.0
		parent.add_child(node)
	var label := Label3D.new()
	label.text = bay
	label.font = Lettering.font("sign")
	label.font_size = 48
	label.pixel_size = 0.022 / 48.0
	label.outline_size = 0
	label.modulate = Color("f2e6c6")
	label.position = Vector3(0.012, -0.052, 0.006)
	label.visibility_range_end = 4.0
	parent.add_child(label)


static func make_key(bay: String) -> Held:
	var item := Held.new(StringName(GarageCar.HOOK + bay), "Key %s" % bay, Vector3(0.05, 0.02, 0.09))
	var body := Node3D.new()
	body.scale = Vector3.ONE * 1.3
	body.rotation = Vector3(-0.3, 0.4, 0)
	body.position.y = 0.05
	item.add_child(body)
	build_key(body, bay)
	item.pose = Transform3D(Basis.IDENTITY, Vector3(0.17, -0.2, -0.38))
	return item


func _on_used(player: Player, bay: String) -> void:
	var hands := Hands.of(player)
	sound("garage_key", _keys[bay].position, -6.0)
	if Hands.has(self, GarageCar.HOOK + bay):
		hands.discard()
		_show(bay, true)
	elif _keys[bay].get_meta(&"here", true):
		hands.take(make_key(bay))
		_show(bay, false)
		Captions.say(self, _whose(bay))
	else:
		Captions.say(self, "The hook for bay %s is empty." % bay)


func _whose(bay: String) -> String:
	for node: Node in get_tree().get_nodes_in_group(GarageCar.GROUP):
		var car := node as GarageCar
		if car.bay == bay:
			return "Bay %s. The %s." % [bay, NAMES[car.model]]
	return "Bay %s. Nothing has been parked there for years." % bay


const NAMES: Dictionary[String, String] = {
	"coupe": "Halcyon Meridian", "fins": "Corvane Regent", "boxy": "Halcyon Baronet", "taxi": "taxi",
	"wagon": "Corvane wagon", "pickup": "Tolliver pickup", "van": "Tolliver van", "pico": "little Vellini",
}


func _show(bay: String, here: bool) -> void:
	_keys[bay].set_meta(&"here", here)
	for node: Node in _keys[bay].get_children():
		if node is VisualInstance3D:
			(node as VisualInstance3D).visible = here
	(_keys[bay].get_node(^"Touch") as Interactable).prompt = ("Key %s" if here else "Hook %s") % bay


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 120 != 0:
		return
	for bay: String in _keys:
		if not _keys[bay].get_meta(&"here", true) and not _is_out(bay):
			_show(bay, true)


## True while the key is in someone's hand, lying somewhere, or in its car.
func _is_out(bay: String) -> bool:
	if Hands.has(self, GarageCar.HOOK + bay):
		return true
	for node: Node in get_tree().get_nodes_in_group(GarageCar.GROUP):
		if (node as GarageCar).bay == bay and (node as GarageCar).key_in:
			return true
	for node: Node in FloorManager.containing(self).floor_root.find_children("*", "RigidBody3D", false, false):
		if node is Hands.Dropped and (node as Hands.Dropped).item.id == StringName(GarageCar.HOOK + bay):
			return true
	return false


func capture() -> Variant:
	var gone: Array[String] = []
	for node: Node in get_tree().get_nodes_in_group(GarageCar.GROUP):
		if (node as GarageCar).key_in and _keys.has((node as GarageCar).bay):
			gone.append((node as GarageCar).bay)
	return gone


func restore(state: Variant) -> void:
	for bay: String in state:
		if _keys.has(bay):
			_show(bay, false)
