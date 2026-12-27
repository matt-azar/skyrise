extends Prop
## A lady's evening glove, dropped at the edge of the dance floor.

var taken := false

var _glove: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_glove = part(LullShapes.mesh("Glove"), Vector3.ZERO)
	_handle = handle("Pick up the glove", Vector3(0.36, 0.08, 0.2), Vector3(0, 0.04, 0), func(player: Player) -> void:
		var held := Held.new(&"glove", "Evening glove", Vector3(0.3, 0.03, 0.1))
		Blocks.add_mesh(held, "Glove", LullShapes.mesh("Glove"), Vector3.ZERO)
		held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 1.2, 0)), Vector3(0.18, -0.2, -0.42))
		held.verb = "Look for a name"
		held.on_use = func(by: Player) -> void: Captions.say(by, "There is no name in it.", 4.0)
		Hands.of(player).take(held)
		sound("bowling_bar_cloth", Vector3.ZERO, -16.0)
		_show(true)
		_handle.collision_layer = 0)


func capture() -> Variant:
	return taken


func restore(state: Variant) -> void:
	_show(bool(state))


func _show(gone: bool) -> void:
	taken = gone
	_glove.visible = not gone
	_handle.collision_layer = 0 if gone else Interactable.LAYER
