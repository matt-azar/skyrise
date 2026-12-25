class_name CathedralRoofLantern
extends Prop
## A horn lantern that can be lit and put out. Its glow is baked on the floor, so only `real` ones
## light anything by themselves. The origin is the ring it hangs by.

@export var lit := true
@export var real := false

var _flame: Node3D
var _glass: MeshInstance3D
var _lamp: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	var iron := CathedralRoof.IRON
	made.tube([Vector3(0.0, 0, 0), Vector3(0.05, -0.03, 0), Vector3(0.05, -0.09, 0), Vector3(0, -0.1, 0), Vector3(-0.05, -0.09, 0), Vector3(-0.05, -0.03, 0), Vector3(0, 0, 0)], 0.005, iron, 6)
	made.lathe([Vector2(0.085, -0.17), Vector2(0.09, -0.16), Vector2(0.03, -0.1), Vector2(0, -0.095)], Vector3.ZERO, iron, Vector3.ZERO, 14)
	made.lathe([Vector2(0, -0.4), Vector2(0.085, -0.4), Vector2(0.085, -0.375), Vector2(0, -0.37)], Vector3.ZERO, iron, Vector3.ZERO, 14)
	for i: int in 4:
		var a := TAU * (i + 0.5) / 4.0
		made.box(Vector3(0.009, 0.22, 0.009), Vector3(sin(a) * 0.076, -0.27, cos(a) * 0.076), iron)
	made.cylinder(0.018, 0.09, Vector3(0, -0.33, 0), "#e8dcbd r0.55", Vector3.ZERO, 10)
	part(made.build(), Vector3.ZERO)
	_glass = part(Shapes.lathe(PackedVector2Array([Vector2(0.07, -0.375), Vector2(0.073, -0.3), Vector2(0.07, -0.17)]), Blocks.material("#e0a55c g0.9 a0.45"), 14), Vector3.ZERO)
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame = MobyCraft.flame(self, Vector3(0, -0.285, 0), 1.1)
	if real:
		_lamp = lamp(Vector3(0, -0.3, 0), Color("ffb56b"), 1.5, 6.5)
	_handle = handle("", Vector3(0.24, 0.44, 0.24), Vector3(0, -0.22, 0), func(_player: Player) -> void:
		sound("cathedral_roof_match" if not lit else "cathedral_roof_puff", Vector3(0, -0.3, 0), -9.0)
		_show(not lit))
	_show(lit)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_show(bool(state))


func _show(now: bool) -> void:
	lit = now
	_flame.visible = lit
	_glass.visible = lit
	if _lamp != null:
		_lamp.visible = lit
	_handle.prompt = "Put out the lantern" if lit else "Light the lantern"
