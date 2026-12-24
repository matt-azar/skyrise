class_name MobyShipBell
extends Prop
## The ship's bell. It rings the hour as ships do: a stroke for each half hour of the watch, in
## pairs, up to eight. The time is the computer's.

const HANGS := Vector3(0.30, 1.98, 0)
const PAIR := 0.55
const REST := 1.15
const COUNTS: Array[String] = ["", "One bell.", "Two bells.", "Three bells.", "Four bells.", "Five bells.", "Six bells.", "Seven bells.", "Eight bells. The watch is over."]

var ringing := false
var struck := 0 ## Strokes since the ringing began.

var _bell: Node3D
var _tongue: Node3D
var _shake := 0.0
var _age := 0.0


func _ready() -> void:
	add_to_group(MobyShipGear.SWAYS)
	part(MobyShipGear.mesh("Bracket", "bracket"), HANGS)
	_bell = pivot(HANGS + Vector3(0, 0.05, 0))
	part(MobyShipGear.mesh("Bell"), Vector3(0, -0.05, 0), _bell)
	_tongue = pivot(HANGS + Vector3(0, -0.02, 0))
	part(MobyShipGear.mesh("Clapper"), Vector3.ZERO, _tongue).visibility_range_end = 0.0
	handle("Ring the bell", Vector3(0.36, 0.75, 0.36), HANGS + Vector3(0, -0.32, 0), func(_player: Player) -> void: ring())
	set_process(false)


## How many bells it is at a time of day.
static func bells_at(hour: int, minute: int) -> int:
	var half_hours := (hour * 2 + minute / 30) % 8
	return 8 if half_hours == 0 else half_hours


func ring() -> void:
	if ringing:
		return
	var now := Time.get_time_dict_from_system()
	strike(bells_at(now.hour, now.minute))


func strike(count: int) -> void:
	ringing = true
	struck = 0
	var tween := create_tween()
	for i: int in count:
		tween.tween_callback(_stroke)
		tween.tween_interval(PAIR if i % 2 == 0 else REST)
	tween.tween_callback(func() -> void:
		ringing = false
		Captions.say(self, COUNTS[count], 3.0)
		var ship := Pequod.of(self)
		if ship != null:
			ship.tell(&"rang", {"bell": "ship"})
		fact("moby_ship_bell"))


func sway(lean: float) -> void:
	if not ringing and absf(lean) > 0.05:
		_kick(0.25)


func _stroke() -> void:
	struck += 1
	sound("moby_ship_bell", HANGS, 0.0, 1.0 if struck % 2 == 1 else 0.996)
	_kick(1.0)


func _kick(hard: float) -> void:
	_shake = hard
	_age = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_age += delta
	_shake *= exp(-delta * 1.6)
	_bell.rotation.z = sin(_age * 9.0) * 0.05 * _shake
	_tongue.rotation.z = sin(_age * 9.0 + 2.2) * 0.34 * _shake
	if _shake < 0.01:
		_bell.rotation.z = 0.0
		_tongue.rotation.z = 0.0
		set_process(false)
