class_name LullBoothPicture
extends Prop
## A framed photograph from art/textures/jazz_booth or jazz_desk. The origin is the middle
## of its back. Real ones, from the Library of Congress.

@export var picture := ""
@export var folder := "jazz_booth"
@export var width := 0.5


func _ready() -> void:
	var texture := load("res://art/textures/%s/%s.jpg" % [folder, picture]) as Texture2D
	var shape := Vector2(width, width * texture.get_height() / texture.get_width())
	const EDGE := 0.045
	for side: float in [-1.0, 1.0]:
		box(Vector3(shape.x + EDGE * 2.0 + 0.024, 0.014, 0.022), Vector3(0, side * (shape.y / 2.0 + EDGE + 0.005), 0.011), "#0e0d10 r0.2")
		box(Vector3(0.014, shape.y + EDGE * 2.0, 0.022), Vector3(side * (shape.x / 2.0 + EDGE + 0.005), 0, 0.011), "#0e0d10 r0.2")
	box(Vector3(shape.x + EDGE * 2.0, shape.y + EDGE * 2.0, 0.01), Vector3(0, 0, 0.005), "#e6dabd r0.9")
	var face := StandardMaterial3D.new()
	face.albedo_texture = texture
	face.roughness = 0.25
	var quad := QuadMesh.new()
	quad.size = shape
	quad.material = face
	part(quad, Vector3(0, 0, 0.0108))
