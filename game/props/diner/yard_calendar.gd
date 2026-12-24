class_name DinerYardCalendar
extends Prop
## The office calendar for 1957, open at October. It turns from September to
## November, and no further.

const PIXELS := Vector2i(600, 860)
const SIZE := Vector2(0.36, 0.516)
const MONTHS: Array[Dictionary] = [
	{"name": "SEPTEMBER", "first": 0, "days": 30, "notes": {2: "Labor Day", 6: "Ivy", 13: "Ivy", 20: "Ivy", 27: "Ivy", 28: "paint 9 stars"}},
	{"name": "OCTOBER", "first": 2, "days": 31, "notes": {4: "Ivy", 5: "pay Skip!", 8: "full moon", 11: "Ivy", 12: "Ruthie: teeth", 18: "Ivy", 25: "Ivy", 31: "last movie"}},
	{"name": "NOVEMBER", "first": 5, "days": 30, "notes": {1: "Ivy", 3: "they say another one", 8: "Ivy", 15: "Ivy", 22: "Ivy", 28: "closed. pie at Dot's", 29: "Ivy"}},
]

var month := 1
var _sheet: ManagerSheet


func _ready() -> void:
	remember()
	_sheet = DinerYard.page(self, PIXELS, SIZE, Vector3(0, 0, 0.012), Vector3.ZERO, _paint, 0.12)
	var look := station("Look at the calendar", "[A] [D]  Turn the page      [Esc]  Step away", Vector3(0.38, 0.54, 0.05), Vector3.ZERO, Vector3(0, 0, 0.62), Vector3.ZERO)
	look.field_of_view = 50.0
	look.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"left"):
			turn(-1)
		elif event.is_action_pressed(&"right"):
			turn(1))


func turn(by: int) -> void:
	var to := clampi(month + by, 0, MONTHS.size() - 1)
	if to == month:
		Captions.say(self, "The rest of the pages are stuck together." if by > 0 else "Torn off. Those are over.")
		return
	month = to
	sound("page", Vector3.ZERO, -8.0)
	_sheet.redraw()


func capture() -> Variant:
	return month


func restore(state: Variant) -> void:
	month = clampi(int(state), 0, MONTHS.size() - 1)
	_sheet.redraw()


func _paint(on: Control) -> void:
	var data := MONTHS[month]
	var red := Color("b5302a")
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color("f0e9d6"))
	# The picture: a road at night, and a diner at the end of it.
	on.draw_rect(Rect2(20, 20, 560, 300), Color("1c3350"))
	for i: int in 60:
		var at := Vector2(20 + fposmod(i * 0.618, 1.0) * 560, 20 + fposmod(i * 0.7548, 1.0) * 180)
		on.draw_circle(at, 1.2 + fposmod(i * 0.377, 1.0) * 1.4, Color(1, 1, 0.9, 0.8), true, -1.0, true)
	on.draw_colored_polygon(PackedVector2Array([Vector2(20, 230), Vector2(200, 205), Vector2(400, 222), Vector2(580, 200), Vector2(580, 320), Vector2(20, 320)]), Color("122036"))
	on.draw_colored_polygon(PackedVector2Array([Vector2(250, 320), Vector2(350, 320), Vector2(312, 218), Vector2(306, 218)]), Color("2c3a4a"))
	for i: int in 5:
		on.draw_line(Vector2(303 + i * 0.6, 312 - i * 20), Vector2(305 + i * 0.6, 302 - i * 20), Color("e8d9a0"), 4.0 - i * 0.6)
	on.draw_rect(Rect2(326, 196, 74, 24), Color("e6dcc0"))
	on.draw_rect(Rect2(332, 202, 62, 9), Color("ffd98a"))
	on.draw_rect(Rect2(322, 190, 82, 6), Color("3fb5ac"))
	on.draw_line(Vector2(352, 190), Vector2(352, 150), Color("8d9294"), 3.0)
	DinerYard.write(on, "Comet", Vector2(366, 172), 34, Color("ff6a9a"), "script", HORIZONTAL_ALIGNMENT_CENTER, 120.0)
	DinerYard.write(on, "PELLEGREW BROS. DAIRY  -  WE COME AT FIVE", Vector2(300, 352), 19, DinerYard.INK, "sign", HORIZONTAL_ALIGNMENT_CENTER, 560.0)
	DinerYard.write(on, "%s 1957" % data.name, Vector2(300, 412), 50, red, "sign", HORIZONTAL_ALIGNMENT_CENTER, 560.0)
	for i: int in 7:
		DinerYard.write(on, "SMTWTFS"[i], Vector2(62 + i * 79, 448), 24, red if i == 0 else DinerYard.INK, "sign", HORIZONTAL_ALIGNMENT_CENTER, 60.0)
	for day: int in range(1, int(data.days) + 1):
		var cell: int = day - 1 + int(data.first)
		var at := Vector2(23 + (cell % 7) * 79, 460 + (cell / 7) * 64)
		on.draw_rect(Rect2(at, Vector2(79, 64)), Color(0.3, 0.3, 0.3, 0.4), false, 1.5)
		DinerYard.write(on, str(day), at + Vector2(6, 24), 24, red if cell % 7 == 0 else DinerYard.INK, "sign")
		if month == 0 or (month == 1 and day < 4):
			on.draw_line(at + Vector2(30, 34), at + Vector2(70, 8), Color(0.2, 0.25, 0.4, 0.55), 2.5, true)
		if (data.notes as Dictionary).has(day):
			var note: String = data.notes[day]
			DinerYard.write(on, note, at + Vector2(5, 54), 28 if note.length() < 5 else 17, Color("2b3f7a"), "hand", HORIZONTAL_ALIGNMENT_LEFT, 76.0 if note.length() < 12 else -1.0)
		if month == 1 and day == 4:
			on.draw_arc(at + Vector2(40, 32), 34.0, 0.3, TAU + 0.1, 40, red, 3.5, true)
