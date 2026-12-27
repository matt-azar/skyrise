class_name CathedralNaveGuide
extends Prop
## The guide on its stand by the elevator: a plan of each storey, and what is there.

const DATA := "res://data/cathedral/nave_plan.json"
const DOTS := 15.6 ## Of the page, for a meter.

var storey := 1

var _plans: Array = []
var _leaves: CathedralNaveLeaves
var _station: PropStation


func _ready() -> void:
	_plans = Building.read_json(DATA).storeys
	var slope := pivot(Vector3(0, 1.079, 0))
	slope.rotation_degrees.x = 22.0
	_leaves = CathedralNaveLeaves.make(slope, Vector3.ZERO, Vector2(0.64, 0.43), _paint, "#33231a r0.6", false)
	_station = station("Look at the guide", "[A] [D]  Another storey      [Esc]  Step away", Vector3(0.7, 0.3, 0.5), Vector3(0, 1.15, 0), Vector3(0, 1.63, 0.36), Vector3(0, 1.085, 0.015))
	_station.field_of_view = 60.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			turn(1)
		elif event.is_action_pressed(&"left"):
			turn(-1))


func turn(by: int) -> void:
	storey = posmod(storey + by, _plans.size())
	sound("page", _station.position, -12.0)
	_leaves.redraw()


func _paint(on: Control) -> void:
	CathedralNaveLeaves.fill(on, Color("ddd2b4"), false)
	var plan: Dictionary = _plans[storey]
	var ink := Color("2a2f45")
	CathedralNaveLeaves.write(on, "Cathedral of Saint Peter", Vector2(56, 34), 660, "serif_bold", 44, Color("7a2a22"))
	CathedralNaveLeaves.write(on, "Level %d.  %s" % [int(plan.level), plan.name], Vector2(60, 94), 640, "serif_italic", 36, ink)
	var middle := Vector2(380, 178 + 15 * DOTS)
	on.draw_rect(Rect2(middle - Vector2(20, 15) * DOTS, Vector2(40, 30) * DOTS), Color("cfc29f"))
	for room: Array in plan.rooms:
		var rect: Array = room[1]
		var box := Rect2(middle + Vector2(rect[0], rect[1]) * DOTS, Vector2(float(rect[2]) - float(rect[0]), float(rect[3]) - float(rect[1])) * DOTS)
		on.draw_rect(box, Color("efe6cb"))
		on.draw_rect(box, ink, false, 4.0)
		var mark := box.get_center() + (Vector2(room[2][0], room[2][1]) * DOTS if room.size() > 2 else Vector2.ZERO)
		on.draw_circle(mark, 21, Color("1f3f94"), true, -1.0, true)
		on.draw_string(Lettering.font("serif_bold"), mark + Vector2(-24, 11), str(int(room[0])), HORIZONTAL_ALIGNMENT_CENTER, 48, 30, Color("f3ead2"))
	on.draw_rect(Rect2(middle + Vector2(-8, -5) * DOTS, Vector2(16, 6.3) * DOTS), Color("b8ab88"))
	on.draw_rect(Rect2(middle + Vector2(-8, -5) * DOTS, Vector2(16, 6.3) * DOTS), ink, false, 4.0)
	CathedralNaveLeaves.write(on, "ELEVATOR", middle + Vector2(-8, -3.2) * DOTS, 16 * DOTS, "serif", 26, ink, HORIZONTAL_ALIGNMENT_CENTER)
	on.draw_circle(middle + Vector2(0, 2.4) * DOTS, 9, Color("a8301f"), true, -1.0, true)
	CathedralNaveLeaves.write(on, "The red dot marks the elevator door.", Vector2(60, on.size.y - 78), 700, "serif_italic", 27, Color("5a4c3c"))
	var y := 60.0
	for i: int in (plan.keys as Array).size():
		var key: Array = plan.keys[i]
		on.draw_circle(Vector2(792, y + 23), 21, Color("1f3f94"), true, -1.0, true)
		on.draw_string(Lettering.font("serif_bold"), Vector2(768, y + 34), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 48, 30, Color("f3ead2"))
		y += CathedralNaveLeaves.write(on, key[0], Vector2(828, y), 520, "serif_bold", 33, ink) - 2.0
		y += CathedralNaveLeaves.write(on, key[1], Vector2(828, y), 520, "serif", 27, Color("3a322a")) + 13.0
