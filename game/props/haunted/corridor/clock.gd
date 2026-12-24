class_name HauntedClock
extends HauntedProp
## One of the clocks in the first room. The seven with an owner stopped at the
## hour their owner did. HauntedClockRoom turns the hands of them all.

## Middle of the dial, its radius, where the pendulum hangs and how long it is.
const LOOKS: Dictionary[String, Array] = {
	"school": [Vector3(0, 0, 0.05), 0.155, Vector3.ZERO, 0.0],
	"drop": [Vector3(0, 0, 0.07), 0.147, Vector3(0, -0.12, 0.066), 0.18],
	"vienna": [Vector3(0, 0, 0.05), 0.118, Vector3(0, -0.13, 0.05), 0.42],
	"cuckoo": [Vector3(0, 0, 0.123), 0.073, Vector3(0, -0.12, 0.05), 0.26],
	"banjo": [Vector3(0, 0, 0.052), 0.127, Vector3(0, -0.45, 0.074), 0.12],
	"tambour": [Vector3(0, 0, 0.0565), 0.083, Vector3.ZERO, 0.0],
	"carriage": [Vector3(0, 0, 0.0365), 0.041, Vector3.ZERO, 0.0],
	"long": [Vector3(0, 1.8, 0.2), 0.14, Vector3.ZERO, 0.0],
}
## Where the hands of the downloaded clock point when not turned.
const HOUR_REST := deg_to_rad(311)
const MINUTE_REST := deg_to_rad(222)

@export var look := "school"
@export var face := 0
## Hour and minute it shows while it is stopped.
@export var stopped := "9:40"
## An id from data/haunted_corridor.json, or empty.
@export var whose := ""

var wound := false
var shown := 0.0 ## Seconds past twelve.
var phase := 0.0 ## How far behind the second it ticks.

var _pendulum: Node3D
var _hour: Node3D
var _minute: Node3D
var _key: Interactable
var _owner_name := ""


static func seconds_of(text: String) -> float:
	return (text.get_slice(":", 0).to_int() % 12) * 3600.0 + text.get_slice(":", 1).to_int() * 60.0


func _ready() -> void:
	shown = seconds_of(stopped)
	phase = float(absi(hash(String(name))) % 1000) / 1000.0
	_hour = find_child("*HourHand*", true, false) as Node3D
	_minute = find_child("*MinuteHand*", true, false) as Node3D
	var how := LOOKS[look]
	if float(how[3]) > 0.0:
		_pendulum = pivot(how[2])
		var long: float = how[3]
		box(Vector3(0.006, long, 0.002), Vector3(0, -long / 2.0, 0), "haunted_brass", _pendulum)
		lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.003), Vector2(0.02, 0.007), Vector2(0, 0.008)], Vector3(0, -long, 0), "hotel_gold", _pendulum).rotation.x = PI / 2.0
	if whose.is_empty():
		return
	for hour: Dictionary in Building.read_json("res://data/haunted_corridor.json").hours:
		if hour.id == whose:
			_owner_name = hour.name
	var low := Vector3(0, 0.62, 0.27) if look == "long" else Vector3(0, -0.165, 0.09) if look == "tambour" else Vector3(0, -float(how[1]) - 0.13, 0.11)
	rounded(Vector3(0.15, 0.036, 0.004), 0.002, low, "haunted_brass")
	words(_owner_name.to_upper(), 0.016, low + Vector3(0, 0, 0.003), Color("#1a120a"), "deco")
	_key = handle("", Vector3(0.36, 0.42, 0.14), (how[0] as Vector3) + Vector3(0, -0.03, 0.05), func(_player: Player) -> void: _room().wind(self))
	turn_to(shown)
	describe()


func dial() -> Vector3:
	return LOOKS[look][0]


func radius() -> float:
	return LOOKS[look][1]


## The room draws the hands, except on the tall clock, which has its own.
func has_own_hands() -> bool:
	return _hour != null


func turn_to(seconds: float) -> void:
	shown = fposmod(seconds, 43200.0)
	if _hour != null:
		_hour.rotation.z = HOUR_REST - TAU * shown / 43200.0
		_minute.rotation.z = MINUTE_REST - TAU * fmod(shown, 3600.0) / 3600.0


func swing(time: float) -> void:
	if _pendulum != null:
		_pendulum.rotation.z = 0.13 * sin((time - phase) * PI) if wound else move_toward(_pendulum.rotation.z, 0.0, 0.004)


func describe() -> void:
	if _key != null:
		var whom := _owner_name + ("'" if _owner_name.ends_with("s") else "'s")
		_key.prompt = "%s clock keeps time" % whom if wound else "Wind %s clock" % whom


func _room() -> HauntedClockRoom:
	return get_tree().get_first_node_in_group(HauntedClockRoom.GROUP) as HauntedClockRoom
