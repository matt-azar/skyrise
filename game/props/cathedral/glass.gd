class_name CathedralGlass
extends Prop
## A pane of stained glass, a flat sheet in the middle of a wall. The stone around it
## hides its corners. The picture is art/pictures/cathedral_glass/<picture>.jpg, painted
## by tools/cathedral/glass_windows.py, and plain colored lozenges stand in for one that
## isn't painted yet.
##
## The origin is the middle of its lower edge. One window, `PLAYERS`, is plain until the
## player makes a window for it at the light table in the glass loft.

const FOLDER := "res://art/pictures/cathedral_glass/"
const GROUP := &"cathedral_glass"
const PLAYERS := "gallery_6" ## Straight across from the elevator on 77.
const SILL := 0.97 ## How high a gallery window's origin is.

@export var picture := ""
@export var width := 1.9
@export var height := 3.0
## How brightly the dusk outside shows through it.
@export var glow := 1.0

var pane: MeshInstance3D
var is_players := false ## True once the player's own window is in.

var _pool: MeshInstance3D


func _ready() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/cathedral/glass.gdshader")
	paint.set_shader_parameter(&"size", Vector2(width, height))
	paint.set_shader_parameter(&"glow", glow)
	var path := FOLDER + picture + ".jpg"
	if ResourceLoader.exists(path):
		paint.set_shader_parameter(&"painting", load(path))
		paint.set_shader_parameter(&"painted", true)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(width, height)
	sheet.material = paint
	pane = part(sheet, Vector3(0, height / 2.0, 0))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if picture == PLAYERS:
		add_to_group(GROUP)


## Puts the player's window in, with its light on the floor. The texture may be null, when nothing can be drawn.
func put_in(texture: Texture2D) -> void:
	is_players = true
	if texture == null:
		return
	(pane.mesh as QuadMesh).material.set(&"shader_parameter/painting", texture)
	(pane.mesh as QuadMesh).material.set(&"shader_parameter/painted", true)
	if _pool == null:
		var corners: Array[Vector3] = [Vector3(-0.83, 0, 0.8), Vector3(0.83, 0, 0.8), Vector3(1.0, 0, 3.0), Vector3(-0.66, 0, 3.0)]
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		CathedralGlassLight.lay(tool, corners, Rect2(0, 0, 1, 1), 0.3)
		_pool = part(tool.commit(), Vector3(0, 0.012 - SILL, 0))
		_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pool.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_pool.material_override = CathedralGlassLight.paint(texture, 4.0)
