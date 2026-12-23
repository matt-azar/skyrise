extends Prop
## A projection screen, 1.8 m wide. A projector finds it by its group and calls
## `throw`. Its cloth hangs in the plane z = 0 and faces +Z.

const GROUP := &"office80_projector_screen"
const CLOTH := Vector2(1.8, 1.27)
const MIDDLE := Vector3(0, 1.545, 0.002)

var _cloth: ShaderMaterial
var _bounce: OmniLight3D


func _ready() -> void:
	add_to_group(GROUP)
	_cloth = ShaderMaterial.new()
	_cloth.shader = load("res://game/props/office80/slide_screen.gdshader")
	var sheet := QuadMesh.new()
	sheet.size = CLOTH
	sheet.material = _cloth
	part(sheet, MIDDLE).name = "Cloth"
	_bounce = lamp(MIDDLE + Vector3(0, -0.1, 0.75), Color.WHITE, 0.0, 4.5)


## The middle of the cloth in the world.
func middle() -> Vector3:
	return to_global(MIDDLE)


## Shows a picture `size` meters wide and high. `level` is how bright, `shutter`
## 0 while a slide changes, `blur` 0 when sharp.
func throw(picture: Texture2D, size: Vector2, level: float, shutter: float, blur: float, drop: float, tone: Color) -> void:
	_cloth.set_shader_parameter(&"slide", picture)
	_cloth.set_shader_parameter(&"loaded", picture != null)
	_cloth.set_shader_parameter(&"throw", size / CLOTH)
	_cloth.set_shader_parameter(&"light", level)
	_cloth.set_shader_parameter(&"shutter", shutter)
	_cloth.set_shader_parameter(&"blur", blur)
	_cloth.set_shader_parameter(&"shift", Vector2(0, drop))
	_bounce.light_color = tone
	_bounce.light_energy = 0.9 * level * (0.15 + 0.85 * shutter)


func dark() -> void:
	throw(null, CLOTH, 0.0, 0.0, 0.0, 0.0, Color.WHITE)
