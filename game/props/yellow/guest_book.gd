extends YellowProp
## The guest book from the open house. The player can sign in.

const PAGE := Vector2(0.42, 0.28)
const BEFORE: Array[Array] = [
	["J. Marsh, leasing", "9:45", "5:00"], ["Mr. & Mrs. Oakes", "10:15", "10:40"], ["P. Lund, telephone co.", "11:00", "11:40"],
	["Dr. Pruitt", "1:10", "1:35"], ["Ivy", "2:05", "2:20"], ["K. Adler, survey", "3:00", "4:50"],
]

var signed := false
var time := "" # When the player signed.

var _sheet: SubViewport
var _ink: ShaderMaterial
var _station: PropStation


func _ready() -> void:
	remember()
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(1050, 700)
	_sheet.disable_3d = true
	add_child(_sheet)
	box(Vector3(0.45, 0.014, 0.31), Vector3(0, 0.007, 0), "#5a2a20 r0.6")
	box(Vector3(0.425, 0.018, 0.288), Vector3(0, 0.021, 0), "#e6dcc0 r0.95")
	_ink = YellowLook.paint(Color.WHITE, 0.0, 0.08, _sheet.get_texture())
	var quad := PlaneMesh.new()
	quad.size = PAGE
	quad.material = _ink
	part(quad, Vector3(0, 0.0308, 0))
	cylinder(0.004, 0.15, Vector3(0.25, 0.005, 0.02), "#1c2a48 r0.3").rotation = Vector3(PI / 2.0, 0.3, 0)
	_station = station("Sign the guest book", "[E]  Sign      [Esc]  Step away", Vector3(0.46, 0.08, 0.32), Vector3(0, 0.02, 0),
			Vector3(0, 0.46, 0.15), Vector3(0, 0.03, 0.0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
			sign_in())
	_write()


func sign_in() -> void:
	if signed:
		return
	signed = true
	var now := Time.get_time_dict_from_system()
	time = "%d:%02d" % [posmod(int(now.hour) - 1, 12) + 1, now.minute]
	sound("yellow_pencil", Vector3(0, 0.05, 0), -7.0)
	_write()


func capture() -> Variant:
	return [signed, time]


func restore(state: Variant) -> void:
	signed = bool(state[0])
	time = str(state[1])
	_write()


func _write() -> void:
	for old: Node in _sheet.get_children():
		old.queue_free()
	var page := ColorRect.new()
	page.color = Color("ece2c6")
	page.size = _sheet.size
	_sheet.add_child(page)
	_text(page, "OPEN HOUSE   Suite 1300", Vector2(50, 22), "serif_bold", 40, "3a2c1c")
	var columns: Array[float] = [50.0, 620.0, 830.0]
	for i: int in 3:
		_text(page, ["Name", "In", "Out"][i], Vector2(columns[i], 84), "serif", 26, "7a5a3a")
	var rows: Array[Array] = BEFORE.duplicate()
	if signed:
		rows.append(["Visitor", time, ""])
	for i: int in 11:
		var rule := ColorRect.new()
		rule.color = Color(0.45, 0.4, 0.55, 0.35)
		rule.position = Vector2(40, 166 + i * 50)
		rule.size = Vector2(970, 2)
		page.add_child(rule)
	for i: int in mini(rows.size(), 11):
		for j: int in 3:
			_text(page, rows[i][j], Vector2(columns[j] + (i * 37 % 11), 114 + i * 50), "hand", 46, "24305e")
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _text(to: Control, text: String, at: Vector2, font: String, points: int, ink: String) -> void:
	var made := Label.new()
	made.text = text
	made.position = at
	Lettering.apply(made, font, points, Color(ink))
	to.add_child(made)
