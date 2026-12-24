class_name LabPhysicsSpinDesk
extends Prop
## The desk at the centrifuge's window: runs the arm with nobody in it, and draws
## the last ride on paper.

const SLOPE := deg_to_rad(-62.0) # The dials face up and a little back.
const PAPER := Vector2(0.52, 0.17)

var station_at_desk: PropStation

var _arm: LabPhysicsCentrifuge
var _g: Node3D
var _rpm: Node3D
var _amps: Node3D
var _stick: Node3D
var _line := ImmediateMesh.new()
var _drawn := -1
var _best: Label3D
var _pen: Node3D
var _voice: Voice
var _said := false


func _ready() -> void:
	var top := pivot(Vector3(0, 0.88, -0.02))
	top.rotation.x = SLOPE
	_g = LabPhysicsKit.dial(self, "g", 0.1, Vector3(-0.42, 0.02, 0), top)
	_rpm = LabPhysicsKit.dial(self, "rpm", 0.075, Vector3(-0.68, 0.02, 0), top)
	_amps = LabPhysicsKit.dial(self, "amps", 0.075, Vector3(-0.17, 0.02, 0), top)
	_stick = pivot(Vector3(0.1, 0.86, 0.12))
	cylinder(0.009, 0.16, Vector3(0, 0.08, 0), "#b9bcbd r0.3 m0.9", _stick)
	ball(0.027, Vector3(0, 0.17, 0), "#17130f r0.3", _stick)
	LabPhysicsKit.label(self, "SLOW", 0.018, Vector3(0.18, -0.13, 0.004), top)
	LabPhysicsKit.label(self, "FAST", 0.018, Vector3(0.18, 0.07, 0.004), top)
	# The recorder's paper, with a mark for each G
	var paper := pivot(Vector3(0.62, 0, 0.012), top)
	box(Vector3(PAPER.x, PAPER.y, 0.004), Vector3.ZERO, "#ece6d2 r0.9", paper)
	for g: int in 6:
		var y := _height(g + 1)
		box(Vector3(PAPER.x, 0.0007, 0.0004), Vector3(0, y, 0.0022), "#7fa08c r0.9", paper)
		LabPhysicsKit.label(self, str(g + 1), 0.012, Vector3(-PAPER.x / 2.0 - 0.012, y, 0.002), paper)
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color("2c3f7a")
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trace := part(_line, Vector3(0, 0, 0.003), paper)
	trace.material_override = ink
	_pen = pivot(Vector3(0, 0, 0.008), paper)
	box(Vector3(0.004, 0.06, 0.003), Vector3(0, 0.03, 0), "#b9bcbd r0.3 m0.9", _pen)
	_best = LabPhysicsKit.label(self, "", 0.02, Vector3(0.62, -0.112, 0.004), top, Color("2c3f7a"), "hand")
	station_at_desk = station("Run the centrifuge empty", "[W] [S]  Faster, slower      [Space]  Stop      [Esc]  Step back",
			Vector3(1.0, 0.4, 0.5), Vector3(-0.3, 0.95, 0.08), Vector3(-0.05, 1.74, 0.8), Vector3(0.02, 1.3, -0.5))
	station_at_desk.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and station_at_desk._armed:
			_arm.stop())
	station_at_desk.began.connect(func() -> void: set_process(true))
	_voice = Voice.add_to(self, Vector3(0.9, 1.4, 0))
	set_process(false)
	FloorManager.when_complete(_find)


func _find() -> void:
	_arm = get_tree().get_first_node_in_group(LabPhysicsCentrifuge.GROUP) as LabPhysicsCentrifuge
	if _arm == null:
		station_at_desk.enabled = false
		return
	_arm.stirred.connect(func() -> void:
		_said = false
		set_process(true))
	_arm.settled.connect(_draw_trace)
	_draw_trace()


func _height(g: float) -> float:
	return (g - 1.0) / 5.0 * PAPER.y * 0.84 - PAPER.y * 0.42


func _process(delta: float) -> void:
	if _arm == null:
		return
	if station_at_desk.in_use():
		_arm.push(-station_at_desk.stick().y * delta * 0.4)
		if not _said and _arm.pull() > 2.5:
			_said = true
			_voice.speak("lab_physics/empty")
	elif not _arm.is_processing():
		set_process(false)
	LabPhysicsKit.point(_g, _arm.pull() / 6.0)
	LabPhysicsKit.point(_rpm, _arm.rpm() / 60.0)
	LabPhysicsKit.point(_amps, clampf(_arm.lever * 0.5 + _arm.speed * 0.06, 0.0, 1.0))
	_stick.rotation.x = lerpf(0.4, -0.4, _arm.lever)
	if _arm.trace.size() != _drawn:
		_draw_trace()


## The line of the last run, as a thin ribbon.
func _draw_trace() -> void:
	_drawn = _arm.trace.size()
	_line.clear_surfaces()
	_best.text = "best with a guest: %.1f G" % _arm.best if _arm.rides > 0 else ""
	var end := Vector3(-PAPER.x / 2.0, _height(1.0), 0.008)
	if _drawn > 1:
		var step := minf(PAPER.x / 60.0, PAPER.x / (_drawn - 1))
		_line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var last := Vector2.ZERO
		for i: int in _drawn:
			var at := Vector2(-PAPER.x / 2.0 + i * step, _height(_arm.trace[i]))
			var along := (at - last).normalized() if i > 0 else Vector2.RIGHT
			var side := along.orthogonal() * 0.0011
			for way: float in [1.0, -1.0]:
				_line.surface_set_normal(Vector3.BACK)
				_line.surface_add_vertex(Vector3(at.x + side.x * way, at.y + side.y * way, 0))
			last = at
		_line.surface_end()
		end = Vector3(last.x, last.y, 0.008)
	_pen.position = end
