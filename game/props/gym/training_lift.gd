class_name GymLift
extends Prop
## Base for everything lifted in time: hold the key while the weight travels, let
## go at the end of it, and that is one. Heavier weights leave less time for it.
##
## Subclasses call `build_lift` and override `pounds`, `show_part` and `eye`.

const CHALK_SECONDS := 60.0

static var chalked_until := 0 # Milliseconds.

## Counted since sitting down.
var reps := 0
## How far along the lift is: 0 at the start, 1 at the end.
var part_way := 0.0
## Seconds from the start to the end, and back.
var out_seconds := 1.15
var back_seconds := 0.9
## Pounds that make it as hard as it gets.
var hardest := 400.0
var noun := "reps"

var lift: PropStation
var gauge: GymGauge

var _time := 0.0
var _is_out := false
var _was_good := false
var _breath := 0.0


func build_lift(prompt: String, hint: String, size: Vector3, at: Vector3) -> void:
	lift = station(prompt, hint, size, at, eye(0.0).origin, eye(0.0).origin - eye(0.0).basis.z)
	lift.field_of_view = 62.0
	lift.began.connect(_begin)
	lift.finished.connect(_end)
	set_process(false)


## Chalk on the hands, for a minute.
static func is_chalked() -> bool:
	return Time.get_ticks_msec() < chalked_until


func pounds() -> float:
	return 0.0


## Why it cannot be lifted now, or "".
func refusal() -> String:
	return ""


func show_part(_part: float, _speed: float) -> void:
	pass


## Where the eyes are, in the prop's own space.
func eye(_part: float) -> Transform3D:
	return Transform3D.IDENTITY


func on_rep() -> void:
	pass


func on_begin() -> void:
	pass


func on_end() -> void:
	pass


func looking(from: Vector3, to: Vector3, up := Vector3.UP) -> Transform3D:
	return Transform3D(Basis.looking_at(to - from, up), from)


## The part of the way, in seconds held over `out_seconds`, where letting go counts.
func zone() -> Vector2:
	var half := lerpf(0.17, 0.045, clampf(pounds() / hardest, 0.0, 1.0)) * (1.5 if is_chalked() else 1.0)
	return Vector2(1.0 - half, 1.0 + half)


func _begin() -> void:
	reps = 0
	_time = 0.0
	_is_out = false
	part_way = 0.0
	gauge = GymGauge.new()
	gauge.most = 1.3
	add_child(gauge)
	on_begin()
	set_process(true)
	fact("gym_lift_" + name.to_snake_case())


func _end() -> void:
	set_process(false)
	if gauge != null:
		gauge.queue_free()
		gauge = null
	part_way = 0.0
	if is_inside_tree():
		show_part(0.0, 0.0)
		on_end()


func _process(delta: float) -> void:
	_breath += delta
	var before := part_way
	var wrong := refusal()
	if not wrong.is_empty():
		gauge.update(0.0, zone(), wrong, "")
	else:
		_work(delta)
		gauge.update(_time, zone(), "%s LB" % GymIron.name_of(pounds()) if pounds() > 0.0 else "", "%d" % reps if reps > 0 else "")
	show_part(part_way, (part_way - before) / maxf(delta, 0.001))
	var place := eye(part_way)
	place.origin.y += sin(_breath * 1.7) * 0.004
	lift.aim(global_transform * place)


func _work(delta: float) -> void:
	if _is_out: # On the way back.
		part_way = move_toward(part_way, 0.0, delta / back_seconds)
		if part_way <= 0.0:
			_is_out = false
			_time = 0.0
			landed(_was_good)
		return
	if lift.is_held():
		_time += delta / out_seconds
		part_way = minf(smoothstep(0.0, 1.0, minf(_time, 1.0)) , 1.0)
		if _time >= gauge.most:
			_let_go(false, "")
			Captions.say(self, "Too long. The pins take it. That is what they are for.")
	elif _time > 0.0:
		var span := zone()
		if _time < span.x:
			_let_go(false, "SHORT" if _time > 0.45 else "")
		elif _time > span.y:
			_let_go(false, "LATE")
		else:
			_let_go(true, "")


func _let_go(good: bool, word: String) -> void:
	_was_good = good
	_is_out = true
	_time = 0.0
	if good:
		reps += 1
		gauge.cheer(str(reps))
		sound("gym_training_breath", lift.position, -14.0, randf_range(0.95, 1.08))
		on_rep()
	elif not word.is_empty():
		gauge.cheer(word)


## The weight is back where it began.
func landed(_good: bool) -> void:
	pass
