class_name HauntedLabChart
extends HauntedProp
## A wall chart on two wooden rods. Set `chart` to a picture in
## art/pictures/haunted/ and `words_said` to what is noticed about it.

@export var chart := "lab_griffin"
@export var wide := 0.68
@export var words_said: Array = []

var _next := 0
var _sheet: Node3D


func _ready() -> void:
	var texture := load("res://art/pictures/haunted/%s.jpg" % chart) as Texture2D
	var high := wide * texture.get_height() / texture.get_width()
	_sheet = pivot(Vector3(0, high / 2.0, 0))
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = texture
	paper.roughness = 0.85
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var plane := QuadMesh.new()
	plane.size = Vector2(wide, high)
	part(plane, Vector3(0, -high / 2.0, 0.008), _sheet).material_override = paper
	for y: float in [0.0, -high]:
		var rod := part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, -0.03), Vector2(0.016, -0.02), Vector2(0.018, -0.008), Vector2(0.01, 0), Vector2(0.01, wide), Vector2(0.018, wide + 0.008), Vector2(0.016, wide + 0.02), Vector2(0, wide + 0.03)]), Blocks.material("haunted_wood"), 10), Vector3(wide / 2.0, y, 0.01), _sheet)
		rod.rotation.z = PI / 2.0
		rod.visibility_range_end = 0.0
	tube([Vector3(-wide * 0.4, 0.0, 0), Vector3(0, 0.13, -0.01), Vector3(wide * 0.4, 0.0, 0)] as Array[Vector3], 0.0025, "#8a7450 r0.9", _sheet)
	handle("Study the chart", Vector3(wide, high, 0.06), Vector3(0, 0, 0.03), func(_by: Player) -> void:
		sound("page", Vector3.ZERO, -16.0, 0.8)
		var swing := create_tween()
		swing.tween_property(_sheet, ^"rotation:x", -0.05, 0.25)
		swing.tween_property(_sheet, ^"rotation:x", 0.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		if not words_said.is_empty():
			Captions.say(self, String(words_said[_next]))
			_next = (_next + 1) % words_said.size())
