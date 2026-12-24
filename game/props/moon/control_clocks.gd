extends Prop
## Three clocks: Houston, Greenwich, and Stillwater, which is right.

const SPACE := 0.62
const RADIUS := 0.17
const STARTED := 22 * 3600 + 7 * 60 # Houston, when the visitor stepped out of the elevator.
const AHEAD := 5 * 3600
const NAMES: Array[String] = ["HOUSTON", "GREENWICH", "STILLWATER"]
const STILL := 19 * 3600 # Supper.

var _hands: Array[Node3D] = []
var _seconds := 0.0


func _ready() -> void:
	for i: int in 3:
		var at := Vector3((i - 1) * SPACE, 0, 0)
		cylinder(RADIUS * 1.1, 0.05, at + Vector3(0, 0, 0.025), "#b4b9bb r0.38 m0.75").rotation.x = PI / 2.0
		cylinder(RADIUS, 0.004, at + Vector3(0, 0, 0.051), "#f4f3ea r0.6 g0.1").rotation.x = PI / 2.0
		for mark: int in 12:
			var spoke := pivot(at + Vector3(0, 0, 0.0545))
			spoke.rotation.z = -TAU * mark / 12.0
			box(Vector3(0.009 if mark % 3 == 0 else 0.004, 0.026, 0.002), Vector3(0, RADIUS * 0.86, 0), "#2a2d2e r0.7", spoke)
		words(NAMES[i], 0.045, at + Vector3(0, -RADIUS * 1.42, 0.012), Color("2a2d2e"), "sign")
		for hand: Array in [[0.011, 0.55, "#2a2d2e r0.7"], [0.008, 0.8, "#2a2d2e r0.7"], [0.003, 0.86, "#d2571e r0.5"]]:
			var pin := pivot(at + Vector3(0, 0, 0.057 + _hands.size() % 3 * 0.002))
			box(Vector3(hand[0], RADIUS * float(hand[1]), 0.002), Vector3(0, RADIUS * float(hand[1]) * 0.42, 0), hand[2], pin)
			_hands.append(pin)
	_show(2, STILL)
	_run()
	var beat := Timer.new()
	beat.wait_time = 1.0
	beat.autostart = true
	beat.timeout.connect(_run)
	add_child(beat)
	handle("Look at the Stillwater clock", Vector3(0.4, 0.4, 0.08), Vector3(SPACE, 0, 0.05), func(_who: Player) -> void:
		Captions.say(self, "It says seven. It is wound every morning.")).name = "Still"


func _run() -> void:
	_seconds += 1.0
	_show(0, STARTED + _seconds)
	_show(1, STARTED + AHEAD + _seconds)
	_hands[8].rotation.z = 0.012 * sin(_seconds * PI) # It is trying.


func _show(clock: int, time: float) -> void:
	_hands[clock * 3].rotation.z = -TAU * fposmod(time / 43200.0, 1.0)
	_hands[clock * 3 + 1].rotation.z = -TAU * fposmod(time / 3600.0, 1.0)
	_hands[clock * 3 + 2].rotation.z = -TAU * fposmod(time / 60.0, 1.0)
