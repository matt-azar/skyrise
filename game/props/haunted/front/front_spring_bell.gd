class_name HauntedFrontSpringBell
extends HauntedProp
## The bell on a coiled spring over the inside of the front door. It shakes for
## the bell pull outside, and once in a while for nobody.

const RING_SECONDS := 1.6

var rings := 0

var _bell: Node3D
var _left := 0.0


func _ready() -> void:
	var curl: Array[Vector3] = []
	for i: int in 26:
		var turn := i * 0.55
		var wide := 0.075 - i * 0.0022
		curl.append(Vector3(0.1 + cos(turn) * wide, 0.05 + sin(turn) * wide, 0.045))
	rounded(Vector3(0.05, 0.14, 0.014), 0.004, Vector3(0.0, 0.03, 0.008), "haunted_brass")
	_bell = pivot(Vector3(0, 0.05, 0))
	tube(curl, 0.0035, "haunted_brass", _bell)
	lathe([Vector2(0.05, 0), Vector2(0.046, 0.012), Vector2(0.034, 0.03), Vector2(0.03, 0.055), Vector2(0.018, 0.07), Vector2(0, 0.074)], Vector3(0.2, -0.045, 0.045), "haunted_brass", _bell)
	ball(0.011, Vector3(0.2, -0.045, 0.045), "haunted_iron", _bell)
	set_process(false)
	var house := HauntedHouse.of(self)
	if house != null:
		house.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"bell" and about.get("from", "") == "front door":
				ring())
		HauntedHouse.behind_back(self, 95.0, Vector3.ZERO, func() -> void:
			if house.is_restless() and house.player_place() in ["hall", "gallery", "parlor"] and randf() < 0.4:
				ring())


func ring() -> void:
	rings += 1
	_left = RING_SECONDS
	set_process(true)
	sound("haunted_front_bell", Vector3(0.2, 0, 0.05), -5.0)


func _process(delta: float) -> void:
	_left -= delta
	_bell.rotation.z = sin(_left * 42.0) * 0.16 * maxf(_left, 0.0)
	if _left <= 0.0:
		set_process(false)
