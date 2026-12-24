class_name RomeCaesarCalendar
extends Prop
## The calendar Caesar mended, painted on a board with a hole for each day and a peg. The
## picture is drawn by tools/rome/caesar_art.py, and its columns and rows match these.

const WIDE := 1.5
const HIGH := 1.0
const DAYS: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const NAMES: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const NOTES: Dictionary[String, String] = {
	"0:1": "The new year begins. The consuls take office.",
	"1:15": "The Lupercal. Antony offered him a crown three times.",
	"1:24": "Every fourth year, this day is counted twice.",
	"1:28": "The last day of the month.",
	"2:1": "This used to be the first day of the year.",
	"2:14": "Dinner with Lepidus.",
	"2:15": "The Ides of March. Senate at eight.",
	"2:18": "Leave for the war in Parthia.",
	"3:1": "The Kalends. Bills are due.",
	"3:21": "Rome's birthday.",
	"6:1": "This month was called Quintilis. It is now named after Caesar.",
	"6:12": "Caesar's birthday.",
	"7:1": "This month is called Sextilis on other calendars. The name here has been painted over.",
	"11:17": "Saturnalia. Masters wait on their slaves for the day.",
	"11:31": "The last day of the year. The year he corrected the calendar had 445 days.",
}

var month := 2
var day := 14

var _peg: Node3D
var _station: PropStation


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, HIGH)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = RomeCaesarHouse.picture("calendar")
	paint.roughness = 0.75
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	part(quad, Vector3(0, 1.6, 0.046))
	_peg = pivot(Vector3.ZERO)
	var pin := cylinder(0.0052, 0.03, Vector3(0, 0, 0.012), "#e8dfc8 r0.4", _peg)
	pin.rotation.x = PI / 2.0
	ball(0.0085, Vector3(0, 0, 0.028), "#a02a1e r0.4", _peg)
	_station = station("Move the peg on the calendar", "[A] [D]  Month      [W] [S]  Day      [Esc]  Leave", Vector3(WIDE, HIGH, 0.16), Vector3(0, 1.6, 0.06), Vector3(0, 1.6, 0.98), Vector3(0, 1.6, 0))
	_station.field_of_view = 62.0
	_station.pressed.connect(_press)
	_station.began.connect(_say)
	remember()
	_show()


func _press(event: InputEvent) -> void:
	var across := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	var down := int(event.is_action_pressed(&"back", true)) - int(event.is_action_pressed(&"forward", true))
	if across == 0 and down == 0:
		return
	month = posmod(month + across, 12)
	day += down
	if day < 1:
		month = posmod(month - 1, 12)
		day = DAYS[month]
	elif down > 0 and day > DAYS[month]:
		month = posmod(month + 1, 12)
		day = 1
	day = mini(day, DAYS[month])
	sound("rome_caesar_peg", _peg.position, -14.0, randf_range(0.95, 1.05))
	_show()
	_say()


func _say() -> void:
	Captions.say(self, "%s %d. %s" % [NAMES[month], day, NOTES.get("%d:%d" % [month, day], "")], 4.5)


func _show() -> void:
	var at := Vector2(64.0 + 1408.0 * (month + 0.5) / 12.0 + 20.0, 190.0 + 804.0 * (day - 0.5) / 31.0) / Vector2(1536, 1024)
	_peg.position = Vector3((at.x - 0.5) * WIDE, 1.6 - (at.y - 0.5) * HIGH, 0.046)


func capture() -> Dictionary:
	return {"month": month, "day": day}


func restore(state: Dictionary) -> void:
	month = clampi(int(state.get("month", month)), 0, 11)
	day = clampi(int(state.get("day", day)), 1, DAYS[month])
	_show()
