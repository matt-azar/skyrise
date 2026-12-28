class_name SecurityTrainingScreen
extends Prop
## The classroom's screen. The slide projector and the examination take turns
## with it: whoever shows something last has it. It draws only when it changes.

## Somebody else has the screen now, or nobody.
signal taken(by: Object)

const GROUP := &"security_training_screen"
const PIXELS := Vector2i(1024, 640)
const SIZE := Vector2(2.6, 1.625)
const MIDDLE := Vector3(0, 1.98, 0.045)

var user: Object

var _view: SubViewport
var _photo: ColorRect
var _page: Control
var _paint := Callable()
var _picture := ShaderMaterial.new()
var _glass: MeshInstance3D


static func of(node: Node) -> SecurityTrainingScreen:
	return node.get_tree().get_first_node_in_group(GROUP) as SecurityTrainingScreen


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = PIXELS
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_view)
	add_child(_view)
	var back := ColorRect.new()
	back.color = Color("10201c")
	back.size = PIXELS
	_view.add_child(back)
	_picture.shader = load("res://game/props/security/training/photo.gdshader") as Shader
	_photo = ColorRect.new()
	_photo.material = _picture
	_view.add_child(_photo)
	_page = Control.new()
	_page.size = PIXELS
	_page.draw.connect(func() -> void:
		if _paint.is_valid():
			_paint.call(_page))
	_view.add_child(_page)
	var quad := QuadMesh.new()
	quad.size = SIZE
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_texture = _view.get_texture()
	light.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	quad.material = light
	_glass = part(quad, MIDDLE)
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.hide()


## Shows a page that `paint` draws on the canvas it is given.
func show_page(by: Object, paint: Callable) -> void:
	_take(by)
	_photo.hide()
	_paint = paint
	refresh()


## Shows a still inside `area`, with a page drawn over it. `values` are the
## uniforms of photo.gdshader.
func show_photo(by: Object, still: Texture2D, area: Rect2, values: Dictionary, paint: Callable) -> void:
	_take(by)
	_photo.show()
	_photo.position = area.position
	_photo.size = area.size
	_picture.set_shader_parameter(&"still", still)
	adjust(values)
	_paint = paint
	refresh()


## Changes how the still looks, and nothing else.
func adjust(values: Dictionary) -> void:
	for key: StringName in values:
		_picture.set_shader_parameter(key, values[key])
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func refresh() -> void:
	_page.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Lets go of the screen, if it was theirs.
func leave(by: Object) -> void:
	if user == by:
		_take(null)
		_glass.hide()
		_paint = Callable()
		_picture.set_shader_parameter(&"still", null)


func _take(by: Object) -> void:
	if user != by:
		user = by
		taken.emit(by)
	_glass.visible = by != null
