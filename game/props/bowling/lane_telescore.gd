class_name BowlingTelescore
extends Prop
## The glowing score sheet that hangs over a lane. It shows whatever the lane
## with the same number tells it, and nobody is ever seen writing on it.

const GROUP := &"bowling_telescores"
const WIDE := 1.6
const TALL := 0.52
const LOW := 2.42 # The bottom of the paper.

@export var number := 1
@export var ceiling := 7.4

var sheet: BowlingSheet

var _paper: SubViewport
var _glass: MeshInstance3D
var _glow: StandardMaterial3D
var _drawing := 0


func _ready() -> void:
	add_to_group(GROUP)
	var middle := Vector3(0, LOW + TALL / 2.0, 0)
	for x: float in [-0.72, 0.72]:
		cylinder(0.009, ceiling - LOW - TALL - 0.07, Vector3(x, (ceiling + LOW + TALL + 0.07) / 2.0, -0.03), "#b08a3c r0.28 m1")
		cylinder(0.035, 0.02, Vector3(x, ceiling - 0.01, -0.03), "#b08a3c r0.28 m1")
	_paper = SubViewport.new()
	_paper.size = Vector2i(BowlingSheet.SIZE)
	_paper.disable_3d = true
	_paper.gui_disable_input = true
	_paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_paper)
	sheet = BowlingSheet.new()
	sheet.lane_number = number
	_paper.add_child(sheet)
	sheet.wrote.connect(func() -> void:
		sound("bowling_pencil_%d" % randi_range(0, 3), middle, -5.0, randf_range(0.92, 1.1)))
	sheet.finished.connect(_keep)
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, TALL)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.92, 0.87, 0.78)
	glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = glow
	_glass = part(quad, middle + Vector3(0, 0, 0.032))
	_glass.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_glow = glow
	_keep()
	FloorManager.when_complete(_connect)


func _connect() -> void:
	for lane: Node in get_tree().get_nodes_in_group(BowlingLane.GROUP):
		if (lane as BowlingLane).number == number:
			(lane as BowlingLane).meet_sheet(self)
			return


func middle_of_sheet() -> Vector3:
	return to_global(Vector3(0, LOW + TALL / 2.0, 0))


func show_state(state: Dictionary, slowly: bool) -> void:
	sheet.show_state(state, slowly)
	if slowly:
		_drawing += 1
		_glow.albedo_texture = _paper.get_texture()
		_paper.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		_keep()


## Draws the sheet once and keeps the picture with smaller copies of itself, so
## that thin lines stay clean from across the hall.
func _keep() -> void:
	_drawing += 1
	var drawing := _drawing
	_paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	if DisplayServer.get_name() == "headless":
		return
	for i: int in 2:
		await RenderingServer.frame_post_draw
	if drawing != _drawing or not is_inside_tree():
		return
	var picture := _paper.get_texture().get_image()
	picture.generate_mipmaps()
	_glow.albedo_texture = ImageTexture.create_from_image(picture)


## Dark, as over a lane that is closed.
func switch_off() -> void:
	(_glass.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(0.09, 0.085, 0.075)
