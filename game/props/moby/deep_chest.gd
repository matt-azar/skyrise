class_name MobyDeepChest
extends Prop
## The hoard of "the miser-merman, Wisdom": what has gone over the side of ships.
## Things can be taken out, looked at and put back.

const THINGS: Array[Dictionary] = [
	{"id": "coin", "title": "Coin", "says": "Rubbed smooth on both sides. It could be worth anything."},
	{"id": "key", "title": "Key", "says": "It has a tag: SPARE."},
	{"id": "spectacles", "title": "Spectacles", "says": "Everything looks the same through them, but closer."},
	{"id": "thimble", "title": "Thimble", "says": "A sailmaker's. There is a dent for every sail."},
	{"id": "watch", "title": "Watch", "says": "Stopped at twenty past four. It is right twice a day, and it's in no hurry."},
	{"id": "button", "title": "Button", "says": "Navy blue, four holes. Somebody has been cold ever since."},
	{"id": "ring", "title": "Ring", "says": "Inside, in small letters: COME HOME."},
	{"id": "marble", "title": "Marble", "says": "Green glass. It's quite happy here."},
]

var is_open := false
var taken: Array = []

var _lid: Node3D
var _hinge: Interactable
var _heap: Interactable


func _ready() -> void:
	MobyDeep.add(self, "chest", MobyDeep.thing(0.1))
	MobyDeep.add(self, "hoard", MobyDeep.thing(0.7))
	_lid = pivot(Vector3(0, 0.455, -0.27))
	MobyDeep.add(_lid, "chest_lid", MobyDeep.thing(0.1))
	_hinge = handle("Open the chest", Vector3(1.05, 0.3, 0.3), Vector3(0, 0.42, 0.2), func(_player: Player) -> void: _turn(not is_open))
	_heap = handle("Take something", Vector3(0.8, 0.12, 0.3), Vector3(0, 0.44, -0.08), _take)
	remember()
	_show()


func _turn(now: bool) -> void:
	is_open = now
	sound("moby_deep_lid", Vector3(0, 0.4, 0), 0.0, 1.0 if now else 0.85)
	_heap.enabled = now
	_hinge.prompt = "Close the chest" if now else "Open the chest"
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_lid, ^"rotation:x", -1.85 if now else 0.0, 1.3)


func _show() -> void:
	_lid.rotation.x = -1.85 if is_open else 0.0
	_heap.enabled = is_open
	_hinge.prompt = "Close the chest" if is_open else "Open the chest"


func _take(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"moby_deep_find":
		taken.erase(hands.item.data.kind)
		hands.discard()
		sound("moby_deep_coins", Vector3(0, 0.4, 0), -4.0)
		_heap.prompt = "Take something"
		return
	if taken.size() >= THINGS.size(): # The sea brings more.
		taken.clear()
	var left := THINGS.filter(func(one: Dictionary) -> bool: return one.id not in taken)
	var thing: Dictionary = left.pick_random()
	taken.append(thing.id)
	hands.take(find(thing))
	sound("moby_deep_coins", Vector3(0, 0.4, 0), -2.0)
	Captions.say(self, thing.says)
	_heap.prompt = "Take something, or put it back"


## One of the things, as something to carry.
static func find(thing: Dictionary) -> Held:
	var held := Held.new(&"moby_deep_find", thing.title, Vector3(0.06, 0.04, 0.06))
	held.verb = "Look closer"
	held.data = {"kind": thing.id}
	held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.3, 0)), Vector3(0.12, -0.13, -0.32))
	held.on_use = func(player: Player) -> void: Captions.say(player, thing.says)
	var brass := "#9a7a3e r0.35 m0.8"
	var shapes: Array[Mesh] = []
	match String(thing.id):
		"coin":
			shapes = [Blocks.cylinder_mesh(Vector3(0.036, 0.003, 0.036), brass)]
		"button":
			shapes = [Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.014, 0.004), Vector2(0.01, 0.003), Vector2(0, 0.002)]), Blocks.material("#22324e r0.4"))]
		"marble":
			shapes = [Shapes.sphere(Vector3.ONE * 0.026, Blocks.material("#2f7a58 r0.08"))]
		"thimble":
			shapes = [Shapes.lathe(PackedVector2Array([Vector2(0.011, 0), Vector2(0.009, 0.018), Vector2(0.005, 0.024), Vector2(0, 0.025)]), Blocks.material("#8f9294 r0.35 m0.9"))]
		"ring":
			shapes = [_loop(0.011, 0.0016, Vector3.ZERO, "#b8953f r0.25 m1")]
		"watch":
			shapes = [Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.024, 0.002), Vector2(0.027, 0.007), Vector2(0.023, 0.011), Vector2(0, 0.012)]), Blocks.material(brass)),
				Shapes.lathe(PackedVector2Array([Vector2(0.021, 0.0118), Vector2(0.02, 0.0128), Vector2(0, 0.0128)]), Blocks.material("#cfc6a8 r0.5")), _loop(0.006, 0.0015, Vector3(0, 0.006, -0.033), brass),
				Shapes.tube(PackedVector3Array([Vector3(0, 0.0134, 0), Vector3(0.007, 0.0134, 0.006)]), 0.0007, Blocks.material("#111111")), Shapes.tube(PackedVector3Array([Vector3(0, 0.0134, 0), Vector3(0.014, 0.0134, 0.0075)]), 0.0005, Blocks.material("#111111"))]
		"key":
			shapes = [_loop(0.011, 0.0025, Vector3(0, 0.003, -0.03), "#5a3b26 r0.7 m0.5"), Shapes.tube(PackedVector3Array([Vector3(0, 0.003, -0.019), Vector3(0, 0.003, 0.035)]), 0.0028, Blocks.material("#5a3b26 r0.7 m0.5")),
				Shapes.tube(PackedVector3Array([Vector3(0, 0.003, 0.03), Vector3(0.013, 0.003, 0.03)]), 0.0032, Blocks.material("#5a3b26 r0.7 m0.5"))]
		_:
			shapes = [_loop(0.021, 0.0014, Vector3(-0.026, 0.002, 0), brass), _loop(0.021, 0.0014, Vector3(0.026, 0.002, 0), brass),
				Shapes.tube(PackedVector3Array([Vector3(-0.006, 0.002, 0), Vector3(0, 0.002, -0.004), Vector3(0.006, 0.002, 0)]), 0.0014, Blocks.material(brass)),
				Shapes.tube(PackedVector3Array([Vector3(-0.047, 0.002, 0), Vector3(-0.05, -0.004, -0.08)]), 0.0012, Blocks.material(brass)), Shapes.tube(PackedVector3Array([Vector3(0.047, 0.002, 0), Vector3(0.05, -0.004, -0.08)]), 0.0012, Blocks.material(brass))]
	for shape: Mesh in shapes:
		var node := MeshInstance3D.new()
		node.mesh = shape
		held.add_child(node)
	return held


static func _loop(radius: float, thick: float, at: Vector3, paint: String) -> Mesh:
	var path := PackedVector3Array()
	for i: int in 21:
		path.append(at + Vector3(cos(i * TAU / 20.0), 0, sin(i * TAU / 20.0)) * radius)
	return Shapes.tube(path, thick, Blocks.material(paint), 6)


func capture() -> Dictionary:
	return {"open": is_open, "taken": taken}


func restore(state: Dictionary) -> void:
	is_open = bool(state.get("open", false))
	taken = (state.get("taken", []) as Array).duplicate()
	_show()
