extends Prop
## A mantel clock that keeps time only while nobody is looking at it. The hands
## start at ten past ten, as they do in pictures of clocks.

const FACE := Vector3(0, 0.235, 0.062)
const FAST := 30.0 # Minutes on the dial for each real one.
const LINES: Array[String] = ["Stopped. It was going until you looked.", "It is waiting for you to finish.", "The hands are not where you left them."]

var minutes := 610.0
var is_going := false

var _hour: Node3D
var _minute: Node3D
var _tick: AudioStreamPlayer3D
var _wait := 0.0
var _looks := 0


func _ready() -> void:
	remember()
	_hour = pivot(FACE)
	_minute = pivot(FACE + Vector3(0, 0, 0.002))
	box(Vector3(0.007, 0.04, 0.0015), Vector3(0, 0.017, 0), "#22262a r0.4", _hour)
	box(Vector3(0.005, 0.062, 0.0015), Vector3(0, 0.027, 0), "#22262a r0.4", _minute)
	for i: int in 12:
		var mark := box(Vector3(0.003, 0.011 if i % 3 == 0 else 0.006, 0.001), FACE + Vector3(sin(TAU * i / 12.0), cos(TAU * i / 12.0), 0) * 0.064 - Vector3(0, 0, 0.002), "#22262a r0.4")
		mark.rotation.z = -TAU * i / 12.0
	_tick = loop("loop_white_room_suite_clock", FACE, -14.0, 7.0)
	handle("Look at the clock", Vector3(0.24, 0.42, 0.18), Vector3(0, 0.21, 0), func(_player: Player) -> void:
		Captions.say(self, "%s %s" % [_told(), LINES[_looks % LINES.size()]])
		_looks += 1)
	_show()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.1
		var room := WhiteRoom.of(self)
		_go(room != null and not room.is_watched(to_global(FACE)))
	if is_going:
		minutes = fposmod(minutes + delta / 60.0 * FAST, 720.0)
		_show()


func _go(now: bool) -> void:
	if now == is_going:
		return
	is_going = now
	if now:
		_tick.play()
	else:
		_tick.stop()


func _told() -> String:
	var hour := int(minutes / 60.0)
	return "%d:%02d." % [12 if hour == 0 else hour, int(minutes) % 60]


func _show() -> void:
	_hour.rotation.z = -TAU * minutes / 720.0
	_minute.rotation.z = -TAU * fposmod(minutes, 60.0) / 60.0


func capture() -> Variant:
	return minutes


func restore(state: Variant) -> void:
	minutes = float(state)
	_show()
