extends Prop
## Dummy cameras on hooks, to borrow. There is nothing inside them, and they
## work very well.

const PLACES := 6

var there: Array = [true, true, true, false, true, true]

var _shown: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in PLACES:
		var at := Vector3(-0.44 + (i % 3) * 0.44, 1.62 - (i / 3) * 0.44, 0.03)
		var stand := pivot(at)
		stand.add_child(_dummy(false))
		_shown.append(stand)
		_handles.append(handle("", Vector3(0.36, 0.36, 0.24), at + Vector3(0, 0.02, 0.1), _on_hook.bind(i)))
	_show()


static func _dummy(held: bool) -> Node3D:
	var made := Node3D.new()
	var parts: Array[MeshInstance3D] = []
	var body := MeshInstance3D.new()
	body.mesh = Blocks.rounded_mesh(Vector3(0.12, 0.11, 0.24), 0.01, "#b9b198 r0.5")
	body.position = Vector3(0, 0.055, 0.14)
	var barrel := MeshInstance3D.new()
	barrel.mesh = Blocks.cylinder_mesh(Vector3(0.07, 0.05, 0.07), "#15191a r0.35")
	barrel.position = Vector3(0, 0.055, 0.28)
	barrel.rotation.x = PI / 2.0
	var bulb := MeshInstance3D.new()
	bulb.mesh = Shapes.sphere(Vector3.ONE * 0.016, Blocks.material("#ff3a20 r0.3 g1.4"), 10)
	bulb.position = Vector3(0.038, 0.092, 0.262)
	parts.append_array([body, barrel, bulb])
	for one: MeshInstance3D in parts:
		one.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		one.visibility_range_end = 16.0
		made.add_child(one)
	if held:
		for one: MeshInstance3D in parts:
			one.position.z -= 0.14
	return made


func _on_hook(player: Player, which: int) -> void:
	var hands := Hands.of(player)
	if there[which]:
		there[which] = false
		var held := Held.new(&"dummy_camera", "Dummy camera", Vector3(0.14, 0.12, 0.28))
		held.add_child(_dummy(true))
		held.verb = "Look inside"
		held.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.24, -0.26, -0.5))
		held.on_use = func(by: Player) -> void:
			held.data["looked"] = int(held.data.get("looked", 0)) + 1
			Captions.say(by, ["Empty. You stand up a little straighter anyway.", "Still empty.", "A slip of paper: MADE YOU LOOK.  IVY"][mini(int(held.data.looked) - 1, 2)])
		hands.take(held)
	elif Hands.has(self, "dummy_camera"):
		there[which] = true
		hands.discard()
	sound("security_workshop_latch", _shown[which].position, -10.0, 1.2)
	_show()


func _show() -> void:
	for i: int in PLACES:
		_shown[i].visible = there[i]


func _process(_delta: float) -> void:
	var carrying := Hands.has(self, "dummy_camera")
	for i: int in PLACES:
		_handles[i].enabled = there[i] or carrying
		_handles[i].prompt = "Take a dummy camera" if there[i] else "Hang it back"


func capture() -> Array:
	return there.duplicate()


func restore(state: Variant) -> void:
	var was := state as Array
	for i: int in mini(was.size(), PLACES):
		there[i] = bool(was[i])
	_show()
