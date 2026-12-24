class_name CathedralGlass
extends Prop
## A pane of stained glass, a flat sheet in the middle of a wall. The stone around it
## hides its corners. The picture is art/pictures/cathedral_glass/<picture>.jpg, and
## plain colored lozenges stand in for one that isn't painted yet.
##
## The origin is the middle of its lower edge.

const FOLDER := "res://art/pictures/cathedral_glass/"

@export var picture := ""
@export var width := 1.9
@export var height := 3.0
## How brightly the dusk outside shows through it.
@export var glow := 1.0

var pane: MeshInstance3D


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
