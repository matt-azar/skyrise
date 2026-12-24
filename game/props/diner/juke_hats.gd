class_name DinerJukeHats
extends Prop
## Coats and hats that nobody came back for. Borrow a hat, and mind your manners in it.

const HATS: Array[String] = ["fedora", "sailor", "cowboy"]
const TITLES: Array[String] = ["Gray fedora", "Sailor's cap", "Straw cowboy hat"]
const ARMS: Array[int] = [0, 2, 3]

var gone: Array[int] = []
var _hung: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 3:
		var angle := TAU * ARMS[i] / 6.0
		var high := 1.62 if ARMS[i] % 2 == 0 else 1.44
		var hook := pivot(Vector3(cos(angle) * 0.205, high + 0.035, sin(angle) * 0.205))
		hook.rotation = Vector3(0, -angle + PI / 2.0, 0)
		part(_hat(i), Vector3(0, -0.045, 0), hook)
		hook.rotation.x = 0.0
		_hung.append(hook)
		_handles.append(handle("Borrow the hat", Vector3(0.3, 0.2, 0.3), hook.position, _on_used.bind(i)))
	var coat := BowlingAssembly.new() # Somebody's letter jacket
	coat.rounded(Vector3(0.36, 0.52, 0.09), 0.04, Vector3(0, -0.31, 0.0), "#7a1f2a r0.95")
	for side: float in [-1.0, 1.0]:
		coat.rounded(Vector3(0.1, 0.5, 0.1), 0.045, Vector3(side * 0.2, -0.32, 0.01), "#e8dcc0 r0.7", Vector3(0, 0, side * 7))
	coat.rounded(Vector3(0.36, 0.05, 0.095), 0.02, Vector3(0, -0.56, 0.0), "#e8dcc0 r0.95")
	coat.box(Vector3(0.004, 0.46, 0.004), Vector3(0, -0.3, 0.046), "#e8dcc0 r0.9")
	coat.text("C", 0.12, Vector3(-0.09, -0.2, 0.048), "#e8dcc0 r0.95", "sign")
	var hang := pivot(Vector3(cos(TAU * 5.0 / 6.0) * 0.2, 1.46, sin(TAU * 5.0 / 6.0) * 0.2))
	hang.rotation.y = 0.6
	part(coat.build(), Vector3.ZERO, hang)


func capture() -> Variant:
	return gone


func restore(state: Variant) -> void:
	gone.clear()
	for i: Variant in state:
		gone.append(int(i))
	_show()


func _show() -> void:
	for i: int in 3:
		_hung[i].visible = i not in gone
		_handles[i].prompt = "Hang it up" if i in gone else "Borrow the hat"


func _on_used(player: Player, i: int) -> void:
	var hands := Hands.of(player)
	if i in gone:
		if hands.item != null and hands.item.id == StringName("juke_hat:" + HATS[i]):
			hands.discard()
			gone.erase(i)
			sound("click", _hung[i].position, -20.0, 0.7)
			_show()
		return
	gone.append(i)
	var held := Held.new(StringName("juke_hat:" + HATS[i]), TITLES[i], Vector3(0.3, 0.14, 0.3))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.3, 0.1)), Vector3(0.24, -0.33, -0.55))
	held.verb = "Tip it"
	held.on_use = _tip.bind(held)
	var node := MeshInstance3D.new()
	node.mesh = _hat(i)
	held.add_child(node)
	hands.take(held)
	_show()


## Up to the brow, a nod, and back down.
func _tip(_player: Player, held: Held) -> void:
	if held.get_child_count() == 0 or held.has_meta(&"tipping"):
		return
	held.set_meta(&"tipping", true)
	var node := held.get_child(0) as Node3D
	var tween := held.create_tween()
	tween.tween_property(node, ^"position", Vector3(-0.2, 0.5, -0.05), 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(node, ^"rotation:x", 0.5, 0.18)
	tween.tween_property(node, ^"rotation:x", 0.0, 0.2)
	tween.tween_property(node, ^"position", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(held.remove_meta.bind(&"tipping"))


func _hat(i: int) -> ArrayMesh:
	var made := BowlingAssembly.new()
	match i:
		0:
			made.add(Shapes.lathe(PackedVector2Array([Vector2(0.001, 0.006), Vector2(0.09, 0.006), Vector2(0.14, 0.0), Vector2(0.158, 0.012), Vector2(0.15, 0.014), Vector2(0.105, 0.01), Vector2(0.098, 0.03), Vector2(0.088, 0.1), Vector2(0.07, 0.118), Vector2(0.03, 0.106), Vector2(0.001, 0.1)]), null, 28, Vector2(0.88, 1.08)), Vector3.ZERO, "#6e6c6a r0.95")
			made.add(Shapes.lathe(PackedVector2Array([Vector2(0.09, 0.012), Vector2(0.1025, 0.012), Vector2(0.099, 0.034), Vector2(0.09, 0.034)]), null, 28, Vector2(0.88, 1.08)), Vector3.ZERO, "#1f1e20 r0.7")
		1:
			made.lathe([Vector2(0.001, 0.0), Vector2(0.095, 0.0), Vector2(0.122, 0.055), Vector2(0.116, 0.058), Vector2(0.092, 0.022), Vector2(0.088, 0.06), Vector2(0.06, 0.09), Vector2(0.001, 0.1)], Vector3.ZERO, "#f4f2ea r0.95", Vector3.ZERO, 24)
		_:
			made.add(Shapes.lathe(PackedVector2Array([Vector2(0.001, 0.004), Vector2(0.1, 0.004), Vector2(0.17, 0.0), Vector2(0.19, 0.03), Vector2(0.182, 0.033), Vector2(0.165, 0.008), Vector2(0.1, 0.012), Vector2(0.094, 0.04), Vector2(0.08, 0.115), Vector2(0.06, 0.125), Vector2(0.025, 0.105), Vector2(0.001, 0.1)]), null, 28, Vector2(0.84, 1.12)), Vector3.ZERO, "#dcbf7e r0.9")
			made.add(Shapes.lathe(PackedVector2Array([Vector2(0.09, 0.014), Vector2(0.1025, 0.014), Vector2(0.099, 0.03), Vector2(0.09, 0.03)]), null, 28, Vector2(0.84, 1.12)), Vector3.ZERO, "#7a3a18 r0.6")
	return made.build()
