extends Prop
## Digital watches in a lit case. The buttons all work, all at once.

const MODES: Array[String] = ["time", "seconds", "date", "stopwatch"]

var mode := 0

var _faces: Array[Label3D] = []
var _next := 0.0
var _began := 0


func _ready() -> void:
	for row: int in 2: # One label a row, spaced to land on the watches.
		var label := words("", 0.03, Vector3(0, 1.0135 + row * 0.055, 0.075 - row * 0.15), Color("182018"), "terminal")
		label.rotation.x = -PI / 2.0 + 0.55
		label.visibility_range_end = 6.0
		_faces.append(label)
	handle("Press all the buttons", Vector3(1.0, 0.2, 0.42), Vector3(0, 1.05, 0), func(_player: Player) -> void:
		mode = (mode + 1) % MODES.size()
		_began = Time.get_ticks_msec()
		sound("mall_beep", Vector3(0, 1.05, 0), -8.0)
		_show())
	_show()


func _process(delta: float) -> void:
	_next -= delta
	if _next <= 0.0:
		_next = 0.1 if mode == 3 else 0.5
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player != null and player.global_position.distance_to(global_position) < 6.0:
			_show()


func _show() -> void:
	var now := Time.get_datetime_dict_from_system()
	var text := ""
	match MODES[mode]:
		"time":
			text = "%2d:%02d" % [(int(now.hour) + 11) % 12 + 1, now.minute]
		"seconds":
			text = "  :%02d" % now.second
		"date":
			text = "%2d-%02d" % [now.month, now.day]
		"stopwatch":
			var tenths := (Time.get_ticks_msec() - _began) / 100
			text = "%03d.%d" % [tenths / 10 % 1000, tenths % 10]
	for row: int in 2:
		_faces[row].text = "       ".join([text, text, text, text, text])
