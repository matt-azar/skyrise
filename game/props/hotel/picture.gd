extends Prop
## A framed picture by nobody in particular. `picture` picks one of those drawn in
## HotelPicture. Copies of a picture share one texture.
##
## Number 6 is the hotel at night with one lit window. It is always on the storey
## the player is on, and moves when nobody is looking.

@export var picture := 0
## Hung the other way around.
@export var flip := false

const HOTEL := 6

## The picture's texture belongs to the first copy that needs it.
static var _sheets: Dictionary[int, SubViewport] = {}


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.8, 0.6)
	var paint := StandardMaterial3D.new()
	paint.roughness = 0.55
	paint.emission_enabled = true
	paint.emission_energy_multiplier = 0.1
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.albedo_texture = _sheet().get_texture()
	paint.emission_texture = paint.albedo_texture
	if flip:
		paint.uv1_scale.x = -1.0
		paint.uv1_offset.x = 1.0
	quad.material = paint
	part(quad, Vector3(0, 0, 0.0395))
	if picture == HOTEL:
		HotelBehindBack.whenever(self, 3.0, Vector3(0, 0, 0.05), _move_window)
		FloorManager.when_complete(_move_window)


func _sheet() -> SubViewport:
	if not is_instance_valid(_sheets.get(picture)):
		var sheet := SubViewport.new()
		sheet.size = HotelPicture.SIZE
		sheet.disable_3d = true
		sheet.msaa_2d = Viewport.MSAA_2X
		sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
		var drawing := HotelPicture.new()
		drawing.number = picture
		drawing.size = HotelPicture.SIZE
		sheet.add_child(drawing)
		add_child(sheet)
		_sheets[picture] = sheet
	return _sheets[picture]


func _move_window() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var home := global_position.y - fposmod(global_position.y, 4.0)
	var floors := FloorManager.containing(self)
	if floors != null:
		home = Building.elevation(floors.base)
	var drawing := _sheets[HOTEL].get_child(0) as HotelPicture
	var storey := clampi(floori((player.global_position.y - home + 0.5) / 4.0), 0, 3)
	if storey != drawing.lit:
		drawing.lit = storey
		drawing.queue_redraw()
		_sheets[HOTEL].render_target_update_mode = SubViewport.UPDATE_ONCE
