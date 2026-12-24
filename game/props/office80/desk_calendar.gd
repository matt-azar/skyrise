extends Prop
## A blotter, two pens, a nameplate, and a day calendar for October 1986. The
## pages after the seventeenth are filled in already.

const PAGE := Vector2(0.105, 0.118)
const DAYS: Array[String] = ["Wednesday", "Thursday", "Friday", "Saturday", "Sunday", "Monday", "Tuesday"]

var day := 17

var _station: PropStation
var _block: Node3D
var _front: Array = []
var _moving: Array = []
var _pens: Array[Node3D] = []


func _ready() -> void:
	remember()
	_block = pivot(Vector3(0.36, 0.028, 0.0))
	_block.rotation = Vector3(-0.62, -0.22, 0)
	var board := pivot(Vector3.ZERO, _block)
	Office80Brandt.clad(rounded(Vector3(PAGE.x + 0.014, PAGE.y + 0.012, 0.01), 0.003, Vector3(0, PAGE.y / 2.0, -0.0062), "trim", board))
	Office80Brandt.clad(rounded(Vector3(PAGE.x + 0.014, 0.01, 0.018), 0.003, Vector3(0, -0.005, 0.001), "trim", board))
	for side: float in [-1.0, 1.0]:
		var ring: Array[Vector3] = []
		for i: int in 11:
			var angle := TAU * i / 10.0
			ring.append(Vector3(side * 0.03, PAGE.y + sin(angle) * 0.008, cos(angle) * 0.008))
		tube(ring, 0.0011, "chrome", board)
	Office80Brandt.fuse(board)
	_front = _sheet()
	_moving = _sheet()
	(_moving[0] as Node3D).hide()
	_write(_front, day)
	var face := _block.transform * Vector3(0, PAGE.y * 0.5, 0)
	var out := _block.transform.basis * Vector3(0, 0, 1)
	_station = station("Read the calendar", "[A] [D] or wheel  Turn the page", Vector3(0.15, 0.12, 0.13), face, face + out * 0.25, face)
	_station.field_of_view = 45.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := Office80Brandt.step_of(event)
		if step == 0 and event.is_action_pressed(&"interact"):
			step = 1
		if step != 0:
			turn(step))
	var plate := pivot(Vector3(-0.02, 0.026, -0.190))
	plate.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.464)
	box(Vector3(0.28, 0.042, 0.002), Vector3.ZERO, Office80Brandt.PLAQUE, plate)
	words("HAROLD BRANDT", 0.0165, Vector3(0, 0.006, 0.0014), Office80Brandt.ENGRAVED, "serif_bold", plate).double_sided = false
	words("DIVISION MANAGER", 0.0085, Vector3(0, -0.011, 0.0014), Office80Brandt.ENGRAVED, "serif_bold", plate).double_sided = false
	for side: int in 2:
		var pen := pivot(Vector3(-0.335 + side * 0.05, 0.03, -0.09))
		pen.rotation = Vector3(0.55, 0, -0.25 + side * 0.5)
		_pen(pen)
		_pens.append(pen)
		handle("Take a pen", Vector3(0.04, 0.16, 0.04), Vector3(0, 0.08, 0), _take_pen.bind(pen), pen)


func capture() -> Variant:
	return day


func restore(state: Variant) -> void:
	day = clampi(int(state), 1, 31)
	_write(_front, day)


func turn(step: int) -> void:
	var next := clampi(day + step, 1, 31)
	if next == day:
		sound("office80_desk_card_flip", _block.position, -20.0, 0.7)
		return
	var old := day
	day = next
	var leaf := _moving[0] as Node3D
	leaf.show()
	_write(_moving, old if step > 0 else day)
	_write(_front, day if step > 0 else old)
	leaf.rotation.x = 0.0 if step > 0 else -2.7
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(leaf, "rotation:x", -2.7 if step > 0 else 0.0, 0.3)
	tween.tween_callback(func() -> void:
		leaf.hide()
		_write(_front, day))
	sound("page", _block.position, -10.0, randf_range(1.05, 1.2))
	if day == 18 and step > 0:
		Facts.put("office80.read_ahead")


