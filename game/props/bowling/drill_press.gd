extends Prop
## Drill a ball to fit your hand: pick a blank, set the span, and make three
## holes. The weights are the ones the lanes keep.

## Pounds and color, lightest first, left to right on the rail.
const BLANKS: Array[Array] = [[8, "#c98a1c"], [10, "#c04a18"], [12, "#0f5054"], [14, "#4c0f14"], [16, "#0b0d1c"]]
const SPANS: Array[String] = ["small", "medium", "large"]
const RADIUS := 0.108
const CRADLE := Vector3(0, 1.03, 0.05)
const DEEP := 1.5 # Seconds for each hole.
## The lanes' own ball, which can be bowled. It may not be there.
const LANE_BALL := "res://game/props/bowling/lane_ball.gd"

enum { CHOOSING, MEASURING, DRILLING, DONE }

var _station: PropStation
var _step := CHOOSING
var _blank := 2
var _span := 1
var _hole := 0
var _depth := 0.0
var _ball: Node3D
var _quill: Node3D
var _bit: Node3D
var _lever: Node3D
var _motor: AudioStreamPlayer3D
var _biting: AudioStreamPlayer3D
var _dust: CPUParticles3D
var _gauge: MeshInstance3D


func _ready() -> void:
	var cup := BowlingAssembly.new()
	cup.lathe([Vector2(0.05, 0), Vector2(0.095, 0), Vector2(0.1, 0.05), Vector2(0.088, 0.055), Vector2(0.075, 0.03), Vector2(0.05, 0.015)], Vector3(0, 0.9, 0.05), "#d4622a r0.4", Vector3.ZERO, 28)
	cup.text("STEADY", 0.03, Vector3(0, 1.6, 0.132), "#efe2c6 r0.5", "bold")
	cup.text("CHOOSE   MEASURE   DRILL", 0.024, Vector3(0, 0.762, 0.303), "#efe2c6 r0.6", "bold")
	part(cup.build(), Vector3.ZERO)
	_quill = pivot(Vector3(0, 1.44, 0.05))
	cylinder(0.024, 0.16, Vector3(0, -0.02, 0), "#b9bcc0 r0.3 m0.9", _quill)
	_bit = pivot(Vector3(0, -0.1, 0), _quill)
	var flutes := BowlingAssembly.new()
	flutes.cylinder(0.019, 0.045, Vector3(0, 0.02, 0), "#3a3d40 r0.45 m0.7")
	flutes.cylinder(0.0085, 0.13, Vector3(0, -0.06, 0), "#b9bcc0 r0.25 m0.9")
	for i: int in 7:
		flutes.rounded(Vector3(0.024, 0.004, 0.012), 0.0015, Vector3(0, -0.012 - i * 0.017, 0), "#8d9296 r0.35 m0.9", Vector3(18, i * 50, 0))
	part(flutes.build(), Vector3.ZERO, _bit)
	_lever = pivot(Vector3(0.11, 1.62, -0.02))
	for i: int in 3:
		var arm := pivot(Vector3.ZERO, _lever)
		arm.rotation.x = TAU * i / 3.0
		cylinder(0.006, 0.17, Vector3(0.02, 0.085, 0), "chrome", arm)
		ball(0.016, Vector3(0.02, 0.17, 0), "#23211f r0.4", arm)
	_dust = CPUParticles3D.new()
	_dust.position = CRADLE + Vector3(0, RADIUS, 0)
	_dust.emitting = false
	_dust.amount = 36
	_dust.lifetime = 0.8
	_dust.direction = Vector3.UP
	_dust.spread = 65.0
	_dust.initial_velocity_min = 0.3
	_dust.initial_velocity_max = 0.9
	_dust.gravity = Vector3(0, -3.2, 0)
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.4
	_dust.mesh = Blocks.box_mesh(Vector3(0.004, 0.0015, 0.003), "#d8d0c0 r0.9")
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)
	_motor = loop("loop_bowling_drill", Vector3(0, 1.6, 0), -14.0, 12.0)
	_biting = loop("loop_bowling_drill_bite", Vector3(0, 1.15, 0), -10.0, 12.0)
	_gauge = part(ArrayMesh.new(), Vector3.ZERO)
	_station = station("Drill a ball", "", Vector3(0.9, 1.1, 0.5), Vector3(0, 1.38, 0.05), Vector3(0.2, 1.5, 0.6), Vector3(0, 1.15, 0.0))
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func _begin() -> void:
	_step = CHOOSING
	_hole = 0
	_depth = 0.0
	_mount()


func _end() -> void:
	set_process(false)
	_motor.stop()
	_biting.stop()
	_dust.emitting = false
	_gauge.hide()
	_quill.position.y = 1.44
	if _ball != null:
		_ball.queue_free()
		_ball = null


func _describe() -> void:
	match _step:
		CHOOSING:
			_station.say_hint("[A] [D]  %d pounds      [Space]  Clamp it      [Esc]  Step back" % BLANKS[_blank][0])
		MEASURING:
			_station.say_hint("[A] [D]  Finger span: %s      [Space]  Start the drill" % SPANS[_span])
		DRILLING:
			_station.say_hint("Hold [Space]  %s" % ["Thumb", "Second finger", "Third finger"][_hole])
		DONE:
			_station.say_hint("[Space]  Take the ball")


