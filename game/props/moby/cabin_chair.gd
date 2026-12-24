class_name MobyCabinChair
extends Prop
## The captain's screwed chair. The chair and its seat are the prop's data. Very
## rarely, when somebody has sat here a while alone, an ivory foot walks the deck
## above. There is nobody there.

const SOONEST := 70.0
const LATEST := 200.0
const REST := 480.0

## The far ends of the walk, from the chair, just over the ceiling.
@export var from := Vector3(-2.6, 3.0, -4.6)
@export var to := Vector3(1.6, 3.0, 5.4)

var walking := false

var _seat: Seat
var _left := 0.0
var _sat := 0


func _ready() -> void:
	_left = randf_range(SOONEST, LATEST)
	var timer := Timer.new()
	timer.wait_time = 2.0
	timer.autostart = true
	timer.timeout.connect(_wait)
	add_child(timer)
	FloorManager.when_complete(_find_seat)


func _find_seat() -> void:
	for node: Node in get_children():
		if node is Seat:
			_seat = node
			_seat.used.connect(func(_player: Player) -> void:
				sound("moby_cabin_cot", Vector3(0, 0.45, 0), -14.0, 1.5)
				Captions.say(self, ["“… thou shalt sit here in my own screwed chair; another screw to it, thou must be.”",
						"It doesn't move. Everything else on this ship does.", "Your feet find a groove that one foot made."][_sat % 3], 5.0)
				_sat += 1)


func _wait() -> void:
	if walking or _seat == null or _seat.sitter == null:
		return
	_left -= 2.0
	if _left <= 0.0:
		walk()


func walk() -> void:
	walking = true
	_left = randf_range(REST, REST + LATEST)
	var steps := 11
	for i: int in steps:
		if not is_inside_tree():
			return
		var at := from.lerp(to, i / float(steps - 1))
		# One live foot, one dead one.
		sound("moby_cabin_boot" if i % 2 == 0 else "moby_cabin_leg", at, -11.0 if i % 2 == 0 else -3.0, randf_range(0.97, 1.03))
		await get_tree().create_timer(0.62 if i % 2 == 0 else 0.78, false).timeout
	walking = false
