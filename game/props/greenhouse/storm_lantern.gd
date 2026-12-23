extends Prop
## An old wooden lantern that can be lit and put out.

@export var lit := false

var _flame: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	# The model's own glass is opaque.
	for node: Node in Ironwork.model_in(self).find_children("*", "MeshInstance3D", true, false):
		var pane := node as MeshInstance3D
		for i: int in pane.mesh.get_surface_count():
			if pane.mesh.surface_get_material(i).resource_name.contains("glass"):
				pane.set_surface_override_material(i, Blocks.material("glass"))
	cylinder(0.022, 0.07, Vector3(0, 0.075, 0), "#efe6cc r0.6")
	_flame = pivot(Vector3(0, 0.135, 0))
	part(Shapes.sphere(Vector3(0.02, 0.05, 0.02), Blocks.material("#ffc36a g6"), 10), Vector3.ZERO, _flame)
	lamp(Vector3(0, 0.02, 0), Color("ffc98a"), 0.7, 3.2, _flame)
	_handle = handle("", Vector3(0.26, 0.5, 0.26), Vector3(0, 0.26, 0), func(_player: Player) -> void:
		_set_lit(not lit)
		sound("greenhouse_match" if lit else "greenhouse_blow_out", _flame.position, -8.0))
	_set_lit(lit)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_set_lit(bool(state))


func _set_lit(now: bool) -> void:
	lit = now
	_flame.visible = lit
	_handle.prompt = "Blow out the lantern" if lit else "Light the lantern"
