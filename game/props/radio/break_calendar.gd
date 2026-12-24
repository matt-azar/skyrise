extends Prop
## A wall calendar. The pages turn forward, past where they ought to stop.

const MONTHS: Array[String] = ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER", "NOVEMBER, AGAIN"]
const DAYS: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31, 52]
const NOTES := {
	0: [[3, "rota!"], [17, "tubes"]], 1: [[14, "love songs"], [28, "29?"]], 2: [[9, "Del late"], [20, "line 4 man"]],
	3: [[1, "no jokes"], [20, "line 4 man"]], 4: [[12, "mast paint"], [20, "line 4 man"]], 5: [[8, "picnic x5"], [9, "x6"]],
	6: [[4, "loud"], [16, "tubes"]], 7: [[2, "quiet"], [3, "quiet"], [4, "quiet"]], 8: [[21, "Del off"], [22, "Del on?"]],
	9: [[31, "doors"], [17, "here"]], 10: [[5, "contest"], [26, "who won"]], 11: [[24, "tape on"], [25, "tape off"], [31, "stay"]],
	12: [[52, "you"]],
}
const SKIES: Array[String] = ["5a7a86", "8a6a7a", "6a8a72", "9ab0a0", "c89a5a", "d8a13a", "c8582c", "b8532a", "a86a3a", "7a3a28", "4a4a52", "1f4a4c", "141416"]

var month := 9

var _art: BackRoomArt
var _sheet: MeshInstance3D


func _ready() -> void:
	remember()
	_art = BackRoomArt.add(self, Vector2i(700, 1000), Vector2(0.35, 0.5), Vector3(0, 0, 0.012), _paint, 0.12)
	_sheet = part(QuadMesh.new(), Vector3(0, 0, 0.014))
	(_sheet.mesh as QuadMesh).size = Vector2(0.35, 0.25)
	(_sheet.mesh as QuadMesh).material = Blocks.material("#e9e0ca r0.8")
	_sheet.hide()
	handle("Turn the page", Vector3(0.37, 0.52, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void: turn())


func capture() -> Variant:
	return month


func restore(state: Variant) -> void:
	month = int(state)
	_art.repaint()


func turn() -> void:
	month = (month + 1) % MONTHS.size()
	sound("page", Vector3.ZERO, -6.0, randf_range(0.8, 0.95))
	_art.repaint()
	_sheet.show()
	_sheet.position = Vector3(0, -0.12, 0.016)
	_sheet.rotation = Vector3.ZERO
	var lift := create_tween()
	lift.tween_property(_sheet, "position", Vector3(0, 0.12, 0.05), 0.35)
	lift.parallel().tween_property(_sheet, "rotation:x", -2.6, 0.35)
	lift.tween_callback(_sheet.hide)


func _paint(canvas: Control) -> void:
	canvas.draw_rect(Rect2(0, 0, 700, 1000), Color("efe8d4"))
	_paint_picture(canvas, Color(SKIES[month]))
	BackRoomArt.write(canvas, MONTHS[month], Vector2(350, 545), 62, Color("b8532a"), "round")
	BackRoomArt.write(canvas, "1974" if month < 12 else "", Vector2(630, 485), 34, Color("f4ead0"), "round")
	var count: int = DAYS[month]
	var rows := ceili((count + _first()) / 7.0)
	var tall := 370.0 / rows
	for i: int in 7:
		BackRoomArt.write(canvas, "SMTWTFS"[i], Vector2(62 + i * 96, 595), 26, Color("8a7a64"), "sign")
	var notes: Array = NOTES[month]
	for day: int in range(1, count + 1):
		var cell := Vector2((day - 1 + _first()) % 7, (day - 1 + _first()) / 7)
		var at := Vector2(18 + cell.x * 96, 612 + cell.y * tall)
		canvas.draw_rect(Rect2(at, Vector2(92, tall - 4)), Color("d8ceb4"), false, 2)
		BackRoomArt.write(canvas, str(day), at + Vector2(20, 17), 24, Color("3a2a20"), "sign")
		for note: Array in notes:
			if note[0] == day:
				canvas.draw_arc(at + Vector2(20, 17), 19, 0.2, TAU + 0.5, 20, Color("a03028"), 3)
				BackRoomArt.write(canvas, note[1], at + Vector2(50, tall * 0.62), 25 if String(note[1]).length() < 8 else 20, Color("25356b"), "hand")


func _first() -> int:
	return (month * 3 + 2) % 7


## A mast on a hill, twelve times over. The last page has no mast.
func _paint_picture(canvas: Control, sky: Color) -> void:
	canvas.draw_rect(Rect2(18, 18, 664, 480), sky)
	canvas.draw_circle(Vector2(120 + month * 40, 240 - sin(month / 12.0 * PI) * 150), 44, sky.lightened(0.5))
	var hill := PackedVector2Array([Vector2(18, 498)])
	for i: int in 30:
		hill.append(Vector2(18 + 664.0 * i / 29.0, 400 - sin(i / 29.0 * PI) * 90 - 12 * sin(i * 0.9 + month)))
	hill.append(Vector2(682, 498))
	canvas.draw_colored_polygon(hill, sky.darkened(0.55))
	if month == 12:
		canvas.draw_circle(Vector2(350, 300), 5, Color("ff5030"))
		return
	for side: float in [-1.0, 1.0]:
		canvas.draw_line(Vector2(350 + side * 24, 316), Vector2(350, 90), sky.darkened(0.75), 5)
	for i: int in 9:
		var y := 310.0 - i * 24
		var w := 23.0 * (1.0 - i / 9.4)
		canvas.draw_line(Vector2(350 - w, y), Vector2(350 + w, y - 24), sky.darkened(0.75), 3)
		canvas.draw_line(Vector2(350 + w, y), Vector2(350 - w, y - 24), sky.darkened(0.75), 3)
	canvas.draw_circle(Vector2(350, 86), 8, Color("ff5030"))
