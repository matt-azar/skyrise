extends Prop
## A little chrome selector for a booth's table. Its pages list the records, and
## what is chosen here plays on the lounge's jukebox.

const ROWS := 4
const HINT := "[A] [D]  Turn the page      [W] [S]  Choose      [Space]  Play"
const PAGE := Vector2(0.19, 0.17)

var chosen := 0

var _station: PropStation
var _cards: JukeboxCards
var _leaf: Node3D
var _jukebox: Jukebox
var _bulb: MeshInstance3D
var _turning: Tween


func _ready() -> void:
	_cards = JukeboxCards.new()
	_cards.columns = 1
	_cards.rows = ROWS
	_leaf = pivot(Vector3(0, 0.206, 0.0335))
	var sheet := QuadMesh.new()
	sheet.size = PAGE
	sheet.material = _cards.on_a_screen(self, Vector2i(512, 456))
	part(sheet, Vector3(0, -PAGE.y / 2.0, 0), _leaf)
	# Brass rings the pages turn on, and a knob to turn them with.
	for x: float in [-0.06, 0.0, 0.06]:
		cylinder(0.007, 0.006, Vector3(x, 0.208, 0.036), "#b08a3c r0.28 m1").rotation.z = PI / 2.0
	cylinder(0.011, 0.018, Vector3(0.123, 0.12, -0.015), "#efe2c6 r0.4").rotation.z = PI / 2.0
	_bulb = ball(0.012, Vector3(0, 0.222, 0.026), "#ffb469 g1.6")
	_station = station("Choose a record", HINT, Vector3(0.27, 0.33, 0.16), Vector3(0, 0.165, 0), Vector3(0, 0.2, 0.4), Vector3(0, 0.135, 0.02))
	_station.field_of_view = 50.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show)
	_station.finished.connect(_show)
	FloorManager.when_complete(_find)


func _find() -> void:
	_jukebox = get_tree().get_first_node_in_group(Jukebox.GROUP) as Jukebox
	if _jukebox != null:
		_jukebox.changed.connect(_show)
	_show()


func _on_pressed(event: InputEvent) -> void:
	var count := JukeboxCards.records().size()
	if event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		var pages := ceili(float(count) / ROWS)
		var way := 1 if event.is_action_pressed(&"right") else -1
		_open(posmod(floori(float(chosen) / ROWS) + way, pages) * ROWS)
	elif event.is_action_pressed(&"forward") or Jukebox.clicked(event, MOUSE_BUTTON_WHEEL_UP):
		_open(posmod(chosen - 1, count))
	elif event.is_action_pressed(&"back") or Jukebox.clicked(event, MOUSE_BUTTON_WHEEL_DOWN):
		_open(posmod(chosen + 1, count))
	elif event.is_action_pressed(&"fire") or Jukebox.clicked(event, MOUSE_BUTTON_LEFT):
		sound(Jukebox.SOUND + "select", Vector3(0, 0.1, 0.04), -12.0, 1.15)
		if _jukebox == null:
			_station.say_hint("It isn't connected to anything.")
		elif _jukebox.select(chosen):
			_station.say_hint("%s is lined up.      %s" % [_jukebox.title(chosen), HINT])


## Goes to a record, turning the page if it is on another one.
func _open(record: int) -> void:
	chosen = record
	var first := floori(float(chosen) / ROWS) * ROWS
	if first == _cards.first:
		_show()
		return
	sound(Jukebox.SOUND + "flip", Vector3(0, 0.15, 0.04), -14.0)
	if _turning != null:
		_turning.kill()
	_turning = create_tween()
	_turning.tween_property(_leaf, ^"rotation:x", -1.5, 0.11).set_ease(Tween.EASE_IN)
	_turning.tween_callback(func() -> void:
		_cards.first = first
		_show())
	_turning.tween_property(_leaf, ^"rotation:x", 0.0, 0.16).set_ease(Tween.EASE_OUT)


func _show() -> void:
	_cards.lit = _jukebox != null
	_bulb.visible = _cards.lit
	if _jukebox != null:
		_cards.lamps = _jukebox.lamps()
	_cards.marked = chosen if _station.in_use() else -1
	if _cards.marked >= 0 and not _cards.lamps.has(chosen):
		_cards.lamps[chosen] = JukeboxCards.Lamp.SELECTED
	_cards.refresh()
