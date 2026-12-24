class_name ManagerLedger
extends Prop
## Every night the Halcyon has been open, one line to a night. It has sold one
## ticket each time, and always the same one. The last line is today's.

const ROWS := 20 # Nights on a page.
const FIRST := [1927, 10, 8] # Opening night.
const PAGE := Vector2(0.255, 0.34)
const PIXELS := Vector2(760, 1013)
const DAYS: Array[String] = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const PRICES: Array[Array] = [[1927, "$0.35"], [1942, "$0.50"], [1955, "$0.90"], [1968, "$1.75"], [1979, "$3.50"], [1990, "$6.50"], [2003, "$9.00"], [2014, "$12.00"], [2023, "$15.00"]]
const REMARKS: Array[String] = ["Rain.", "Snow to the knees. Sold.", "House dark. Sold anyway.", "Exact change.", "Nobody at the window. Sold.",
	"Power out. Sold.", "Sold before we opened.", "Coat checked.", "No change given.", "Stayed for the last reel.", "Elevator was not called.", "Fog."]

## The pair of pages that is open, from 0.
var spread := 0

var _station: PropStation
var _sheet: ManagerSheet
var _leaf: Node3D
var _turning := false


func _ready() -> void:
	remember()
	spread = last_spread()
	_sheet = ManagerSheet.new(Vector2i(int(PIXELS.x) * 2, int(PIXELS.y)), _paint)
	add_child(_sheet)
	for side: int in 2:
		var paper := _sheet.material(0.9, 0.1)
		paper.uv1_scale = Vector3(0.5, 1, 1)
		paper.uv1_offset = Vector3(0.5 * side, 0, 0)
		var quad := QuadMesh.new()
		quad.size = PAGE
		quad.material = paper
		var page := part(quad, Vector3((side - 0.5) * (PAGE.x + 0.012), 0.0292, 0))
		page.rotation.x = -PI / 2.0
	_leaf = pivot(Vector3(0, 0.03, 0))
	box(Vector3(PAGE.x, 0.0008, PAGE.y), Vector3(PAGE.x / 2.0, 0, 0), "#e4d9bd r0.9", _leaf)
	_leaf.hide()
	box(Vector3(0.008, 0.0012, 0.4), Vector3(0, 0.0302, 0.03), "#5c1016 r0.7") # A ribbon.
	_station = station("Read the ledger", "[A] [D]  Turn the page      [W] [S]  Turn a year", Vector3(0.56, 0.06, 0.38), Vector3(0, 0.03, 0),
			Vector3(0, 0.44, 0.13), Vector3(0, 0.02, 0.0))
	_station.field_of_view = 56.0
	_station.pressed.connect(_on_pressed)
	Blocks.light_from_probes(self)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right", true):
		turn(1)
	elif event.is_action_pressed(&"left", true):
		turn(-1)
	elif event.is_action_pressed(&"back", true):
		turn(9)
	elif event.is_action_pressed(&"forward", true):
		turn(-9)


## Turns to another pair of pages. False at either end of the book.
func turn(by: int) -> bool:
	var next := clampi(spread + by, 0, last_spread())
	if _turning or next == spread:
		return false
	_turning = true
	sound("page", Vector3.ZERO, -8.0, randf_range(0.9, 1.05))
	var forward := next > spread
	_leaf.rotation.z = 0.0 if forward else PI
	_leaf.show()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_leaf, "rotation:z", PI / 2.0, 0.12).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		spread = next
		_sheet.redraw())
	tween.tween_property(_leaf, "rotation:z", PI if forward else 0.0, 0.12).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		_leaf.hide()
		_turning = false)
	return true


static func nights() -> int:
	var now := Time.get_date_dict_from_system()
	return day_number(now.year, now.month, now.day) - day_number(FIRST[0], FIRST[1], FIRST[2]) + 1


static func last_spread() -> int:
	return maxi(0, (nights() - 1) / (ROWS * 2))


## Days since the first of January 1970.
static func day_number(year: int, month: int, day: int) -> int:
	var y := year - (1 if month <= 2 else 0)
	var era := y / 400
	var of_era := y - era * 400
	var of_year := (153 * (month + (-3 if month > 2 else 9)) + 2) / 5 + day - 1
	return era * 146097 + of_era * 365 + of_era / 4 - of_era / 100 + of_year - 719468


