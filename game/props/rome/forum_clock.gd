class_name RomeForumClock
extends Prop
## A public water clock. Water let down into the jar lifts a float, the float carries a
## pointer up the hours, and at three it strikes. It has never been known to do four.

const JAR := Vector3(-0.12, 0.555, 0)
const TALL := 1.08
const HOURS: Array[String] = ["I", "II", "III", "IIII", "V", "VI"]
const HOUR_TALL := 0.17
const THREE := 3.0

## The hour the water has reached.
var hour := 0.6
var running := false
var strikes := 0

var _water: MeshInstance3D
var _float: Node3D
var _tap: Interactable
var _drip: AudioStreamPlayer3D
var _hammer: Node3D


func _ready() -> void:
	remember()
	cylinder(0.128, 1.12, JAR + Vector3(0, 0.55, 0), "#a9c4c4 r0.06 a0.16")
	_water = cylinder(0.12, 1.0, JAR, "#46707c r0.06 a0.72")
	_float = pivot(JAR)
	cylinder(0.075, 0.035, Vector3(0, 0.0, 0), "#6b4a2f r0.75", _float)
	cylinder(0.005, 0.16, Vector3(0, 0.09, 0), "#b8923f r0.35 m0.9", _float)
	box(Vector3(0.36, 0.008, 0.008), Vector3(0.18, 0.165, 0), "#b8923f r0.35 m0.9", _float)
	box(Vector3(0.008, 0.008, 0.07), Vector3(0.355, 0.165, -0.03), "#8a1f1c r0.5", _float)
	var board := BowlingAssembly.new()
	for i: int in HOURS.size():
		board.text(HOURS[i], 0.075, Vector3(0.25, _height(i + 1.0) + 0.165, -0.058), "#7a1d18 r0.7" if i == 2 else "#2a211b r0.8", "serif_bold")
		board.box(Vector3(0.03, 0.004, 0.002), Vector3(0.163, _height(i + 1.0) + 0.165, -0.059), "#2a211b r0.8")
	part(board.build(), Vector3.ZERO)
	_hammer = pivot(Vector3(-0.38, 2.36, -0.06))
	box(Vector3(0.012, 0.012, 0.012), Vector3(0.075, 0, 0), "#7a5a30 r0.42 m0.85", _hammer)
	tube([Vector3.ZERO, Vector3(0.07, 0, 0)], 0.004, "#7a5a30 r0.42 m0.85", _hammer)
	_drip = loop("loop_rome_forum_water", JAR + Vector3.UP, -10.0, 9.0)
	_tap = handle("", Vector3(0.7, 0.9, 0.36), Vector3(0, 1.3, 0), func(_player: Player) -> void:
		sound("click", Vector3(0, 1.8, 0), -10.0, 0.7)
		if hour >= THREE:
			hour = 0.0
			sound("hotel_splash", JAR, -10.0, 0.8)
			_show()
		else:
			_run(not running))
	_run(false)


func capture() -> Dictionary:
	return {"hour": hour, "strikes": strikes}


func restore(state: Dictionary) -> void:
	hour = clampf(float(state.get("hour", hour)), 0.0, THREE)
	strikes = int(state.get("strikes", 0))
	_run(false)


func _height(at: float) -> float:
	return JAR.y + 0.03 + at * HOUR_TALL - 0.09


func _run(now: bool) -> void:
	running = now
	set_process(now)
	if now:
		_drip.play()
	else:
		_drip.stop()
	_show()


func _process(delta: float) -> void:
	hour = minf(hour + delta * 0.42, THREE)
	if hour >= THREE:
		_run(false)
		_strike()
	else:
		_show()


func _strike() -> void:
	strikes += 1
	for i: int in 3:
		if not is_inside_tree():
			return
		var swing := create_tween()
		swing.tween_property(_hammer, "rotation:z", 0.5, 0.12)
		swing.tween_property(_hammer, "rotation:z", 0.0, 0.06)
		await get_tree().create_timer(0.18, false).timeout
		sound("rome_forum_strike", Vector3(-0.2, 2.35, 0), -3.0)
		await get_tree().create_timer(1.3, false).timeout
	Captions.say(self, "“The clock hath stricken three.”" if strikes == 1 else "Three. It is always three.", 3.5)
	var rome := Rome.of(self)
	if rome != null:
		rome.tell(&"clock_struck", {"hour": 3})


func _show() -> void:
	var deep := maxf(_height(hour) - JAR.y, 0.01)
	_water.scale.y = deep
	_water.position.y = JAR.y + deep / 2.0
	_float.position.y = JAR.y + deep
	_tap.prompt = "Pour the hours back" if hour >= THREE else "Stop the water" if running else "Let the water down"