func _mount() -> void:
	if _ball != null:
		_ball.queue_free()
	_ball = pivot(CRADLE)
	ball(RADIUS, Vector3.ZERO, String(BLANKS[_blank][1]) + " r0.12", _ball)
	sound("bowling_wood", CRADLE, -9.0, 0.7)
	_describe()


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	var go := event.is_action_pressed(&"fire") and _station.is_held()
	match _step:
		CHOOSING:
			if step != 0:
				_blank = posmod(_blank + step, BLANKS.size())
				_mount()
			elif go:
				_step = MEASURING
				sound("breaker", CRADLE, -8.0, 0.8)
				_measure()
		MEASURING:
			if step != 0:
				_span = clampi(_span + step, 0, 2)
				sound("bowling_dial_click", CRADLE, -8.0)
				_measure()
			elif go:
				_step = DRILLING
				_gauge.hide()
				_motor.play()
				set_process(true)
				_line_up()
		DONE:
			if go:
				_take()
	_describe()


## Where a hole goes on the ball. The thumb is nearest.
func _way(hole: int) -> Vector3:
	var reach := 0.34 + _span * 0.09
	return [Vector3(0, 1, reach * 0.62), Vector3(-0.15, 1, -reach * 0.5), Vector3(0.15, 1, -reach * 0.5)][hole].normalized()


func _measure() -> void:
	var tape := BowlingAssembly.new()
	for hole: int in 3:
		tape.lathe([Vector2(0.015, 0), Vector2(0.015, 0.001), Vector2(0.0125, 0.001), Vector2(0.0125, 0)], CRADLE + _way(hole) * (RADIUS + 0.001), "#efe2c6 r0.7", _lean(_way(hole)))
	var path: Array[Vector3] = []
	for i: int in 9:
		path.append(CRADLE + _way(0).slerp((_way(1) + _way(2)).normalized(), i / 8.0) * (RADIUS + 0.002))
	tape.tube(path, 0.0016, "#d9a030 r0.5", 5)
	_gauge.mesh = tape.build()
	_gauge.show()


static func _lean(way: Vector3) -> Vector3:
	return Basis(Quaternion(Vector3.UP, way)).get_euler() * 180.0 / PI


## Tips the ball so the next hole is under the bit.
func _line_up() -> void:
	var turn := Quaternion(_way(_hole), Vector3.UP)
	create_tween().tween_property(_ball, "quaternion", turn, 0.45).set_trans(Tween.TRANS_SINE)
	_describe()


func _process(delta: float) -> void:
	_bit.rotate_y(delta * 40.0)
	var drilling := _step == DRILLING and _station.is_held()
	_depth = move_toward(_depth, 1.0 if drilling else 0.0, delta / (DEEP if drilling else 0.4))
	_quill.position.y = 1.44 - 0.075 * minf(_depth * 6.0, 1.0) - 0.075 * _depth
	_lever.rotation.x = -_depth * 2.4
	var touching := drilling and _depth > 0.17
	if touching != _biting.playing:
		_biting.playing = touching
		_dust.emitting = touching
	_biting.pitch_scale = 0.85 + 0.3 * _depth
	_motor.pitch_scale = 1.0 - (0.12 if touching else 0.0)
	if _step == DRILLING and _depth >= 1.0:
		_finish_hole()


func _finish_hole() -> void:
	_hole_mark(_ball, _hole, _span)
	sound("bowling_wood", CRADLE, -6.0, 1.3)
	_depth = 0.6
	_hole += 1
	_station._armed = false # Let go between holes.
	if _hole < 3:
		_line_up()
		return
	_step = DONE
	_motor.stop()
	_biting.stop()
	_dust.emitting = false
	_quill.position.y = 1.44
	_lever.rotation.x = 0.0
	set_process(false)
	create_tween().tween_property(_ball, "quaternion", Quaternion(Vector3.RIGHT, 0.35), 0.6).set_trans(Tween.TRANS_SINE)
	_describe()


func _hole_mark(on: Node3D, hole: int, _wide: int) -> void:
	var mark := BowlingAssembly.new()
	var wide := 0.0135 if hole == 0 else 0.0115
	mark.cylinder(wide, 0.002, _way(hole) * (RADIUS + 0.0001), "#0a0908 r0.9", _lean(_way(hole)))
	mark.lathe([Vector2(wide + 0.0016, 0), Vector2(wide + 0.0012, 0.0014), Vector2(wide - 0.0005, 0.0012)], _way(hole) * RADIUS, "#cfc6b4 r0.5", _lean(_way(hole)))
	part(mark.build(), Vector3.ZERO, on)


func _take() -> void:
	var pounds := int(BLANKS[_blank][0])
	var held: Held
	if ResourceLoader.exists(LANE_BALL):
		held = (load(LANE_BALL) as GDScript).new(pounds)
	else:
		held = Held.new(StringName("bowling_ball:%d" % pounds), "", Vector3.ONE * RADIUS * 2.0)
		held.pose = Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.22, -0.4, -0.52))
		held.mass = pounds * 0.4536
		var middle := pivot(Vector3(0, RADIUS, 0), held)
		ball(RADIUS, Vector3.ZERO, String(BLANKS[_blank][1]) + " r0.12", middle)
		for hole: int in 3:
			_hole_mark(middle, hole, _span)
	held.title = "Your %d lb ball" % pounds
	held.data.merge({"color": BLANKS[_blank][1], "weight": pounds, "span": SPANS[_span]}, true)
	var player := _station.player
	_station.leave()
	Hands.of(player).take(held)
	fact("bowling_ball_drilled")
	Captions.say(self, ["Snug. It will not let go before you do.", "It fits as if somebody had measured.", "Room to spare. Somebody taller must have asked first."][_span])
