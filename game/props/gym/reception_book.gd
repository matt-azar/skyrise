class_name GymSignInBook
extends Prop
## The sign-in book. Whenever the player signs, Ivy's line is already above
## theirs, a minute earlier. Nobody has ever written anything in her OUT column.

const LINES := 13
const STEP := 0.0218
const TOP := 0.115
const IVY := "Ivy"
const START: Array[Array] = [
	["7:58", "D. Marrow", "0007", "10:40"], ["9:15", "Mrs. Adair", "0118", "11:02"], ["12:00", "P. Wexler", "0304", "9:00"], ["4:31", "T. Okoro", "0031", "8:15"],
	["5:20", "N. Fenn", "0012", "9:31"], ["6:05", "R. Kehoe", "0019", "8:58"], ["6:40", "The twins", "0350", "7:50"], ["7:02", "H. Castellano", "0231", "8:20"],
]

## [time in, name, number, time out] for every line, oldest first.
var entries: Array = []

var _station: PropStation
var _columns: Array[Label3D] = []
var _hers: Array[Label3D] = []
var _pen: Node3D
var _busy := false


func _ready() -> void:
	remember()
	entries = START.duplicate(true)
	var made := BowlingAssembly.new()
	made.text("PLEASE SIGN IN", 0.015, Vector3(-0.132, 0.0355, -0.158), "#1f57b8 r0.8", "round", Vector3(-90, 0, 0))
	for side: int in 2:
		for i: int in 14:
			made.box(Vector3(0.236, 0.0002, 0.0005), Vector3(-0.132 + side * 0.264, 0.0346, -0.123 + i * STEP), "#9db7cf r0.9")
	for column: Array in [["IN", -0.236], ["NAME", -0.16], ["NO.", -0.064], ["OUT", -0.026]]:
		made.text(column[0], 0.0085, Vector3(column[1], 0.0348, -0.132), "#e4572e r0.8", "bold", Vector3(-90, 0, 0))
	GymReception.handwrite(self, "Lines on this side are for", 0.016, Vector3(0.132, 0.0352, -0.156), "25356b")
	GymReception.handwrite(self, "tomorrow. Do not get ahead of us.", 0.016, Vector3(0.132, 0.0352, -0.141), "25356b")
	part(made.build(), Vector3.ZERO)
	for i: int in 4:
		_columns.append(_column(i, Color("26304a")))
		_hers.append(_column(i, Color("1f57b8")))
	_pen = pivot(Vector3(0.2, 0.04, 0.12))
	_pen.rotation = Vector3(0, 0.5, PI / 2.0)
	cylinder(0.0042, 0.13, Vector3(0, 0.0, 0), GymClub.INK, _pen)
	cylinder(0.0045, 0.02, Vector3(0, -0.055, 0), GymReception.CHROME, _pen)
	_station = station("Sign in", "[Space]  Sign your name      [Esc]  Step back", Vector3(0.56, 0.05, 0.4), Vector3(0, 0.04, 0), Vector3(-0.1, 0.44, 0.17), Vector3(-0.1, 0.035, 0.01))
	_station.field_of_view = 52.0
	_station.began.connect(func() -> void:
		_expect_her()
		_write())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			sign_in())
	var glance := Timer.new() # She likes to have signed before anyone comes over.
	glance.wait_time = 2.0
	glance.autostart = true
	glance.timeout.connect(func() -> void:
		if GymReception.distance(self) < 12.0 and not _her_line_waits() and not GymReception.is_watched(self, Vector3(0, 0.05, 0)):
			_expect_her()
			_write())
	add_child(glance)
	_write()


func capture() -> Variant:
	return entries


func restore(state: Variant) -> void:
	entries = (state as Array).duplicate(true)
	_write()


## Writes the player's name on the next line.
func sign_in() -> void:
	if _busy:
		return
	_busy = true
	_expect_her()
	var member: bool = Facts.has("gym.member")
	entries.append([GymReception.clock(), "", "0065" if member else "guest", ""])
	fact("gym_sign_in")
	_write()
	var line := mini(entries.size(), LINES) - 1
	sound("pen_scratch", Vector3(-0.15, 0.04, 0), -8.0)
	var home := _pen.transform
	_pen.rotation = Vector3(0.5, 0, -0.5)
	for i: int in 4:
		entries.back()[1] = "You".left(i)
		_write()
		_pen.position = Vector3(-0.145 + i * 0.016, 0.095, -TOP + line * STEP - 0.04)
		await get_tree().create_timer(0.16, false).timeout
	_pen.transform = home
	_busy = false
	_station.say_hint("[Esc]  Step back")


func _her_line_waits() -> bool:
	return not entries.is_empty() and entries.back()[1] == IVY


## Her line is always the last one before the player's.
func _expect_her() -> void:
	if not _her_line_waits():
		entries.append([GymReception.clock(-1), IVY, "0064", ""])
	entries.back()[0] = GymReception.clock(-1)
	if entries.size() > 60:
		entries = entries.slice(-LINES - 4)


func _write() -> void:
	var shown := entries.slice(-LINES)
	for i: int in 4:
		var plain := PackedStringArray()
		var hers := PackedStringArray()
		for entry: Array in shown:
			plain.append("" if entry[1] == IVY else String(entry[i]))
			hers.append(String(entry[i]) if entry[1] == IVY else "")
		_columns[i].text = "\n".join(plain)
		_hers[i].text = "\n".join(hers)


func _column(i: int, color: Color) -> Label3D:
	var label := words("", 0.019, Vector3([-0.25, -0.19, -0.077, -0.04][i], 0.0352, -TOP - 0.0125), color, "hand")
	label.rotation.x = -PI / 2.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# The font's own line height, brought to the ruled lines
	label.line_spacing = STEP / label.pixel_size - Lettering.font("hand").get_height(64)
	label.visibility_range_end = 5.0
	return label
