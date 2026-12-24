class_name DeepLantern
extends Prop
## An unlit oil lamp that a match lights. It stays lit for good, or until put out.
## `hung` hangs it from a chain, and otherwise it stands on a short iron post.

@export var lit := false
@export var hung := false

var _flame: MeshInstance3D
var _light: OmniLight3D
var _handle: Interactable
var _at := Vector3(0, 1.32, 0)


func _ready() -> void:
	remember()
	var iron := "#1c1f20 r0.55 m0.6"
	if hung:
		_at = Vector3(0, 1.75, 0)
		cylinder(0.007, 2.0, Vector3(0, 3.15, 0), iron)
	else:
		lathe([Vector2(0, 0), Vector2(0.16, 0), Vector2(0.15, 0.03), Vector2(0.03, 0.08), Vector2(0.022, 1.2), Vector2(0.09, 1.24), Vector2(0.09, 1.26), Vector2(0, 1.26)] as Array[Vector2], Vector3.ZERO, iron)
		Blocks.add_shape(self, "Post", Vector3(0.2, 1.5, 0.2), Vector3(0, 0.75, 0))
	lathe([Vector2(0, -0.06), Vector2(0.075, -0.06), Vector2(0.09, -0.02), Vector2(0.07, 0.03), Vector2(0.03, 0.04)] as Array[Vector2], _at, "#8a7547 r0.36 m0.75")
	lathe([Vector2(0.035, 0.04), Vector2(0.06, 0.1), Vector2(0.05, 0.18), Vector2(0.032, 0.25)] as Array[Vector2], _at, "#fff0d0 r0.1 a0.2")
	lathe([Vector2(0.125, 0.272), Vector2(0.12, 0.28), Vector2(0.05, 0.33), Vector2(0.0, 0.36)] as Array[Vector2], _at, iron)
	_flame = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.05), Vector2(0.02, 0.08), Vector2(0.013, 0.12), Vector2(0, 0.18)]), Blocks.material("#ffb75c r1 g5"), 10), _at)
	_light = lamp(_at + Vector3(0, 0.12, 0), DeepWaters.FLAME, 1.7, 8.5)
	_handle = handle("", Vector3(0.34, 0.6, 0.34), _at + Vector3(0, 0.1, 0), _on_used)
	_show()


func _on_used(_player: Player) -> void:
	if lit:
		sound("deep_puff", _at, -10.0)
	elif not DeepMatches.ready(self):
		return
	lit = not lit
	_show()
	var waters := DeepWaters.of(self)
	waters.note("lamp:" + String(name), lit)
	if lit:
		var count := waters.done.keys().filter(func(id: String) -> bool: return id.begins_with("lamp:") and waters.done[id]).size()
		var all := get_tree().get_nodes_in_group(FloorManager.PERSIST).filter(func(node: Node) -> bool: return node is DeepLantern).size()
		Captions.say(self, "Lamps lit: %d of %d." % [count, all] if count < all else "The last one. Somewhere, somebody ticks a list.", 3.0)


func _show() -> void:
	_flame.visible = lit
	_light.visible = lit
	_handle.prompt = "Put out the lamp" if lit else "Light the lamp"
	DeepWaters.of(self).show_lamp(String(name), _light.global_position, 0.6 if lit else 0.0)


func capture() -> Dictionary:
	return {"lit": lit}


func restore(state: Dictionary) -> void:
	lit = state.lit
	_show()
