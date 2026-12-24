class_name DecorLoupe
extends Node3D
## Lengths of film on a small light table, and a loupe to slide over them. The
## glass shows the film under it, larger. The table faces +z.

const TABLE := Vector2(0.24, 0.192)
const GLASS := 0.042
const POWER := 1.9

## The middle of the loupe, on the table.
var spot := Vector2(-0.074, 0.062)

var _loupe: Node3D
var _lens: ShaderMaterial


func build(prop: Prop) -> void:
	var still := prop.pivot(Vector3.ZERO, self)
	prop.rounded(Vector3(TABLE.x + 0.05, TABLE.y + 0.05, 0.05), 0.008, Vector3(0, 0, -0.027), "walnut", still)
	prop.box(Vector3(TABLE.x + 0.012, TABLE.y + 0.012, 0.006), Vector3(0, 0, -0.002), "brass", still)
	DecorParts.merge(still)
	prop.part(DecorParts.pictures([{"at": Vector3(0, 0, 0.002), "size": TABLE}] as Array[Dictionary], DecorParts.paper("strip", 0.95)), Vector3.ZERO, self)
	_loupe = prop.pivot(Vector3.ZERO, self)
	var rim := prop.pivot(Vector3.ZERO, _loupe)
	var ring := PackedVector2Array([Vector2(GLASS + 0.001, 0.004), Vector2(GLASS + 0.007, 0.004), Vector2(GLASS + 0.007, 0.012), Vector2(GLASS + 0.004, 0.016),
			Vector2(GLASS + 0.004, 0.026), Vector2(GLASS + 0.007, 0.03), Vector2(GLASS + 0.005, 0.034), Vector2(GLASS - 0.001, 0.034), Vector2(GLASS - 0.001, 0.028)])
	prop.part(Shapes.lathe(ring, Blocks.material("brass"), 56), Vector3.ZERO, rim).rotation.x = PI / 2.0
	var grip := prop.cylinder(0.007, 0.075, Vector3(GLASS + 0.028, -GLASS - 0.028, 0.018), "#17100d r0.3", rim)
	grip.rotation.z = PI / 4.0
	DecorParts.merge(rim)
	_lens = ShaderMaterial.new()
	_lens.shader = load("res://game/theater/decor_loupe.gdshader") as Shader
	_lens.set_shader_parameter(&"sheet", DecorParts.sheet("strip"))
	_lens.set_shader_parameter(&"across", Vector2.ONE * GLASS * 2.0 / TABLE)
	_lens.set_shader_parameter(&"power", POWER)
	var glass := prop.part(ManagerParts.disc(GLASS, _lens), Vector3(0, 0, 0.029), _loupe)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slide(Vector2.ZERO)


## Moves the loupe over the table, as far as its edges.
func slide(by: Vector2) -> void:
	spot = (spot + by).clamp(-TABLE / 2.0, TABLE / 2.0)
	_loupe.position = Vector3(spot.x, spot.y, 0)
	_lens.set_shader_parameter(&"middle", seen())


## The middle of the glass as a place on the sheet, from 0 to 1.
func seen() -> Vector2:
	return Vector2(spot.x, -spot.y) / TABLE + Vector2(0.5, 0.5)


## Which of the twelve frames is under the glass, from 1. They run down each length.
func frame() -> int:
	var at := seen()
	return clampi(int((at.x * 1200.0 - 37.0) / 375.0), 0, 2) * 4 + clampi(int((at.y * 960.0 - 36.0) / 222.0), 0, 3) + 1
