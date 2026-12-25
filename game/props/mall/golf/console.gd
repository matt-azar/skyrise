extends Prop
## Ground control: a desk that runs the moving parts of the course, and a
## microphone that is already on.

const Course := preload("res://game/props/mall/golf/course.gd")
const Painter := preload("res://game/props/mall/golf/painter.gd")
const PARTS: Array[Array] = [["MILL", 2], ["MOON", 5], ["BRIDGE", 6], ["ROCKET", 7]]
const RATES: Array[Array] = [["AS BUILT", 1.0], ["QUICK", 1.8], ["LAZY", 0.55]]
const CALLS: Array[String] = ["keep_up", "lost_ball", "countdown", "closing", "behind_you"]

var set_to: Array[int] = [0, 0, 0, 0]

var _dials: Array[Node3D] = []
var _names: Array[Label3D] = []
var _voice: Voice
var _call := 0
var _lamps: MeshInstance3D
var _clock := 0.0


func _ready() -> void:
	remember()
	var p := Painter.new()
	p.rounded(Vector3(1.9, 0.72, 0.5), 0.04, Vector3(0, 0.36, -0.05), "#20164a")
	p.prism(PackedVector2Array([Vector2(-0.3, 0.7), Vector2(0.36, 0.7), Vector2(0.36, 0.76), Vector2(-0.1, 0.96), Vector2(-0.12, 1.5), Vector2(-0.3, 1.5)]), 1.9, Vector3(0, 0, 0), "#3a2c78", 0.9, Vector3(0, -90, 0))
	p.box(Vector3(1.92, 0.02, 0.012), Vector3(0, 0.6, 0.2), "#ff4fa8")
	p.box(Vector3(1.92, 0.02, 0.012), Vector3(0, 0.54, 0.2), "#35f0e4")
	# Three screens of numbers.
	for i: int in 3:
		p.rounded(Vector3(0.56, 0.42, 0.03), 0.02, Vector3(-0.61 + i * 0.61, 1.24, 0.11), "#0a1a18")
		p.rounded(Vector3(0.6, 0.46, 0.02), 0.02, Vector3(-0.61 + i * 0.61, 1.24, 0.107), "#8a90c8", 0.7)
	for i: int in 22:
		p.rounded(Vector3(0.028, 0.012, 0.028), 0.005, _on_desk(-0.86 + (i % 11) * 0.034, 0.02 + (i / 11) * 0.05), ["#ffb52e", "#ff4fa8", "#8dff4a", "#35f0e4"][(i * 7) % 4], 0.9, Vector3(23.5, 0, 0))
	p.lathe([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.05, 0.02), Vector2(0.0, 0.025)], _on_desk(0.78, 0.12), "#120c2c", 1.0, 16)
	p.tube([_on_desk(0.78, 0.12), _on_desk(0.78, 0.12) + Vector3(0, 0.16, 0.0), _on_desk(0.76, 0.12) + Vector3(0, 0.24, 0.07)] as Array[Vector3], 0.007, "#8a90c8", 0.8, 8)
	p.ball(Vector3(0.045, 0.045, 0.06), _on_desk(0.76, 0.12) + Vector3(0, 0.245, 0.09), "#ff7a50", 0.9, 12)
	part(p.commit(Painter.material()), Vector3.ZERO)
	for i: int in PARTS.size():
		var at := _on_desk(-0.34 + i * 0.25, 0.14)
		var dial := pivot(at)
		dial.basis = Basis(Vector3.RIGHT, deg_to_rad(23.5))
		var knob := pivot(Vector3.ZERO, dial)
		cylinder(0.045, 0.03, Vector3(0, 0.012, 0), "#8a4ae0 r0.4 g0.5", knob)
		box(Vector3(0.012, 0.012, 0.045), Vector3(0, 0.03, -0.022), "#ffffff g0.8", knob)
		_dials.append(knob)
		var title := words(PARTS[i][0], 0.026, Vector3(0, 0.012, -0.075), Color("ffd890"), "bold", dial)
		title.rotation.x = -PI / 2.0
		var state := words("", 0.022, Vector3(0, 0.012, 0.075), Color("9ff8f0"), "bold", dial)
		state.rotation.x = -PI / 2.0
		_names.append(state)
		var which := i
		handle("%s speed" % String(PARTS[i][0]).capitalize(), Vector3(0.2, 0.09, 0.2), at, func(_player: Player) -> void: turn_dial(which))
	handle("Make an announcement", Vector3(0.16, 0.34, 0.24), _on_desk(0.77, 0.1) + Vector3(0, 0.14, 0.04), func(_player: Player) -> void:
		sound("mall_golf_torch", Vector3(0.7, 1, 0.1), -6.0, 0.7)
		_voice.speak("mall_golf/" + CALLS[_call])
		_call = (_call + 1) % CALLS.size())
	for i: int in 3:
		var label := words(["", "", ""][i], 0.034, Vector3(-0.84 + i * 0.61, 1.24, 0.128), Color("62f08a"), "terminal")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.visibility_range_end = 9.0
		label.name = "Screen%d" % i
	words("GROUND CONTROL", 0.12, Vector3(0, 1.62, -0.0), Color("ff8fc0"), "round")
	_voice = Voice.add_to(self, Vector3(0, 2.6, 0.5), 2.0)
	_voice.earshot = 14.0
	_show.call_deferred()


func capture() -> Variant:
	return set_to


func restore(state: Variant) -> void:
	set_to.assign((state as Array).map(func(n: Variant) -> int: return int(n)))
	_show.call_deferred()


func turn_dial(which: int) -> void:
	set_to[which] = (set_to[which] + 1) % RATES.size()
	sound("switch", _dials[which].global_position - global_position, -8.0)
	_show()


## Where something lies on the sloping desk: across, and up from the front edge.
func _on_desk(x: float, up: float) -> Vector3:
	return Vector3(x, 0.765 + up * 0.435, 0.34 - up)


func _show() -> void:
	var course := Course.of(self)
	for i: int in PARTS.size():
		_dials[i].rotation.y = [0.0, -0.9, 0.9][set_to[i]]
		_names[i].text = RATES[set_to[i]][0]
		if course != null:
			course.set_rate(PARTS[i][1], RATES[set_to[i]][1])


func _process(delta: float) -> void:
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = 0.5
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > 8.0:
		return
	var course := Course.of(self)
	if course == null:
		return
	var now := Time.get_ticks_msec() / 1000
	(get_node(^"Screen0") as Label3D).text = "T+ %05d\nHOLES     9\nPAR      %d\nWIND      0" % [now, course.par()]
	(get_node(^"Screen1") as Label3D).text = "BRIDGE  %2d DEG\nROCKET %3d CM\nMOON   %s\nMILL    0 KW" % [
			rad_to_deg(course.lanes[6].bridge_angle()), course.lanes[7].rocket_height(course.lanes[7].clock) * 100.0, "FULL"]
	(get_node(^"Screen2") as Label3D).text = "HOLE NINE\nBALLS   %4d\nCUP       OK\nLIGHTS    OK" % (course.stars.size() + 8)
