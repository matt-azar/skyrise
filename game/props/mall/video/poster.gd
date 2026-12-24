extends "res://game/props/mall/video/shop.gd"
## Framed pictures in a row, from one of the sheets in art/mall/. The origin is
## under the middle of the row, and the pictures hang against the wall behind.

@export var sheet := "video_posters"
@export var columns := 5
@export var rows := 2
@export var pictures: Array = [0]
@export var width := 0.6
## From the middle of one picture to the next, sideways and down.
@export var step: Array = [0.7, 1.0]
@export var across := 99
@export var frame := "#1d1f24 r0.4"
@export var glow := 0.14


func _ready() -> void:
	var list := []
	var rims := []
	var size := Vector2(width, width * 1.5)
	for i: int in pictures.size():
		var in_row := mini(across, pictures.size())
		var at := Vector3((i % across - (in_row - 1) / 2.0) * float(step[0]), -(i / across) * float(step[1]), 0.022)
		list.append([Art.cell(int(pictures[i]), columns, rows), size, Transform3D(Basis.IDENTITY, at)])
		rims.append([Vector3(size.x + 0.05, size.y + 0.05, 0.02), at - Vector3(0, 0, 0.012), frame])
	boxes(rims)
	part(cards(list, paper(sheet, glow, 0.3)), Vector3.ZERO)
