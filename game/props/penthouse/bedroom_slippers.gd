extends PenthouseRoom
## Slippers to step into. They wait here, toes out, when nobody has them on.

var _pair: Node3D
var _worn := false
var _handle: Interactable


func _ready() -> void:
	remember()
	_pair = pivot(Vector3.ZERO)
	var velvet := (load("res://art/models/clothes_slippers/clothes_slippers.gltf") as PackedScene).instantiate() as Node3D
	_pair.add_child(velvet)
	Blocks.light_from_probes(velvet)
	for side: float in [-1.0, 1.0]:
		words("AV", 0.02, Vector3(side * 0.068, 0.0665, 0.05 + (0.02 if side > 0 else 0.0)), Color("d0a850"), "deco", _pair).rotation.x = -PI / 2.0 + 0.3
	_handle = handle("Step into the slippers", Vector3(0.28, 0.14, 0.3), Vector3(0, 0.07, 0), func(_player: Player) -> void:
		_wear(not _worn)
		sound(S + "cloth", Vector3.ZERO, -10.0, 1.2)
		Captions.say(self, "The slippers fit." if _worn else "You put the slippers back."))


func more() -> Variant:
	return _worn


func restore_more(state: Variant) -> void:
	_wear(bool(state))


func _wear(now: bool) -> void:
	_worn = now
	_pair.visible = not now
	_handle.prompt = "Leave the slippers here" if now else "Step into the slippers"
