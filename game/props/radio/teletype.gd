extends Prop
## A wire machine. It types bulletins letter by letter on paper that climbs out
## of it, by itself now and then, and rings before an urgent one.

const ROW := 0.0125
const WIDTH := 0.2
const FEED := Vector3(0, 1.03, 0.02)
const LEAN := -0.38
const STRAIGHT := 0.31
const CURL := 0.045
const LONGEST := 0.62
const LETTERS_A_SECOND := 17.0
const HINT := "[Space]  Call for news      [F]  Tear it off"

## The bulletins this machine gives, from `first` and counting `count`.
@export var first := 1
@export var count := 8
@export var by_itself := false
@export var plate := "CITY WIRE"

var waiting: Array[int] = []
var printing := 0

var _next := 0
var _station: PropStation
var _keys: Interactable
var _sheet: Node3D
var _paper: MeshInstance3D
var _above: Label3D
var _typed: Label3D
var _head: Node3D
var _light: MeshInstance3D
var _clatter: AudioStreamPlayer3D
var _rest: Timer
var _rows: Array[String] = []
var _length := LONGEST
var _queue := ""
var _due := 0.0
var _slide := 1.0


func _ready() -> void:
	remember()
	add_to_group(RadioNews.WATCHED)
	_sheet = pivot(FEED)
	_sheet.rotation.x = LEAN
	_paper = part(RadioNews.ribbon(_path(), WIDTH), Vector3.ZERO, _sheet)
	_above = RadioNews.lettering(_sheet, ROW, Vector3(-WIDTH / 2.0 + 0.01, ROW, 0.0015))
	_typed = RadioNews.lettering(_sheet, ROW, Vector3(-WIDTH / 2.0 + 0.01, 0, 0.0015))
	_head = pivot(FEED + Vector3(0, -0.004, 0.012))
	rounded(Vector3(0.022, 0.026, 0.02), 0.004, Vector3.ZERO, "metal_dark", _head)
	box(Vector3(0.004, 0.014, 0.004), Vector3(0, 0.014, 0.006), "chrome", _head)
	_light = ball(0.011, Vector3(0.2, 0.985, 0.225), "#5a3a10 r0.3")
	words(plate, 0.024, Vector3(0, 0.735, 0.262), Color("e8dcc0"), "sign")
	words("NEWS WAITING", 0.008, Vector3(0.2, 0.965, 0.238), Color("e8dcc0"), "sign").rotation.x = -0.5
	var middle := FEED + Vector3(0, 0.15, -0.06)
	var focus := FEED + Basis(Vector3.RIGHT, LEAN) * Vector3(0, 0.13, 0)
	_station = station("Read the wire", HINT, Vector3(0.36, 0.36, 0.2), middle,
			focus + Basis(Vector3.RIGHT, LEAN) * Vector3(0, 0.02, 0.36), focus)
	_station.pressed.connect(_on_pressed)
	_keys = handle("Call for news", Vector3(0.46, 0.12, 0.2), Vector3(0, 0.87, 0.3), func(player: Player) -> void:
		if printing == 0 and not waiting.is_empty():
			tear(player)
		else:
			call_for_news())
	_clatter = loop("loop_radio_teletype", FEED, -9.0, 13.0)
	_rest = Timer.new()
	_rest.one_shot = true
	add_child(_rest)
	_rest.timeout.connect(func() -> void:
		if waiting.size() < 2 and printing == 0:
			call_for_news()
		_rest.start(randf_range(80, 150)))
	if by_itself:
		_rest.start(randf_range(25, 45))
	for line: String in RadioNews.data().old_wire:
		_rows.append(line.left(RadioNews.COLUMNS))
		_rows.append(" ")
	_refresh()
	set_process(false)


func room_says() -> String:
	return "wire" if printing > 0 or not waiting.is_empty() else ""


