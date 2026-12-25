class_name CathedralGlassPanel
extends Prop
## A flat picture on a stand or wall: old glass with a lamp behind it, or a drawing on paper.

@export var picture := "" ## In art/pictures/cathedral_glass.
@export var at := Vector3(0, 1.4, 0.05)
@export var width := 0.5
@export var height := 0.7
@export var tilt := 0.0 ## Degrees that it leans back.
@export var glow := 1.0
## Which part of the picture: left, top, width and height, from 0 to 1.
@export var cell := Vector4(0, 0, 1, 1)
@export var open := false ## Leaves out the black round an arched light.
@export var round := false


func _ready() -> void:
	var paint := CathedralGlassThings.shining(CathedralGlass.FOLDER + picture + ".jpg", glow, Color.WHITE, Rect2(cell.x, cell.y, cell.z, cell.w))
	paint.set_shader_parameter(&"open", open)
	paint.set_shader_parameter(&"round", round)
	var sheet := part(CathedralGlassThings.quad(Vector2(width, height), paint), at)
	sheet.rotation_degrees.x = -tilt
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
