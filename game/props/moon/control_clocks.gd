extends Prop
## Three clocks in a hanging case: Houston, Greenwich and New York. These are their hands.

const SPACE := 0.54
const RADIUS := 0.1375
const STARTED := 22 * 3600 + 7 * 60 # Houston, when the visitor stepped out of the elevator.
const AHEAD := 5 * 3600

var _hands: Array[Node3D] = []
var _seconds := 0.0


func _ready() -> void:
	for i: int in 3:
		var at := Vector3((i - 1) * SPACE, 0.025, 0.103)
		for hand: Array in [[0.011, 0.55, "#2a2d2e r0.7"], [0.008, 0.8, "#2a2d2e r0.7"], [0.003, 0.86, "#d2571e r0.5"]]:
			var pin := pivot(at + Vector3(0, 0, 0.001 + _hands.size() % 3 * 0.002))
			box(Vector3(hand[0], RADIUS * float(hand[1]), 0.002), Vector3(0, RADIUS * float(hand[1]) * 0.42, 0), hand[2], pin)
			_hands.append(pin)
	_run()
	var beat := Timer.new()
	beat.wait_time = 1.0
	beat.autostart = true
	beat.timeout.connect(_run)
	add_child(beat)


func _run() -> void:
	_seconds += 1.0
	_show(0, STARTED + _seconds)
	_show(1, STARTED + AHEAD + _seconds)
	_show(2, STARTED + 3600 + _seconds)


func _show(clock: int, time: float) -> void:
	_hands[clock * 3].rotation.z = -TAU * fposmod(time / 43200.0, 1.0)
	_hands[clock * 3 + 1].rotation.z = -TAU * fposmod(time / 3600.0, 1.0)
	_hands[clock * 3 + 2].rotation.z = -TAU * fposmod(time / 60.0, 1.0)
