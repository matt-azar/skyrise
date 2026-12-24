class_name HauntedFrontService
extends Prop
## The Order of Service, framed on an easel in the hall: the seven spirits,
## what each one wants and who is at rest. Two more sheets behind it are a plan
## of the house. The origin is the ground, and it faces +Z.

const SIZE := Vector2(0.62, 0.84)
const PIXELS := Vector2i(1110, 1504)
const INK := Color("241c1a")
const RED := Color("6a1f2c")

@export var middle := 1.32
@export var lean := -0.12

var page := 0

var _view: SubViewport
var _station: PropStation


func _ready() -> void:
	var board := pivot(Vector3(0, middle, 0.02))
	board.rotation.x = lean
	part(HauntedFrontKit.frame(SIZE, "haunted_wood", 0.7), Vector3.ZERO, board)
	_view = HauntedFrontKit.sheet(self, PIXELS)
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = HauntedFrontKit.paper(_view)
	part(quad, Vector3(0, 0, 0.008), board)
	box(Vector3(SIZE.x + 0.1, SIZE.y + 0.1, 0.01), Vector3(0, 0, -0.006), "haunted_boards", board)
	var normal := Vector3.BACK.rotated(Vector3.RIGHT, lean)
	_station = station("Read the Order of Service", "[A] [D]  Turn to the plan of the house", Vector3(SIZE.x + 0.1, SIZE.y + 0.1, 0.12), Vector3(0, middle, 0.03),
			board.position + normal * 0.66, board.position)
	_station.event_name = &"item_read"
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			turn(1)
		elif event.is_action_pressed(&"left"):
			turn(-1)
		elif event.is_action_pressed(&"interact"):
			turn(1))
	_station.finished.connect(func() -> void:
		page = 0
		_draw())
	var house := HauntedHouse.of(self)
	if house != null:
		house.restored.connect(_draw)
		house.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what in [&"rested", &"wake"]:
				_draw())
	_draw()


func turn(step: int) -> void:
	page = posmod(page + step, 3)
	sound("page", Vector3(0, middle, 0), -10.0)
	_draw()


func _draw() -> void:
	HauntedFrontKit.show_on(_view, _list() if page == 0 else _plan(page - 1))


func _list() -> Control:
	var sheet := _paper("The Order of Service")
	var house := HauntedHouse.of(self)
	HauntedFrontKit.write(sheet, "Seven of the family have not left. Each wants one small thing.", "serif", 32, INK, Rect2(60, 132, 990, 50), HORIZONTAL_ALIGNMENT_CENTER)
	var y := 204.0
	for id: String in HauntedHouse.data().spirits:
		var spirit := HauntedHouse.spirit(id)
		var rested := house != null and house.is_rested(id)
		var ink := INK.lerp(Color("e6dcc2"), 0.45) if rested else INK
		HauntedFrontKit.write(sheet, spirit.name, "serif_bold", 44, RED.lerp(Color("e6dcc2"), 0.4) if rested else RED, Rect2(70, y, 700, 52))
		HauntedFrontKit.write(sheet, spirit.years, "serif", 28, ink, Rect2(770, y + 6, 270, 44), HORIZONTAL_ALIGNMENT_RIGHT)
		HauntedFrontKit.write(sheet, "%s. %s" % [spirit.was, spirit.room], "serif", 28, ink, Rect2(70, y + 48, 970, 36))
		HauntedFrontKit.write(sheet, String(spirit.wants), "hand", 48, Color("25304a").lerp(Color("e6dcc2"), 0.45 if rested else 0.0), Rect2(100, y + 80, 940, 56))
		if rested:
			var stamp := HauntedFrontKit.write(sheet, "AT REST", "serif_bold", 60, Color("8a2a30"), Rect2(700, y + 40, 340, 80), HORIZONTAL_ALIGNMENT_CENTER)
			stamp.pivot_offset = Vector2(170, 40)
			stamp.rotation = -0.12
		HauntedFrontKit.rule(sheet, Rect2(70, y + 143, 970, 2), Color("b8a888"))
		y += 152.0
	var foot := "When a spirit is at rest, its candle lights. When all seven are lit, hold the wake."
	if house != null and house.is_at_peace():
		foot = "The wake was held. Everyone came. Thank you."
	HauntedFrontKit.write(sheet, foot, "serif", 34, INK, Rect2(80, y + 14, 950, 100), HORIZONTAL_ALIGNMENT_CENTER)
	HauntedFrontKit.write(sheet, "They are shy. Every elevator door has a spirit lantern beside it. Turn its shutter.", "serif", 28, INK.lightened(0.2), Rect2(80, y + 112, 950, 74), HORIZONTAL_ALIGNMENT_CENTER)
	return sheet


