extends Prop
## A clock that keeps the stars' time, which gains four minutes a day on everybody else's.

var _hands: Array[Node3D] = []
var _since := 10.0


func _ready() -> void:
	part(LabSignalsKit.panel("clock"), Vector3(0, 0, 0.031))
	for i: int in 3:
		var hand := pivot(Vector3(0, 0, 0.034 + i * 0.002))
		box(Vector3([0.009, 0.006, 0.0025][i], [0.075, 0.115, 0.125][i], 0.0015), Vector3(0, [0.03, 0.045, 0.045][i], 0), "#2b2822 r0.5" if i < 2 else "#a81f6b r0.5", hand)
		_hands.append(hand)
	handle("Read the clock", Vector3(0.36, 0.36, 0.06), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		var now := star_seconds()
		Captions.say(self, "%d:%02d, by the stars. They rise four minutes earlier every night." % [int(now / 3600.0), int(now / 60.0) % 60], 3.5))


## Seconds of sidereal time over New York.
static func star_seconds() -> float:
	var days := (Time.get_unix_time_from_system() - 946728000.0) / 86400.0 # Since noon on January 1, 2000
	return fposmod(18.697374558 + 24.06570982441908 * days - 73.986 / 15.0, 24.0) * 3600.0


func _process(delta: float) -> void:
	_since += delta
	if _since < 1.0:
		return
	_since = 0.0
	var eye := get_viewport().get_camera_3d()
	if eye == null or eye.global_position.distance_to(global_position) > 14.0:
		return
	var now := star_seconds()
	_hands[0].rotation.z = -TAU * now / 86400.0
	_hands[1].rotation.z = -TAU * fmod(now, 3600.0) / 3600.0
	_hands[2].rotation.z = -TAU * fmod(floorf(now), 60.0) / 60.0
