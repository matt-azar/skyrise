extends Prop
## A curtain across the doorway of a cabin. The origin is on the floor, in the middle of the doorway.

@export var wide := 1.2
@export var high := 2.06
@export var cloth := "#a84e2a"
@export var closed := false

var _hang: MeshInstance3D
var _use: Interactable
var _across: Interactable


func _ready() -> void:
	remember()
	tube([Vector3(-wide / 2.0, high + 0.012, 0), Vector3(wide / 2.0, high + 0.012, 0)], 0.009, "#b4b9bb r0.3 m0.8")
	for i: int in 2: # Its ends sit in cups on the partition.
		cylinder(0.018, 0.012, Vector3((i * 2 - 1) * (wide / 2.0 - 0.006), high + 0.012, 0), "#b4b9bb r0.3 m0.8").rotation.z = PI / 2.0
	_hang = part(MoonLivingKit.curtain(wide - 0.02, high - 0.03, 12.0, 0.024, MoonLivingKit.drape(cloth)), Vector3(-wide / 2.0 + 0.01, high, 0))
	_use = handle("Draw the curtain", Vector3(0.26, 1.7, 0.1), Vector3(-wide / 2.0 + 0.12, 1.05, 0), func(_player: Player) -> void: _draw(true))
	_across = handle("Open the curtain", Vector3(wide, 1.9, 0.08), Vector3(0, 1.05, 0), func(_player: Player) -> void: _draw(false))
	_draw(closed, true)


func capture() -> Variant:
	return closed


func restore(state: Variant) -> void:
	_draw(bool(state), true)


func _draw(shut: bool, at_once := false) -> void:
	closed = shut
	var to := 1.0 if shut else 0.17
	if at_once:
		_hang.scale.x = to
	else:
		sound("curtain", Vector3(0, high, 0), -8.0)
		create_tween().tween_property(_hang, "scale:x", to, 0.8).set_trans(Tween.TRANS_SINE)
	MoonLivingKit.allow(_use, not shut)
	MoonLivingKit.allow(_across, shut)
