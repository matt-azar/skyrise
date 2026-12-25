class_name B17Ulysses
extends Prop
## "Who is within that fire, which comes so cleft at top?" The double flame waits in the eighth ditch. It
## comes to the bridge when somebody stands on it, and says its lines while they stay.

const FLAME := preload("res://game/props/finale/inferno/b17_flame.gdshader")
const SAYS: Array[Vector2i] = [Vector2i(100, 102), Vector2i(112, 114), Vector2i(115, 117), Vector2i(118, 120), Vector2i(133, 135), Vector2i(136, 138), Vector2i(139, 142)] # Lines of canto 26.
const HEARS := 6.5 ## Meters.
const TAKES := 5.6 ## Seconds for each.

var said := 0

var _flame: MeshInstance3D
var _material := ShaderMaterial.new()
var _near := 0.0
var _next := 0.0
var _lines: Array = []


func _ready() -> void:
	_lines = FinalePoem.lines("inferno", 26)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0, 0.5, 0)
	_flame = part(quad, Vector3.ZERO)
	_material.shader = FLAME
	_material.set_shader_parameter(&"many", false)
	_flame.material_override = _material
	_flame.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	var who := get_tree().get_first_node_in_group(&"player") as Player
	if who == null:
		return
	var at := to_local(who.global_position)
	var here := Vector2(at.x, at.z).length() < HEARS and at.y > 2.0
	_near = move_toward(_near, 1.0 if here else 0.0, delta * 0.45)
	var come := smoothstep(0.0, 1.0, _near)
	_flame.position = Vector3(lerpf(5.0, 0.0, come), 0, lerpf(-3.0, 0.0, come))
	_flame.scale = Vector3(lerpf(2.0, 3.0, come), lerpf(2.8, 5.0, come), 1)
	_next = maxf(0.0, _next - delta)
	var speaking := _next > 0.6 and here
	_material.set_shader_parameter(&"speaks", 1.0 if speaking else 0.0)
	_material.set_shader_parameter(&"strength", 1.0 + 0.25 * come)
	if here and _near >= 1.0 and _next <= 0.0 and said < SAYS.size():
		var part_ := SAYS[said]
		Captions.say(self, "\n".join(_lines.slice(part_.x - 1, part_.y)), TAKES)
		sound("b17_flame_speaks", Vector3(0, 3.5, 0), -8.0, randf_range(0.94, 1.05))
		said += 1
		_next = TAKES + 0.3
	elif not here and _near <= 0.0:
		said = 0
