extends Prop
## Three clocks on one board. The one in step with the hangar's runs a little behind.

const TITLES: Array[String] = ["LOCAL", "HANGAR", "GREENWICH"]
const NEAR := 14.0
const BEHIND := 4 * 60 # Seconds.

var _hands: Array[Node3D] = []


func _ready() -> void:
	for i: int in 3:
		var at := Vector3((i - 1) * 0.42, 0.04, 0.032)
		part(LabFrontKit.disc("clock"), at)
		part(Shapes.lathe(PackedVector2Array([Vector2(0.16, 0), Vector2(0.162, 0.02), Vector2(0.154, 0.026), Vector2(0.149, 0.012)]), Blocks.material("#7f8486 r0.4 m0.8"), 28), at - Vector3(0, 0, 0.012)).rotation.x = PI / 2.0
		words(TITLES[i], 0.034, at + Vector3(0, -0.215, -0.0005), LabFrontKit.INK, "sign")
		for long: float in [0.075, 0.115]:
			var hand := pivot(at + Vector3(0, 0, 0.004 + long * 0.02))
			box(Vector3(0.012 if long < 0.1 else 0.008, long, 0.0015), Vector3(0, long / 2.0 - 0.012, 0), "#26282a r0.5", hand).visibility_range_end = 0.0
			_hands.append(hand)
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_tick)
	add_child(clock)
	_set_all()


func _tick() -> void:
	if LabFrontKit.is_near(self, NEAR):
		_set_all()


func _set_all() -> void:
	var here := _seconds(false)
	for i: int in 3:
		var time: int = [here, here - BEHIND, _seconds(true)][i]
		_hands[i * 2].rotation.z = -TAU * time / 43200.0
		_hands[i * 2 + 1].rotation.z = -TAU * fposmod(time, 3600.0) / 3600.0


func _seconds(utc: bool) -> int:
	var now := Time.get_time_dict_from_system(utc)
	return int(now.hour) % 12 * 3600 + int(now.minute) * 60 + int(now.second)
