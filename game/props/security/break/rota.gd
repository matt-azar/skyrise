extends Prop
## The night watch rota. Every week has one empty watch. If the player
## doesn't take it, another guard does.

const DAYS: Array[String] = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
const WATCHES: Array[String] = ["10 - 2", "2 - 6", "THE EYE"]
const GUARDS: Array[String] = ["Okoro", "Bell", "Finch", "Marsh", "Dunn", "Vance"]

var week := 0
## Who took the empty watch, by week: 1 for the player, 2 for another guard.
var taken: Dictionary = {}

var _art: BackRoomArt
var _sign: Interactable


func _ready() -> void:
	remember()
	_art = BackRoomArt.add(self, Vector2i(1000, 600), Vector2(1.2, 0.72), Vector3(0, 0, 0.022), _paint, 0.14)
	_sign = handle("", Vector3(1.2, 0.56, 0.04), Vector3(0, 0.08, 0.02), func(_player: Player) -> void: sign_up())
	_sign.name = "Sign"
	handle("Turn to the next week", Vector3(1.2, 0.15, 0.04), Vector3(0, -0.29, 0.02), func(_player: Player) -> void: turn()).name = "Turn"
	_show()


func capture() -> Variant:
	return {"week": week, "taken": taken}


func restore(state: Variant) -> void:
	week = int(state.get("week", 0))
	taken.clear()
	var saved: Dictionary = state.get("taken", {})
	for key: Variant in saved:
		taken[str(key)] = int(saved[key])
	_show()


## The empty watch: x is the day, y the row.
func gap() -> Vector2i:
	return Vector2i((week * 3 + 3) % 7, (week + 1) % 3)


func sign_up() -> void:
	if taken.has(str(week)):
		Captions.say(self, "You have the %s watch on %s." % [WATCHES[gap().y].to_lower(), DAYS[gap().x].capitalize()] if int(taken[str(week)]) == 1 else "Every watch is taken this week.")
		return
	taken[str(week)] = 1
	sound("pen_scratch", Vector3.ZERO, -8.0)
	Captions.say(self, "You have signed up for the %s watch on %s." % [WATCHES[gap().y].to_lower(), DAYS[gap().x].capitalize()])
	_show()


func turn() -> void:
	if not taken.has(str(week)):
		taken[str(week)] = 2 # Another guard takes it.
	week = (week + 1) % 52
	sound("page", Vector3.ZERO, -4.0, 0.8)
	_show()


func _show() -> void:
	_sign.prompt = "Read the rota" if taken.has(str(week)) else "Sign up for the empty watch"
	_art.repaint()


func _paint(canvas: Control) -> void:
	var ink := Color("22302c")
	canvas.draw_rect(Rect2(0, 0, 1000, 600), Color("e6dfc8"))
	canvas.draw_rect(Rect2(0, 0, 1000, 70), Color("1f3a34"))
	BackRoomArt.write(canvas, "NIGHT WATCH", Vector2(24, 36), 46, Color("e6dfc8"), "sign", false)
	BackRoomArt.write(canvas, "WEEK %d, 1974" % (week + 1), Vector2(870, 36), 34, Color("e0a040"), "sign")
	for day: int in 7:
		BackRoomArt.write(canvas, DAYS[day], Vector2(200 + day * 117, 100), 30, ink, "sign")
	for row: int in 3:
		var y := 130.0 + row * 115.0
		BackRoomArt.write(canvas, WATCHES[row], Vector2(70, y + 57), 28, ink, "sign")
		for day: int in 7:
			var area := Rect2(144 + day * 117, y, 113, 110)
			var open := gap() == Vector2i(day, row)
			canvas.draw_rect(area, Color("f2ecd8") if not open else Color("f0d090"))
			var who: String = GUARDS[(week * 5 + day * 2 + row * 3 + day * row) % GUARDS.size()]
			if open:
				match int(taken.get(str(week), 0)):
					0:
						continue
					1:
						who = "You"
					2:
						who = "Vance"
			BackRoomArt.write(canvas, who, area.get_center() + Vector2(0, (day * 7 + row * 5) % 9 - 4), 44, Color("25356b"), "hand")
	BackRoomArt.write(canvas, "Tell the Warden two days ahead if you need to change a watch.", Vector2(500, 512), 25, ink, "typed")
	BackRoomArt.write(canvas, "Warden E. Pruitt        next week >", Vector2(500, 560), 25, Color("8c2f22"), "typed")
