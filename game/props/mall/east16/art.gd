extends Prop
## Posters, signs and boxed goods, drawn together. In floor data, `set` them.

const Stock := preload("res://game/props/mall/east16/stock.gd")

@export var sheet := "books_posters"
## Each is [picture, x, y, z, width, height, yaw, tilt, depth, frame color].
@export var pieces: Array = []


func _ready() -> void:
	var stock := Stock.new(sheet)
	var frames: Array[Transform3D] = []
	var colors: Array[Color] = []
	for piece: Array in pieces:
		var turn := Basis.from_euler(Vector3(deg_to_rad(piece[7]), deg_to_rad(piece[6]), 0))
		var at := Vector3(piece[1], piece[2], piece[3])
		var size := Vector3(piece[4], piece[5], piece[8])
		stock.put(piece[0], size, at, turn)
		if not String(piece[9]).is_empty():
			var bar := 0.035
			for side: float in [-1.0, 1.0]:
				frames.append(Transform3D(turn * Basis.from_scale(Vector3(bar, size.y + bar * 2, 0.03)), at + turn * Vector3(side * (size.x + bar) / 2, 0, 0.006)))
				frames.append(Transform3D(turn * Basis.from_scale(Vector3(size.x, bar, 0.03)), at + turn * Vector3(0, side * (size.y + bar) / 2, 0.006)))
				colors.append_array([Color(String(piece[9])), Color(String(piece[9]))])
	stock.done(self)
	if not frames.is_empty():
		Stock.boxes(self, frames, colors)