## A page hung from the rings: the node, then weekday, number, month and note.
func _sheet() -> Array:
	var leaf := pivot(Vector3(0, PAGE.y, 0), _block)
	var middle := Vector3(0, -PAGE.y / 2.0 + 0.002, 0.0)
	box(Vector3(PAGE.x, PAGE.y - 0.004, 0.0004), middle, "#f3eddd r0.9", leaf)
	box(Vector3(PAGE.x - 0.012, 0.0008, 0.0002), Vector3(0, -0.0512, 0.0004), "#7a2a22 r0.9", leaf)
	for i: int in 4: # Printed lines to write on.
		box(Vector3(PAGE.x - 0.012, 0.0003, 0.0002), Vector3(0, -0.066 - i * 0.013, 0.0003), "#b8c0c4 r0.9", leaf)
	Office80Brandt.fuse(leaf)
	var made: Array = [leaf]
	for row: Array in [["serif_bold", 0.010, -0.0428, Office80Brandt.INK], ["serif_bold", 0.028, -0.0255, Color("7a2a22")], ["typed", 0.0052, -0.0085, Office80Brandt.INK], ["hand", 0.0118, -0.0815, Office80Brandt.HAND]]:
		var line := words("", row[1], Vector3(0, row[2], 0.0008), row[3], row[0], leaf)
		line.double_sided = false
		made.append(line)
	var note := made[4] as Label3D
	note.width = (PAGE.x - 0.010) / note.pixel_size
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.line_spacing = -14.0
	return made


func _write(leaf: Array, which: int) -> void:
	(leaf[1] as Label3D).text = DAYS[(which - 1) % 7]
	(leaf[2] as Label3D).text = str(which)
	(leaf[3] as Label3D).text = "OCTOBER 1986"
	(leaf[4] as Label3D).text = Office80Brandt.data().days[which - 1]


func _pen(home: Node3D) -> void:
	lathe([Vector2(0, 0), Vector2(0.002, 0.004), Vector2(0.0045, 0.02), Vector2(0.0048, 0.07), Vector2(0.0036, 0.13), Vector2(0, 0.145)], Vector3.ZERO, "#141210 r0.15", home)
	cylinder(0.0051, 0.004, Vector3(0, 0.05, 0), Office80Brandt.BRASS, home)
	cylinder(0.0052, 0.002, Vector3(0, 0.058, 0), Office80Brandt.BRASS, home)
	Office80Brandt.fuse(home)


func _take_pen(player: Player, pen: Node3D) -> void:
	if Hands.has(self, "office80_pen"):
		Hands.of(player).discard()
		for other: Node3D in _pens:
			other.show()
		return
	if not pen.visible:
		return
	pen.hide()
	var held := Held.new(&"office80_pen", "Brandt's pen", Vector3(0.012, 0.012, 0.15))
	var shape := pivot(Vector3(0, 0.006, 0.07), held)
	shape.rotation.x = -PI / 2.0
	_pen(shape)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.4, 0)), Vector3(0.13, -0.16, -0.36))
	held.verb = "Write on your hand"
	var lines: Array[String] = ["You write: milk.", "You write: 5:06.", "You write: call home. The number won't come.", "You write your name. It is already there.", "The pen is dry. Your hand says so."]
	held.on_use = func(by: Player) -> void:
		var number := int(held.data.get("times", 0))
		held.data["times"] = number + 1
		Sounds.play(by.camera, "page", Vector3(0, -0.1, -0.3), -20.0, 1.5)
		Captions.say(by, lines[number % lines.size()])
	sound("click", pen.position, -14.0, 1.6)
	Hands.of(player).take(held)
