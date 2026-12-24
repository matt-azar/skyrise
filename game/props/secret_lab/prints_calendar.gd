class_name LabPrintsCalendar
extends Prop
## A page-a-day calendar for November 1962. Each use tears off a day. After the 30th
## only the card is left, until the pages are hung again. The origin is its middle, on the wall.

const DAYS := 30
const NAMES: Array[String] = ["Thursday", "Friday", "Saturday", "Sunday", "Monday", "Tuesday", "Wednesday"] # The 1st was a Thursday.
const MARKS: Dictionary[int, String] = {
	1: "Rent.", 2: "Pie: apple.", 5: "Check bulb.", 6: "Vote.", 7: "Count votes.\nCount spoons.", 9: "Pie: the other pie.", 12: "Holiday.\nCame in anyway.",
	14: "Calibrate\neverything.", 16: "Check bulb.", 19: "Pull out the chairs.", 20: "Leave notes.\nLeave pie.", 21: "Everyone home\nby noon.\nLEAVE LIGHT ON.",
	22: "Thanksgiving.", 26: "Do not come in.", 27: "Do not come in.", 28: "Telephone?\nNo.", 29: "Pie, if any left.", 30: "Come back,\nquietly.",
}

## The day on top.
@export_range(1, 30) var day := 21

var _number: Label3D
var _weekday: Label3D
var _mark: Label3D
var _pad: MeshInstance3D
var _page: Node3D
var _tear: Interactable


func _ready() -> void:
	part(Blocks.rounded_mesh(Vector3(0.23, 0.36, 0.006), 0.002, "#a08c69 r0.9"), Vector3(0, 0, 0.003))
	part(LabPrintsMade.mesh("calendar_head"), Vector3(0, 0.137, 0.0066))
	_pad = box(Vector3(0.18, 0.235, 1.0), Vector3(0, -0.045, 0), "#e3dcc6 r0.95")
	box(Vector3(0.186, 0.016, 0.022), Vector3(0, 0.069, 0.014), "#8d9091 r0.35 m0.7")
	_page = pivot(Vector3.ZERO)
	part(LabPrintsMade.mesh("calendar_page"), Vector3.ZERO, _page)
	_number = words("", 0.125, Vector3(0, 0.022, 0.001), Color("1f1c19"), "sign", _page)
	_weekday = words("", 0.022, Vector3(0, 0.094, 0.001), Color("1f1c19"), "sign", _page)
	_mark = words("", 0.0165, Vector3(0, -0.076, 0.001), Color("2a3a66"), "hand", _page)
	_mark.line_spacing = -10.0
	_tear = handle("Tear off the day", Vector3(0.23, 0.36, 0.05), Vector3(0, 0, 0.02), func(_by: Player) -> void: tear())
	remember()
	_show()


func weekday() -> String:
	return NAMES[(day - 1) % 7]


func tear() -> void:
	fact("lab_calendar")
	if day > DAYS:
		day = 1
		sound("lab_prints_paper", Vector3.ZERO, -4.0)
		Captions.say(self, "November hangs up again.")
	else:
		_drop()
		day += 1
		sound("lab_prints_tear", Vector3.ZERO, -4.0)
		Captions.say(self, "%s, November %d, 1962." % [weekday(), day] if day <= DAYS else "That was all of November.")
	_show()


func capture() -> int:
	return day


func restore(state: Variant) -> void:
	day = clampi(int(state), 1, DAYS + 1)
	_show()


func _show() -> void:
	var left := DAYS + 1 - day
	var thick := 0.002 + 0.0006 * left
	_page.visible = left > 0
	_pad.visible = left > 0
	_pad.scale.z = thick
	_pad.position.z = 0.006 + thick / 2.0
	_page.position = Vector3(0, -0.045, 0.0066 + thick)
	_tear.prompt = "Tear off the day" if left > 0 else "Hang November again"
	if left > 0:
		_number.text = str(day)
		_weekday.text = weekday().to_upper()
		_mark.text = MARKS.get(day, "")


## The torn page falls, turning, and is gone.
func _drop() -> void:
	var falling := pivot(_page.position + Vector3(0, 0, 0.012))
	part(LabPrintsMade.mesh("calendar_page"), Vector3.ZERO, falling)
	words(str(day), 0.125, Vector3(0, 0.022, 0.001), Color("1f1c19"), "sign", falling)
	var fall := create_tween().set_parallel()
	fall.tween_property(falling, ^"position", falling.position + Vector3(0.12, -1.1, 0.38), 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(falling, ^"rotation", Vector3(-1.5, 0.5, 0.8), 1.3).set_trans(Tween.TRANS_SINE)
	fall.chain().tween_callback(falling.queue_free)
