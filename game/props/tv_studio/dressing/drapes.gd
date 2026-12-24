extends Prop
## A long curtain gathered beside a window. It draws across and back. The origin
## is on the floor where it gathers, and it draws toward +X.

const HIGH := 3.36
const GATHERED := 0.34
const DRAWN := 2.95

@export var drawn := false
@export var tint := "#a9512a r0.95"

var _cloth: MeshInstance3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	var front := PackedVector2Array()
	var back := PackedVector2Array()
	for i: int in 97:
		var along := i / 96.0
		var fold := sin(along * TAU * 9.0) * 0.045
		front.append(Vector2(along, fold + 0.007))
		back.append(Vector2(along, fold - 0.007))
	back.reverse()
	front.append_array(back)
	_cloth = part(Shapes.prism(front, HIGH, Blocks.material(tint)), Vector3(0, HIGH / 2.0 + 0.03, 0.06))
	_cloth.rotation.x = PI / 2.0
	var pole := cylinder(0.016, DRAWN + 0.1, Vector3(DRAWN / 2.0, HIGH + 0.06, 0.06), "#b08a45 r0.3 m1")
	pole.rotation.z = PI / 2.0
	for x: float in [-0.05, DRAWN + 0.05]:
		ball(0.032, Vector3(x, HIGH + 0.06, 0.06), "#b08a45 r0.3 m1")
	_handle = handle("", Vector3(1, 2.4, 0.16), Vector3(0.5, 1.2, 0.06), func(_player: Player) -> void:
		drawn = not drawn
		sound("tv_makeup_hanger", Vector3(0.5, HIGH, 0), -8.0, 0.8)
		_settle(false))
	_settle(true)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	drawn = bool(state)
	_settle(true)


func _settle(instant: bool) -> void:
	_handle.prompt = "Open the curtain" if drawn else "Draw the curtain"
	var wide := DRAWN if drawn else GATHERED
	if _tween != null:
		_tween.kill()
	if instant:
		_stretch(wide)
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_stretch, _cloth.scale.x, wide, 1.1)


func _stretch(wide: float) -> void:
	_cloth.scale = Vector3(wide, 1.0 if wide > 1.0 else 1.35, 1.0)
	_handle.scale.x = wide
	_handle.position.x = wide / 2.0
