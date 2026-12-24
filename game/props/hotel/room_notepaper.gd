class_name HotelNotepaper
extends Prop
## Hotel notepaper and a pen. The player can leave one of three short notes for
## the maid, who answers under it once they have been away or asleep.

const CHOICES: Array[String] = ["Please bring an extra pillow.", "What time is breakfast?", "Could the window be fixed? It sticks."]
const AWAY := 9.0
const PAPER := Vector3(0.15, 0.004, 0.2)

@export var room := ""

var written := -1
var answered := false

var _station: PropStation
var _read: Interactable
var _lines: MeshInstance3D
var _reply: MeshInstance3D
var _waiting: Timer


func _ready() -> void:
	remember()
	_lines = part(_scribble("note", -0.045, 2, "#25356b"), Vector3.ZERO)
	_reply = part(_scribble("reply", 0.02, 1, "#6b1c1c"), Vector3.ZERO)
	_station = station("Write a note", "", Vector3(0.17, 0.03, 0.22), Vector3(0, 0.015, 0), Vector3(0, 0.42, 0.2), Vector3(0, 0, 0))
	_station.set_process(false)
	_station.began.connect(func() -> void:
		_station.say_hint("[1] [2] [3]  Write")
		Captions.offer(self, CHOICES))
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var choice := Captions.picked(event)
		if choice >= 0 and choice < CHOICES.size():
			_station.leave()
			_write(choice))
	_read = handle("Read the note", Vector3(0.17, 0.03, 0.22), Vector3(0, 0.015, 0), func(player: Player) -> void:
		HotelParts.read(self, player, "hotel_rooms/note_%d%s" % [written + 1, "_reply" if answered else ""], Vector3(0, 0.02, 0)))
	_show()
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"slept" and String(about.get("room", "")) == room:
				_answer())


func capture() -> Variant:
	return [written, answered]


func restore(saved: Variant) -> void:
	written = int((saved as Array)[0])
	answered = bool((saved as Array)[1]) or written >= 0 # They left the floor.
	_show()


func _write(choice: int) -> void:
	written = choice
	answered = false
	sound("hotel_pen", Vector3.ZERO, -8.0)
	_show()
	if _waiting == null:
		_waiting = Timer.new()
		_waiting.wait_time = 5.0
		_waiting.timeout.connect(func() -> void:
			var player := get_tree().get_first_node_in_group(&"player") as Player
			if player == null or player.global_position.distance_to(global_position) > AWAY:
				_answer())
		add_child(_waiting)
	_waiting.start()


func _answer() -> void:
	if written < 0 or answered:
		return
	var hotel := Hotel.of(self)
	if hotel != null and hotel.is_watched(global_position) and not _is_asleep():
		return
	answered = true
	if _waiting != null:
		_waiting.stop()
	_show()


func _is_asleep() -> bool:
	return get_tree().get_first_node_in_group(&"player") != null and (get_tree().get_first_node_in_group(&"player") as Player).frozen


func _show() -> void:
	_lines.visible = written >= 0
	_reply.visible = answered
	HotelParts.allow(_station, written < 0)
	HotelParts.allow(_read, written >= 0)


## Handwriting as it looks from standing height.
func _scribble(id: String, z: float, rows: int, ink: String) -> ArrayMesh:
	return HotelParts.shared("scribble " + id, func() -> Array:
		var parts: Array = []
		for row: int in rows:
			var path: Array[Vector3] = []
			for i: int in 26 - row * 8:
				path.append(Vector3(-0.055 + i * 0.0042, 0.0056, z + row * 0.02 + [0.003, -0.004, 0.002, -0.002, 0.004][(i * 3 + row) % 5]))
			parts.append(HotelParts.tube(path, 0.0006, ink))
		return parts)
