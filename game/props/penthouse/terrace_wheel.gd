extends PenthouseTerraceProp
## A potter's wheel. The mouse is a pair of hands: move up and down the clay,
## hold and pull to widen it or squeeze it in. The clay keeps its volume.

const HEAD := Vector3(0, 0.62, 0.05)
const LEAST := 0.022
const MOST := 0.14

var _station: PropStation
var _rings: Array[float] = []
var _turning: Node3D
var _clay: MeshInstance3D
var _hands: Array[MeshInstance3D] = []
var _hum: AudioStreamPlayer3D
var _spin := 0.0
var _reach := 0.5 # How far up the clay the hands are.
var _stale := 0.0
var _touched := false
var _wet := Blocks.material(PenthousePot.CLAY)


func _ready() -> void:
	_turning = pivot(HEAD)
	cylinder(0.17, 0.022, Vector3(0, -0.011, 0), "metal", _turning)
	for radius: float in [0.08, 0.13]: # Grooves, so that it can be seen to turn.
		cylinder(0.004, 0.002, Vector3(radius, 0.0, 0), "#2a2a2a r0.6", _turning)
	_clay = part(ArrayMesh.new(), Vector3.ZERO, _turning)
	for side: float in [-1.0, 1.0]:
		var hand := part(Shapes.sphere(Vector3(0.02, 0.05, 0.04), Blocks.material("#e8c070 r0.4 g0.5 a0.35")), Vector3.ZERO)
		hand.hide()
		_hands.append(hand)
	_hum = loop("loop_penthouse_terrace_wheel", HEAD, -10.0, 9.0)
	_station = station("Throw a pot", "Drag  Pull or squeeze the clay      [Space]  Lift it off      [Q]  Start again", Vector3(0.5, 0.42, 0.5), HEAD + Vector3(0, 0.12, 0), HEAD + Vector3(0, 0.36, 0.72), HEAD + Vector3(0, 0.12, 0))
	_station.wants_mouse = true
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void:
		_hum.play()
		fact("terrace_wheel"))
	_station.finished.connect(func() -> void:
		_hum.stop()
		for hand: MeshInstance3D in _hands:
			hand.hide())
	_station.pressed.connect(_on_pressed)
	_start_again()


func _start_again() -> void:
	_rings = PenthousePot.lump()
	_touched = false
	_remesh()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var camera := get_viewport().get_camera_3d()
		var middle := camera.unproject_position(to_global(HEAD))
		var top := camera.unproject_position(to_global(HEAD + Vector3.UP * PenthousePot.height(_rings)))
		_reach = clampf((motion.position.y - middle.y) / minf(top.y - middle.y, -1.0), 0.0, 1.0)
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var out := signf(motion.position.x - middle.x)
			press_clay(_reach, motion.relative.x * out * 0.00035)
	elif event.is_action_pressed(&"extra"):
		_start_again()
		sound("splat", HEAD, -8.0, 0.8)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		_lift_off()


## Moves the wall near one height out or in, and the clay beside it follows.
func press_clay(at: float, amount: float) -> void:
	_touched = true
	for i: int in _rings.size():
		var off := (float(i) / (_rings.size() - 1) - at) / 0.17
		_rings[i] = clampf(_rings[i] + amount * exp(-off * off), LEAST, MOST)
	_stale = maxf(_stale, 0.001)


func _lift_off() -> void:
	if not _touched:
		Captions.say(self, "The clay needs more shaping first.")
		return
	var player := _station.player
	_station.leave()
	Hands.of(player).take(PenthousePot.held(_rings, -1))
	sound("splat", HEAD, -12.0, 1.4)
	_start_again()


func _remesh() -> void:
	_stale = 0.0
	_clay.mesh = PenthousePot.mesh(_rings, _wet, 18)


func _process(delta: float) -> void:
	var goal := 9.0 if _station.in_use() else 0.0
	if goal == 0.0 and _spin == 0.0:
		return
	_spin = move_toward(_spin, goal, delta * 6.0)
	_turning.rotation.y += _spin * delta
	if not _station.in_use():
		return
	var stick := _station.stick()
	_reach = clampf(_reach - stick.y * delta * 0.7, 0.0, 1.0)
	if absf(stick.x) > 0.1:
		press_clay(_reach, stick.x * delta * 0.035)
	if _stale > 0.0:
		_stale += delta
		if _stale > 0.04:
			_remesh()
	var ring := _rings[roundi(_reach * (_rings.size() - 1))]
	for i: int in 2:
		_hands[i].show()
		_hands[i].position = HEAD + Vector3((ring + 0.012) * (1.0 if i == 1 else -1.0), _reach * PenthousePot.height(_rings), 0)
