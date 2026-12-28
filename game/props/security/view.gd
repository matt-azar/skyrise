class_name SecurityView
extends MeshInstance3D
## One camera's picture on a glass, which can turn and zoom. The origin is the
## middle of the glass, facing +Z. For an interface, use its `picture`.

var size := Vector2(0.84, 0.525)
var picture := SecurityPicture.new()

var _sheet: SubViewport


func _ready() -> void:
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(960, 600)
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_sheet)
	add_child(_sheet)
	picture.size = Vector2(_sheet.size)
	picture.host = self
	_sheet.add_child(picture)
	var quad := QuadMesh.new()
	quad.size = size
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = _sheet.get_texture()
	glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	quad.material = glass
	mesh = quad


func show_camera(index: int) -> void:
	picture.show_camera(index)
	_sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## Degrees to the right and down.
func look(degrees: Vector2) -> void:
	picture.look(degrees)


## Stops drawing until the next camera.
func rest() -> void:
	picture.rest()
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
