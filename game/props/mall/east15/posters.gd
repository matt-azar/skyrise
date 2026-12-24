extends Prop
## Framed posters from a sheet of six, side by side.

const Kit := preload("res://game/props/mall/east15/kit.gd")

## Where each sheet is dark, for the frames.
const DARK: Dictionary[String, Vector2] = {"posters_toys": Vector2(191, 237), "posters_candy": Vector2(615, 135)}

@export var sheet := "posters_toys"
## Which ones, such as "0,3,5".
@export var picks := "0"
@export var tall := 0.9
@export var gap := 0.18
## Puts them one under another.
@export var stacked := false


func _ready() -> void:
	Kit.gather(self)
	var kit := Kit.new()
	var each := picks.split(",")
	var size := Vector3(tall * 0.666, tall, 0.02)
	for i: int in each.size():
		var pick := int(each[i])
		var off := i - (each.size() - 1) / 2.0
		var place := Kit.at(0, -off * (size.y + gap), 0.016) if stacked else Kit.at(off * (size.x + gap), 0, 0.016)
		var corner := Vector2(pick % 3 * 341, pick / 3 * 512) / 1024.0
		kit.picture(size, place, Rect2(corner, Vector2(341, 512) / 1024.0), corner + Vector2(0.004, 0.004))
		kit.picture(size + Vector3(0.05, 0.05, -0.005), Kit.at(place.origin.x, place.origin.y, 0.008), Rect2(), DARK[sheet] / 1024.0)
	part(kit.art_mesh(sheet), Vector3.ZERO)
