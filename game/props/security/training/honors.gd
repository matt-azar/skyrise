extends Prop
## The roll of honor. The player's best goes among the others.

const ROLL: Array[Array] = [["IVY", 100, "every year"], ["O. REEVES", 88, "1971"], ["T. ASHDOWN", 79, "1968"], ["E. PRUITT", 71, "1959, twice"], ["M. FENN", 64, "asleep, 1973"], ["THE CAT", 52, "1970"]]
const PIXELS := Vector2i(900, 760)

var _board: BackRoomArt


func _ready() -> void:
	add_to_group(&"security_honors")
	_board = BackRoomArt.add(self, PIXELS, Vector2(1.08, 0.912), Vector3(0, 0, 0.028), _paint, 0.12)


func refresh() -> void:
	if _board != null:
		_board.repaint()


## Names, scores and years, best first.
func rows() -> Array[Array]:
	var made := ROLL.duplicate()
	var console := get_tree().get_first_node_in_group(SecurityExamConsole.GROUP) as SecurityExamConsole
	if console != null and console.best >= 0:
		made.append(["YOU", console.best, "just now"])
	made.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
	return made


func _paint(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, PIXELS), Color("3b2417"))
	on.draw_rect(Rect2(18, 18, 864, 724), Color("c8a24a"), false, 4.0)
	BackRoomArt.write(on, "ROLL OF HONOR", Vector2(450, 82), 66, Color("e2c06a"), "serif_bold")
	BackRoomArt.write(on, "Observation", Vector2(450, 144), 36, Color("e2c06a"), "serif")
	var y := 214.0
	for row: Array in rows():
		var gold := Color("fff0b8") if row[0] == "YOU" else Color("d8b860")
		BackRoomArt.write(on, row[0], Vector2(70, y), 44, gold, "serif", false)
		BackRoomArt.write(on, str(int(row[1])), Vector2(520, y), 46, gold, "serif_bold")
		BackRoomArt.write(on, row[2], Vector2(610, y), 34, gold, "serif", false)
		on.draw_line(Vector2(70, y + 34), Vector2(830, y + 34), Color(0.78, 0.63, 0.29, 0.35), 2.0)
		y += 74.0
