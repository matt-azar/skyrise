extends Prop
## A stock ticker under glass. It prints a price now and then while
## someone is about, and its tape can be read.

const LINES: Array[String] = [
	"ALDINE  80  UNCH", "HALLAM  12 1/4  - 1/8", "BOREAL  41 1/2  + 1/4", "COPPER  9 1/8", "HALCYON  17  - 3/4", "WHEAT  DEC  58 1/4", "TOWER REALTY  79 1/2", "VOLUME  1,120,000", "COTTON  JAN  6.21", "HALLAM  12 3/8  + 1/8",
]
const SHOWN := 13

var _wheels: Array[Node3D] = []
var _tape: Label3D
var _line := 0
var _text := ""
var _place := 0.0
var _running := false


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var wheel := pivot(Vector3(side * 0.022, 1.12, 0.01))
		var disc := cylinder(0.034, 0.012, Vector3.ZERO, "#2a2b2a r0.4 m0.6", wheel)
		disc.rotation.z = PI / 2.0
		for i: int in 8:
			box(Vector3(0.0135, 0.004, 0.071), Vector3.ZERO, "pent_brass", wheel).rotation.x = i * PI / 8.0
		_wheels.append(wheel)
	_tape = words("", 0.017, Vector3(0, 1.0735, 0.128), Color("2a2622"), "typed")
	_tape.rotation.x = -0.5
	_text = "        " + LINES[0] + "     "
	_place = float(_text.length() - SHOWN)
	_show()
	handle("Read the tape", Vector3(0.3, 0.38, 0.3), Vector3(0, 1.13, 0.02), func(_player: Player) -> void:
		Captions.say(self, LINES[_line]))
	var timer := Timer.new()
	timer.wait_time = 38.0
	timer.autostart = true
	timer.timeout.connect(_on_time)
	add_child(timer)
	set_process(false)


func _on_time() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and player.global_position.distance_to(global_position) < 13.0:
		run()


func run() -> void:
	if _running:
		return
	_running = true
	_line = (_line + 1) % LINES.size()
	_text = _text.right(SHOWN) + "   " + LINES[_line] + "     "
	_place = 0.0
	sound("penthouse_study_ticker", Vector3(0, 1.1, 0), -13.0)
	set_process(true)


func _process(delta: float) -> void:
	_place += delta * (_text.length() - SHOWN) / 2.4
	for i: int in 2:
		_wheels[i].rotate_x(delta * (9.0 + i * 5.0) * (1.0 if fmod(_place, 3.0) < 1.6 else -1.0))
	if _place >= _text.length() - SHOWN:
		_place = float(_text.length() - SHOWN)
		_running = false
		set_process(false)
	_show()


func _show() -> void:
	_tape.text = _text.substr(floori(_place), SHOWN)