func _plan(half: int) -> Control:
	var sheet := _paper("A Plan of the House")
	var plan := Plan.new()
	plan.size = PIXELS
	plan.first = 1 + half * 1 if half == 0 else 0
	plan.storeys = [1, 2] if half == 0 else [3, 0]
	plan.rested = func(id: String) -> bool:
		var house := HauntedHouse.of(self)
		return house != null and house.is_rested(id)
	sheet.add_child(plan)
	return sheet


func _paper(title: String) -> ColorRect:
	var sheet := ColorRect.new()
	sheet.color = Color("e6dcc2")
	sheet.size = PIXELS
	HauntedFrontKit.rule(sheet, Rect2(30, 30, 1050, 4), INK)
	HauntedFrontKit.rule(sheet, Rect2(30, 1470, 1050, 4), INK)
	HauntedFrontKit.rule(sheet, Rect2(30, 30, 4, 1444), INK)
	HauntedFrontKit.rule(sheet, Rect2(1076, 30, 4, 1444), INK)
	HauntedFrontKit.write(sheet, title, "serif_bold", 66, RED, Rect2(50, 48, 1010, 84), HORIZONTAL_ALIGNMENT_CENTER)
	return sheet


## Two storeys drawn from the floor's own rooms, with a candle where each spirit is.
class Plan extends Control:
	const DOT := 25.0 # For each meter.

	var first := 0
	var storeys: Array = []
	var rested: Callable

	func _draw() -> void:
		var known := HauntedFrontKit.data()
		var rooms: Array = Building.read_json(HauntedHouse.FLOOR).rooms
		var plain := Lettering.font("serif")
		var bold := Lettering.font("serif_bold")
		for i: int in storeys.size():
			var middle := Vector2(555, 520 + i * 650)
			var storey: int = storeys[i]
			draw_string(bold, Vector2(60, middle.y - 330), known.storeys[storey], HORIZONTAL_ALIGNMENT_CENTER, 990, 38, INK)
			for room: Dictionary in rooms:
				if int(room.get("storey", 0)) != storey:
					continue
				var rect: Array = room.rect
				var at := Rect2(middle + Vector2(rect[0], (float(rect[1]))) * DOT * Vector2(1, 0.78), Vector2(rect[2] - rect[0], (rect[3] - rect[1]) * 0.78) * DOT)
				draw_rect(at, Color("d6caa8"))
				draw_rect(at, INK, false, 4.0)
				var name_ := String(known.rooms.get(room.id, ""))
				var points := 25
				while points > 13 and plain.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > at.size.x - 8.0:
					points -= 1
				draw_string(plain, Vector2(at.position.x, at.get_center().y + 8.0), name_, HORIZONTAL_ALIGNMENT_CENTER, at.size.x, points, INK)
				for id: String in known.where:
					if known.where[id] == room.id:
						_candle(Vector2(at.get_center().x, at.get_center().y + 22.0), rested.call(id))
			var lift := Rect2(middle + Vector2(-8, -5 * 0.78) * DOT, Vector2(16, 6.3 * 0.78) * DOT)
			draw_rect(lift, Color("8a8070"))
			draw_string(plain, Vector2(lift.position.x, lift.get_center().y + 8.0), "Elevator", HORIZONTAL_ALIGNMENT_CENTER, lift.size.x, 24, Color("e6dcc2"))
		draw_string(plain, Vector2(60, 1440), "A candle marks each spirit. The front is at the elevator.", HORIZONTAL_ALIGNMENT_CENTER, 990, 28, INK)

	func _candle(at: Vector2, lit: bool) -> void:
		draw_rect(Rect2(at + Vector2(-4, 6), Vector2(8, 20)), RED)
		if lit:
			draw_circle(at, 7.0, Color("d08a20"))
		else:
			draw_circle(at, 6.0, RED, false, 2.0)
