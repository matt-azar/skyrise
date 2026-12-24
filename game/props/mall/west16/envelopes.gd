extends Prop
## Pictures nobody has come back for, by name.

const Squash := preload("res://game/props/mall/west16/squash.gd")
const Photos := preload("res://game/props/mall/west16/photos.gd")
## [name, what the slip says, which picture, what to say when it is opened]
const WAITING: Array[Array] = [
	["ABERNATHY, R.", "24 prints, matte. Paid.", 0, "Twenty-four thumbs. The house looks nice."],
	["COLE, D.", "Rush. Rush. Rush.", 3, "It is very dark in all of them. In the last one there is a door."],
	["DOG", "Name given as 'dog'.", 4, "He would not stay."],
	["FLOOR 13", "Return to sender.", 9, "No such floor. It is a good likeness."],
	["GOOSE SOCIETY", "17 enlargements, please.", 7, "Seventeen geese. No. The same goose."],
	["IVY", "Hold until she is older.", 5, "Candles, already lit. The table is set for one."],
	["LOVELACE, T.", "Reprints of reprints.", 2, "A flash in a mirror. Nobody is holding it."],
	["MAINTENANCE", "For the report.", 1, "Forty ceilings. He has circled one tile in red."],
	["OLD CUSTOMER", "We forgot to ask.", 8, "One seat was taken."],
	["PRUITT, SAL", "Holiday, two weeks.", 6, "He never left the escalator."],
	["TENANTS, VARIOUS", "Left in the elevator.", 10, "Taken from the roof, straight down. Nice and sharp."],
	["YOU?", "Name was smudged.", 11, "A chair, facing a wall. You don't remember this one."],
]

var at := 0
var is_open := false

var _station: PropStation
var _packet: Node3D
var _name: Label3D
var _slip: Label3D
var _sheet: ShaderMaterial
var _print: MeshInstance3D


func _ready() -> void:
	_packet = pivot(Vector3(0, 1.24, 0.3))
	_packet.rotation.x = -0.3
	box(Vector3(0.24, 0.17, 0.01), Vector3.ZERO, "#f0b040 r0.7", _packet)
	box(Vector3(0.2, 0.075, 0.001), Vector3(0, 0.018, 0.0055), "#f8f2dc r0.8", _packet)
	box(Vector3(0.24, 0.026, 0.0105), Vector3(0, -0.055, 0.0002), "#d04030 r0.7", _packet)
	Squash.parts(_packet)
	_name = words("", 0.026, Vector3(0, 0.034, 0.0068), Color("26282e"), "typed", _packet)
	_slip = words("", 0.02, Vector3(0, 0.0, 0.0068), Color("25356b"), "hand", _packet)
	_sheet = Photos.paper()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.21, 0.1575)
	quad.material = _sheet
	_print = part(quad, Vector3(0, 0.0, -0.004), _packet)
	_print.hide()
	_station = station("Look through the envelopes", "[A] [D]  Next name      [Space]  Open it      [Esc]  Leave", Vector3(1.5, 1.2, 0.2), Vector3(0, 1.3, 0.2), Vector3(0, 1.38, 0.72), Vector3(0, 1.27, 0.25))
	_station.pressed.connect(_on_key)
	_station.finished.connect(func() -> void: _open(false))
	_show()


func turn(step: int) -> void:
	_open(false)
	at = posmod(at + step, WAITING.size())
	sound("mall_flip", Vector3(0, 1.2, 0.3), -8.0, randf_range(1.0, 1.15))
	_show()
	_packet.position.y = 1.19
	create_tween().tween_property(_packet, "position:y", 1.24, 0.14)


func _open(now: bool) -> void:
	if now == is_open or not is_inside_tree():
		return
	is_open = now
	_print.show()
	var slide := create_tween().set_trans(Tween.TRANS_SINE)
	slide.tween_property(_print, "position", Vector3(0, 0.13, -0.004) if now else Vector3(0, 0, -0.004), 0.25 if now else 0.1)
	if now:
		sound("page", Vector3(0, 1.2, 0.3), -6.0)
		Captions.say(self, WAITING[at][3], 5.0)
	else:
		slide.tween_callback(func() -> void: _print.visible = is_open)


func _on_key(event: InputEvent) -> void:
	if event.is_action_pressed(&"right", true):
		turn(1)
	elif event.is_action_pressed(&"left", true):
		turn(-1)
	elif event.is_action_pressed(&"fire"):
		_open(not is_open)


func _show() -> void:
	_name.text = WAITING[at][0]
	_slip.text = WAITING[at][1]
	Photos.put_stock(_sheet, WAITING[at][2])
