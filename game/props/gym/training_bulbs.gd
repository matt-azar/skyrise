class_name GymBulbs
extends MeshInstance3D
## A display made of small bulbs, as on every machine here that counts. It costs
## one quad to draw and nothing at all while what it shows stays the same.

const AMBER := Color("ffb23a")
const RED := Color("ff5a2c")
const GREEN := Color("7be08a")
const SKY := Color("7fc4f0")
const DIM := Color("5a3a12")

static var _look: Shader

var dots: Image
var _texture: ImageTexture
var _shown := ""


## `grid` is how many bulbs across and down, and `wide` how many meters across.
func _init(grid: Vector2i, wide: float) -> void:
	dots = Image.create_empty(grid.x, grid.y, false, Image.FORMAT_RGB8)
	_texture = ImageTexture.create_from_image(dots)
	if _look == null:
		_look = load("res://game/props/gym/training_bulbs.gdshader") as Shader
	var skin := ShaderMaterial.new()
	skin.shader = _look
	skin.set_shader_parameter(&"dots", _texture)
	skin.set_shader_parameter(&"grid", Vector2(grid))
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, wide * grid.y / grid.x)
	quad.material = skin
	mesh = quad
	gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Centered lines of words, one under the other. Does nothing if they are up already.
func say(lines: Array, color := AMBER, top := 1) -> void:
	var key := "%s %s %d" % [lines, color, top]
	if key == _shown:
		return
	clear()
	for i: int in lines.size():
		write(String(lines[i]), top + i * 8, color)
	show_now()
	_shown = key


func write(line: String, row: int, color := AMBER, align := 0.5) -> void:
	var left := roundi((dots.get_width() - PixelFont.width(line)) * align)
	PixelFont.stamp(dots, line, Vector2i(left, row), color)


func dot(at: Vector2i, color: Color) -> void:
	if Rect2i(Vector2i.ZERO, dots.get_size()).has_point(at):
		dots.set_pixelv(at, color)


func clear() -> void:
	dots.fill(Color.BLACK)
	_shown = ""


func show_now() -> void:
	_texture.update(dots)


## The words on it, for tests and for not drawing twice.
func shown() -> String:
	return _shown
