extends Prop
## Framed pictures for the back rooms, drawn here: how far the station reaches,
## and the mast it reaches from.

@export var subject := "reach"

const MAP: Array[Array] = [
	["KESMAR", Vector2(1010, 190), "5.985"], ["HESPER BANK", Vector2(250, 250), "5.920"], ["TALLOW SOUND", Vector2(330, 640), ""],
	["ST. ORRIN'S HEAD", Vector2(890, 660), ""], ["THE LONG REACH", Vector2(1040, 460), ""], ["ALDER FALLS", Vector2(470, 160), "9.525"],
]


func _ready() -> void:
	var is_map := subject == "reach"
	BackRoomArt.add(self, Vector2i(1300, 860) if is_map else Vector2i(560, 860), Vector2(1.3, 0.86) if is_map else Vector2(0.56, 0.86),
			Vector3(0, 0, 0.016), _paint_map if is_map else _paint_mast, 0.12)
	if is_map:
		handle("Look at the map", Vector3(1.3, 0.86, 0.04), Vector3(0, 0, 0.02), func(_player: Player) -> void:
			Captions.say(self, "Rings around the building, one for each hundred miles. One pin is stuck in the middle: 9.863."))
	else:
		handle("Look at the mast", Vector3(0.56, 0.86, 0.04), Vector3(0, 0, 0.02), func(_player: Player) -> void:
			Captions.say(self, "The mast on the roof, drawn to scale. The roof in the drawing is floor 51."))


func _paint_map(canvas: Control) -> void:
	canvas.draw_rect(Rect2(0, 0, 1300, 860), Color("2f6264"))
	var land: Array[PackedVector2Array] = []
	for shore: Array in [[Vector2(640, 430), 250.0, 1.0], [Vector2(1010, 260), 150.0, 4.0], [Vector2(300, 190), 110.0, 7.0], [Vector2(900, 740), 120.0, 2.5]]:
		var outline := PackedVector2Array()
		for i: int in 60:
			var angle := TAU * i / 60.0
			var phase: float = shore[2]
			var out: float = shore[1] * (0.8 + 0.14 * sin(angle * 3.0 + phase) + 0.08 * sin(angle * 7.0 + phase * 2.0) + 0.04 * sin(angle * 13.0))
			outline.append((shore[0] as Vector2) + Vector2(cos(angle) * 1.25, sin(angle)) * out)
		land.append(outline)
	for outline: PackedVector2Array in land:
		canvas.draw_colored_polygon(outline, Color("d8c090"))
		var edge := outline.duplicate()
		edge.append(outline[0])
		canvas.draw_polyline(edge, Color("8a5a34"), 4)
	var middle := Vector2(640, 430)
	for ring: int in range(1, 8):
		canvas.draw_arc(middle, ring * 92.0, 0, TAU, 90, Color(0.72, 0.32, 0.16, 0.75), 3)
	for spoke: int in 12:
		var way := Vector2.RIGHT.rotated(TAU * spoke / 12.0)
		canvas.draw_line(middle + way * 92.0, middle + way * 720.0, Color(0.72, 0.32, 0.16, 0.3), 2)
	canvas.draw_circle(middle, 13, Color("c02818"))
	BackRoomArt.write(canvas, "9.863 ?", middle + Vector2(78, -20), 40, Color("25356b"), "hand")
	for place: Array in MAP:
		canvas.draw_circle(place[1], 9, Color("1a3436"))
		BackRoomArt.write(canvas, place[0], (place[1] as Vector2) + Vector2(0, 28), 24, Color("1a2a2a"), "round")
		if not String(place[2]).is_empty():
			BackRoomArt.write(canvas, place[2], (place[1] as Vector2) + Vector2(0, -28), 38, Color("25356b"), "hand")
	canvas.draw_rect(Rect2(0, 780, 1300, 80), Color("e8dcc0"))
	BackRoomArt.write(canvas, "WHO CAN HEAR HALFLIGHT", Vector2(650, 820), 42, Color("b8532a"), "round")
	canvas.draw_rect(Rect2(0, 0, 1300, 860), Color("3a2016"), false, 34)


func _paint_mast(canvas: Control) -> void:
	canvas.draw_rect(Rect2(0, 0, 560, 860), Color("e8dcc0"))
	var colors: Array[Color] = [Color("1f4a4c"), Color("e0a93a"), Color("c8743c"), Color("8a3a20")]
	for i: int in 4:
		for side: float in [0.0, PI]:
			canvas.draw_arc(Vector2(280, 190), 230.0 - i * 46.0, side - 0.8, side + 0.8, 40, colors[i], 26)
	for i: int in 14:
		var y := 700.0 - i * 36.0
		var wide := 74.0 * (1.0 - i / 15.0)
		var next := 74.0 * (1.0 - (i + 1) / 15.0)
		for side: float in [-1.0, 1.0]:
			canvas.draw_line(Vector2(280 + side * wide, y), Vector2(280 + side * next, y - 36), Color("2a1c14"), 6)
			canvas.draw_line(Vector2(280 + side * wide, y), Vector2(280 - side * next, y - 36), Color("2a1c14"), 3)
	canvas.draw_circle(Vector2(280, 190), 13, Color("d02818"))
	canvas.draw_rect(Rect2(120, 700, 320, 34), Color("2a1c14"))
	BackRoomArt.write(canvas, "HALFLIGHT", Vector2(280, 778), 50, Color("b8532a"), "round")
	canvas.draw_rect(Rect2(0, 0, 560, 860), Color("3a2016"), false, 28)