## Prints the next bulletin. Does nothing while one is being printed.
func call_for_news() -> void:
	if printing > 0:
		return
	printing = first + _next
	_next = (_next + 1) % count
	var facts: Dictionary = RadioNews.data().bulletins[printing - 1]
	var now := Time.get_time_dict_from_system()
	var text := "\nNW%03d  %d:%02d%s  %s\n\n" % [printing, (int(now.hour) + 11) % 12 + 1, now.minute, "A" if now.hour < 12 else "P", facts.slug]
	text += "\n".join(RadioNews.rows(Voice.text_of(facts.line).to_upper())) + "\n\n            -30-\n\n"
	_queue = text
	_due = -0.5
	_keys.prompt = "Call for news"
	sound("radio_tape_button", FEED, -10.0)
	if facts.urgent:
		_due = -1.9
		sound("radio_wire_bell", Vector3(0, 0.9, 0), -2.0)
		_light.mesh.surface_set_material(0, Blocks.material("#ff3018 g3"))
	set_process(true)


## Gives the newest bulletin to the player and leaves the paper short.
func tear(player: Player) -> void:
	if printing > 0 or waiting.is_empty():
		return
	var held := RadioNews.bulletin(waiting.back())
	waiting.clear()
	sound("radio_tear", FEED, -6.0)
	_rows.clear()
	_length = 0.05
	_refresh()
	_station.leave()
	Hands.of(player).take(held)


func capture() -> Variant:
	return {"next": _next, "waiting": waiting if printing == 0 else waiting + [printing], "rows": _rows, "length": _length}


func restore(state: Variant) -> void:
	_next = int(state.next) % count
	waiting.assign((state.waiting as Array).map(func(n: Variant) -> int: return int(n)))
	_rows.assign(state.rows)
	_length = float(state.length)
	_refresh()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if event.is_action_pressed(&"fire"):
		call_for_news()
	elif key != null and key.pressed and key.physical_keycode == KEY_F or event.is_action_pressed(&"extra"):
		tear(_station.player)


func _process(delta: float) -> void:
	_slide = minf(_slide + delta * 9.0, 1.0)
	_above.position.y = ROW * _slide
	_due += delta * (LETTERS_A_SECOND if _due >= 0.0 else 1.0)
	if _due > 0.0 and not _clatter.playing:
		_clatter.play(randf() * 3.0)
	while _due >= 1.0 and not _queue.is_empty():
		_due -= 1.0
		var letter := _queue[0]
		_queue = _queue.substr(1)
		if letter == "\n":
			_feed()
			_due -= 3.0 / LETTERS_A_SECOND
			break
		_typed.text += letter
		_head.position.x = -WIDTH / 2.0 + 0.01 + _typed.font.get_string_size(_typed.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x * _typed.pixel_size
	if _queue.is_empty() and _slide >= 1.0:
		waiting.append(printing)
		printing = 0
		_clatter.stop()
		sound("radio_line_feed", FEED, -8.0, 0.8)
		_refresh()
		set_process(false)


func _feed() -> void:
	sound("radio_line_feed", FEED, -14.0, randf_range(0.97, 1.03))
	_rows.append(_typed.text if not _typed.text.is_empty() else " ")
	_typed.text = ""
	_head.position.x = -WIDTH / 2.0 + 0.01
	_slide = 0.0
	_length = minf(_length + ROW, LONGEST)
	_draw_paper()


func _draw_paper() -> void:
	_paper.mesh = RadioNews.ribbon(_path(), WIDTH)
	# Only rows on the flat front of the paper show. The rest have gone over the top.
	var room := int((minf(_length, STRAIGHT) - 0.01) / ROW)
	while _rows.size() > room:
		_rows.pop_front()
	_above.text = "\n".join(_rows)


func _refresh() -> void:
	_draw_paper()
	var ready := not waiting.is_empty()
	_light.mesh.surface_set_material(0, Blocks.material("#ffb04a g2.5" if ready else "#5a3a10 r0.3"))
	_keys.prompt = "Tear off the bulletin" if ready else "Call for news"


## Up from the rollers, over, and down behind.
func _path() -> PackedVector3Array:
	var path := PackedVector3Array([Vector3(0, -0.03, 0)])
	path.append(Vector3(0, minf(_length, STRAIGHT), 0))
	var over := minf(_length - STRAIGHT, CURL * 2.9)
	if over > 0.0:
		for i: int in 9:
			var turn := over / CURL * (i + 1) / 9.0
			path.append(Vector3(0, STRAIGHT + CURL * sin(turn), -CURL + CURL * cos(turn)))
		var hang := _length - STRAIGHT - over
		if hang > 0.001:
			path.append(path[-1] + (path[-1] - path[-2]).normalized() * hang)
	return path
