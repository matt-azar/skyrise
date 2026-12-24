extends Prop
## A seconds pendulum in a wall case: the second of record. It can be stopped.

const LONG := 0.62 # The rest of the 0.994 m a true one needs is behind the dial.
const SWING := 0.075
const NEAR := 9.0

var running := true
var counted := 0

var _bob: Node3D
var _hand: Node3D
var _handle: Interactable
var _time := 0.0


func _ready() -> void:
	remember()
	part(LabFrontKit.disc("clock", 0.72), Vector3(0, 0.36, 0.062))
	_hand = pivot(Vector3(0, 0.36, 0.066))
	box(Vector3(0.004, 0.1, 0.001), Vector3(0, 0.035, 0), "#8f3328 r0.4", _hand).visibility_range_end = 10.0
	_bob = pivot(Vector3(0, 0.22, 0.02))
	part(LabFrontKit.join([[Blocks.box_mesh(Vector3(0.008, LONG, 0.003), "#cdab6c r0.4"), LabFrontKit.at(0, -LONG / 2.0, 0)],
		[Shapes.lathe(PackedVector2Array([Vector2(0, -0.012), Vector2(0.04, -0.008), Vector2(0.052, 0), Vector2(0.04, 0.008), Vector2(0, 0.012)]), Blocks.material("brass")), LabFrontKit.at(0, -LONG, 0, Vector3(PI / 2.0, 0, 0))]]), Vector3.ZERO, _bob)
	_handle = handle("", Vector3(0.3, 1.0, 0.14), Vector3(0, 0, 0.04), func(_player: Player) -> void:
		running = not running
		sound("lab_front_tick", Vector3(0, -0.4, 0.05), -8.0, 0.7)
		if not running:
			Captions.say(self, "The second of record has stopped at %d." % (counted % 60))
		_show())
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_show)
	add_child(clock)
	_show()


func capture() -> Dictionary:
	return {"running": running, "counted": counted}


func restore(state: Dictionary) -> void:
	running = bool(state.get("running", true))
	counted = int(state.get("counted", 0))
	_show()


func _show() -> void:
	_handle.prompt = "Stop the second" if running else "Start the second"
	_hand.rotation.z = -TAU * (counted % 60) / 60.0
	set_process(running and LabFrontKit.is_near(self, NEAR))


func _process(delta: float) -> void:
	var before := _time
	_time = fmod(_time + delta, 2.0)
	_bob.rotation.z = SWING * sin(_time * PI)
	if fmod(before, 1.0) > fmod(_time, 1.0): # Straight down, twice each swing.
		counted += 1
		_hand.rotation.z = -TAU * (counted % 60) / 60.0
		sound("lab_front_tick", Vector3(0, 0, 0.05), -16.0, 1.0 if counted % 2 == 0 else 0.92)
