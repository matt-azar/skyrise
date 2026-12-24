extends Prop
## A picture in a frame, facing +Z, with its middle at the prop's origin.

const Stock := preload("res://game/props/mall/west15/stock.gd")

@export var picture := "spring"
@export var wide := 0.8
@export var high := 1.2
@export var frame := "#1d1f24 r0.4"
## A lit box instead of paper.
@export var glow := 0.0


func _ready() -> void:
	var size := Vector2(wide, high)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = Stock.picture(picture, glow)
	part(quad, Vector3(0, 0, 0.025))
	if frame.is_empty():
		return
	box(Vector3(size.x + 0.07, size.y + 0.07, 0.022), Vector3(0, 0, 0.011), frame)
