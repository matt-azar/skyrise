class_name CasinoPokerRanks
extends Prop
## The board of what beats what, with the real cards of each hand, drawn as one mesh.

const ROWS: Array[Array] = [
	["Straight flush", [36, 35, 34, 33, 32]], ["Four of a kind", [11, 24, 37, 50, 5]], ["Full house", [9, 22, 35, 3, 42]],
	["Flush", [25, 22, 19, 17, 14]], ["Straight", [8, 20, 45, 31, 4]], ["Three of a kind", [6, 19, 45, 12, 27]],
	["Two pair", [12, 38, 16, 42, 21]], ["A pair", [0, 26, 50, 20, 3]], ["High card", [39, 23, 8, 31, 2]],
]
const SCALE := 1.22


func _ready() -> void:
	words("WHAT BEATS WHAT", 0.075, Vector3(0, 2.3, 0.035), Color("ffe2a4"), "deco")
	var tool := SurfaceTool.new()
	for row: int in ROWS.size():
		var y := 2.17 - row * 0.137
		var label := words(ROWS[row][0], 0.05, Vector3(-0.53, y, 0.035), Color("ecdcb6"), "sign_light")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var codes: Array = ROWS[row][1]
		for i: int in codes.size():
			# Cards face up, and here up is out of the wall.
			tool.append_from(Shapes.loose(HotelPlayingCard._mesh(codes[i])), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3.ONE * SCALE), Vector3(0.02 + i * 0.112, y, 0.036)))
	tool.set_material(HotelPlayingCard._paper)
	part(tool.commit(), Vector3.ZERO)
