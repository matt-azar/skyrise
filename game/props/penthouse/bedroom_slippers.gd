extends PenthouseRoom
## Slippers to step into. They wait here, toes out, when nobody has them on.

var _pair: Node3D
var _worn := false
var _handle: Interactable


func _ready() -> void:
	remember()
	_pair = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var shoe := pivot(Vector3(side * 0.065, 0, 0.02 if side > 0 else 0.0), _pair)
		shoe.rotation.y = side * 0.09
		rounded(Vector3(0.088, 0.016, 0.25), 0.008, Vector3(0, 0.008, 0), "leather", shoe)
		rounded(Vector3(0.076, 0.008, 0.235), 0.004, Vector3(0, 0.018, 0), "pent_cream", shoe)
		part(Shapes.sphere(Vector3(0.094, 0.084, 0.16), Blocks.material("pent_velvet")), Vector3(0, 0.022, 0.05), shoe)
		words("AV", 0.024, Vector3(0, 0.066, 0.05), Color("d0a850"), "deco", shoe).rotation.x = -PI / 2.0
		ball(0.012, Vector3(0, 0.06, -0.005), "pent_brass", shoe)
	_handle = handle("Step into the slippers", Vector3(0.28, 0.14, 0.3), Vector3(0, 0.07, 0), func(_player: Player) -> void:
		_wear(not _worn)
		sound(S + "cloth", Vector3.ZERO, -10.0, 1.2)
		Captions.say(self, "Warm already." if _worn else "You leave them as they were, toes out."))


func more() -> Variant:
	return _worn


func restore_more(state: Variant) -> void:
	_wear(bool(state))


func _wear(now: bool) -> void:
	_worn = now
	_pair.visible = not now
	_handle.prompt = "Leave the slippers here" if now else "Step into the slippers"
