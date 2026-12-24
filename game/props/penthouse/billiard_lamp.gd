extends Prop
## Three brass shades over the table, on one pull cord.

const SHADES := 1.98 # The height of their lower edges.

var _light: OmniLight3D
var _bulbs: Array[MeshInstance3D] = []
var _cord: Node3D


func _ready() -> void:
	remember()
	for x: float in [-0.68, 0.0, 0.68]:
		_bulbs.append(ball(0.055, Vector3(x, SHADES + 0.09, 0), "lamp_glow"))
	_light = lamp(Vector3(0, SHADES - 0.06, 0), Color("ffc88a"), 1.7, 4.6)
	_cord = pivot(Vector3(1.02, SHADES + 0.24, 0))
	cylinder(0.0025, 0.34, Vector3(0, -0.17, 0), "pent_brass", _cord)
	lathe([Vector2(0, 0), Vector2(0.012, 0.008), Vector2(0.007, 0.04), Vector2(0, 0.045)], Vector3(0, -0.38, 0), "pent_brass", _cord)
	handle("Pull the cord", Vector3(0.12, 0.34, 0.12), Vector3(0, -0.26, 0), func(_player: Player) -> void:
		sound("click", _cord.position, -8.0, 0.8)
		var tween := create_tween()
		tween.tween_property(_cord, "position:y", SHADES + 0.19, 0.08)
		tween.tween_property(_cord, "position:y", SHADES + 0.24, 0.2)
		_shine(not _light.visible), _cord)


func capture() -> Variant:
	return _light.visible


func restore(state: Variant) -> void:
	_shine(bool(state))


func _shine(now: bool) -> void:
	_light.visible = now
	for bulb: MeshInstance3D in _bulbs:
		bulb.material_override = null if now else Blocks.material("pent_cream")