## Year, month and day.
static func date(number: int) -> Array[int]:
	var z := number + 719468
	var era := z / 146097
	var of_era := z - era * 146097
	var years := (of_era - of_era / 1460 + of_era / 36524 - of_era / 146096) / 365
	var of_year := of_era - (365 * years + years / 4 - years / 100)
	var m := (5 * of_year + 2) / 153
	var month := m + (3 if m < 10 else -9)
	return [years + era * 400 + (1 if month <= 2 else 0), month, of_year - (153 * m + 2) / 5 + 1]


## One line of the book: date, tickets sold, seat, price and remark.
static func entry(night: int) -> Array[String]:
	var number := day_number(FIRST[0], FIRST[1], FIRST[2]) + night
	var when := date(number)
	var price := ""
	for step: Array in PRICES:
		if when[0] >= int(step[0]):
			price = step[1]
	var remark := ""
	var chance := hash(night * 7919)
	if night == nights() - 1:
		remark = "Not torn yet."
	elif night == 0:
		remark = "Opening night!"
	elif when[1] == 12 and when[2] == 31:
		remark = "Sold at midnight."
	elif chance % 11 == 0:
		remark = REMARKS[(chance / 11) % REMARKS.size()]
	return ["%s %s %d" % [DAYS[posmod(number + 4, 7)], MONTHS[when[1] - 1], when[2]], "1", "F 9", price, remark]


func _paint(on: Control) -> void:
	const RULE := Color(0.45, 0.55, 0.6, 0.55)
	const RED := Color(0.62, 0.16, 0.13)
	const PRINT := Color(0.2, 0.15, 0.12)
	const TOP := 150.0
	const LINE := 37.5
	const COLUMNS: Array[float] = [36, 232, 300, 382, 490]
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.9, 0.85, 0.73))
	for side: int in 2:
		var x := side * PIXELS.x
		var gutter := x + (PIXELS.x if side == 0 else 0.0) # Shade toward the spine.
		for i: int in 9:
			on.draw_rect(Rect2(gutter - (i + 1) * 9.0 if side == 0 else gutter, 0, (i + 1) * 9.0, PIXELS.y), Color(0.25, 0.15, 0.08, 0.028))
		var first := (spread * 2 + side) * ROWS
		if first >= nights():
			continue
		var year := date(day_number(FIRST[0], FIRST[1], FIRST[2]) + first)[0]
		ManagerSheet.text(on, "The Halcyon", Vector2(x + 36, 66), "deco", 40, RED)
		ManagerSheet.text(on, "HOUSE LEDGER  %d" % year, Vector2(x + PIXELS.x - 436, 64), "serif_bold", 30, PRINT, HORIZONTAL_ALIGNMENT_RIGHT, 400)
		for i: int in 5:
			ManagerSheet.text(on, ["Night", "Sold", "Seat", "Price", "Remarks"][i], Vector2(x + COLUMNS[i], 124), "serif", 23, PRINT)
		on.draw_line(Vector2(x + 24, 136), Vector2(x + PIXELS.x - 24, 136), RED, 3.0)
		for i: int in ROWS + 1:
			on.draw_line(Vector2(x + 24, TOP + i * LINE + 28), Vector2(x + PIXELS.x - 24, TOP + i * LINE + 28), RULE, 1.5)
		for i: int in range(1, 5):
			on.draw_line(Vector2(x + COLUMNS[i] - 12, 92), Vector2(x + COLUMNS[i] - 12, TOP + ROWS * LINE + 28), Color(RED, 0.4), 1.5)
		var shown := mini(ROWS, nights() - first)
		for i: int in shown:
			var words := entry(first + i)
			# The same hand, all these years. Only the ink changes.
			var ink := Color.from_hsv(0.61 + 0.03 * sin((first + i) / 90.0), 0.6, 0.3 + 0.06 * sin((first + i) * 1.7))
			for j: int in 5:
				ManagerSheet.text(on, words[j], Vector2(x + COLUMNS[j] + sin((first + i) * 3.1 + j) * 2.0, TOP + i * LINE + 23), "hand", 31, ink)
		ManagerSheet.text(on, "Tickets sold to date   %d" % (first + shown), Vector2(x + PIXELS.x - 536, PIXELS.y - 42), "serif", 25, PRINT, HORIZONTAL_ALIGNMENT_RIGHT, 500)


func capture() -> int:
	return last_spread() - spread


## Counted back from tonight, so the book keeps up with the calendar.
func restore(state: Variant) -> void:
	spread = clampi(last_spread() - int(state), 0, last_spread())
	_sheet.redraw()
