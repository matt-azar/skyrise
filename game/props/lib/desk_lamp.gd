extends LibDeskProp
## A reading lamp with a lapis shade. Only the one last lit by hand gives real light.

const BRASS := "#b8924a r0.35 m0.55"
const OFF := "#1d2c50 r0.25"

static var _worked: Node

var on := true

var _glass: MeshInstance3D
var _bulb: MeshInstance3D
var _light: OmniLight3D
var _chain: Node3D


func _ready() -> void:
	remember()
	_glass = part(_shade("#3f66c4 r0.2 g0.9"), Vector3(0, 0.36, 0.07))
	part(Ironwork.join([[Ironwork.spun([Vector2(0.1145, -0.001), Vector2(0.1195, -0.001), Vector2(0.1195, 0.0045), Vector2(0.1165, 0.0055)] as Array[Vector2], BRASS, 28), Vector3.ZERO],
			[Ironwork.spun([Vector2(0.023, 0.0925), Vector2(0.021, 0.0965), Vector2(0.008, 0.0985), Vector2(0.0055, 0.103), Vector2(0.0085, 0.109), Vector2(0.006, 0.115), Vector2(0, 0.118)] as Array[Vector2], BRASS, 16), Vector3.ZERO]]), Vector3(0, 0.36, 0.07))
	_bulb = part(Shapes.sphere(Vector3(0.05, 0.07, 0.05), Blocks.material("#ffd9a0 g2.6"), 12), Vector3(0, 0.385, 0.07))
	_chain = pivot(Vector3(0.05, 0.38, 0.09))
	part(Ironwork.join([[Ironwork.rod(Vector3(0, -0.09, 0), Vector3.ZERO, 0.0012, "#b8924a r0.35 m0.55", 5), Vector3.ZERO], [Shapes.sphere(Vector3.ONE * 0.011, Blocks.material("#b8924a r0.35 m0.55"), 8), Vector3(0, -0.095, 0)]]), Vector3.ZERO, _chain)
	handle("Pull the chain", Vector3(0.26, 0.42, 0.26), Vector3(0, 0.24, 0.04), func(_player: Player) -> void:
		create_tween().tween_property(_chain, "position:y", 0.38, 0.18).from(0.362)
		sound("click", Vector3(0, 0.36, 0), -10.0, 1.3)
		show_as(not on, true))
	show_as(on)


static func _shade(material: String) -> Mesh:
	return Shapes.lathe(PackedVector2Array([Vector2(0.115, 0.0), Vector2(0.118, 0.0), Vector2(0.112, 0.03), Vector2(0.085, 0.065), Vector2(0.045, 0.088), Vector2(0.02, 0.094), Vector2(0.0, 0.094)]), Blocks.material(material), 28)


func show_as(now: bool, by_hand := false) -> void:
	on = now
	_glass.mesh = _shade("#3f66c4 r0.2 g0.9" if on else OFF)
	_bulb.visible = on
	if by_hand and on:
		if is_instance_valid(_worked) and _worked != self:
			_worked.call(&"dim")
		_worked = self
		if _light == null:
			_light = lamp(Vector3(0, 0.33, 0.07), Color("ffcf94"), 0.9, 2.6)
	if _light != null:
		_light.visible = on and _worked == self


func dim() -> void:
	if _light != null:
		_light.visible = false


func _exit_tree() -> void:
	if _worked == self:
		_worked = null


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	show_as(bool(state))
