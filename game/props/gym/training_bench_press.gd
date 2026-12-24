class_name GymBenchPress
extends GymLift
## A bench or a rack with a bar in its hooks, and plates to put on it.
## `squat` makes it the rack: the bar goes on the shoulders instead.

@export var squat := false

const HOOKS := Vector3(0, 1.03, -0.56) # The bar on the bench's uprights.
const RACK := Vector3(0, 1.42, -0.4)

var bar: GymBarbell

var _rest: Vector3
var _off := 0.0 # 0 in the hooks, 1 in the hands.


func _ready() -> void:
	remember()
	_rest = RACK if squat else HOOKS
	bar = GymBarbell.new()
	bar.position = _rest
	add_child(bar)
	if squat:
		out_seconds = 1.3
		hardest = 480.0
		build_lift("Stand under the bar", "Hold [Space] to go down, let go at the bottom      [Esc]  Rack it", Vector3(0.9, 1.7, 0.5), Vector3(0, 0.95, -0.05))
	else:
		build_lift("Lie down and press", "Hold [Space] to lower the bar, let go at the chest      [Esc]  Rack it", Vector3(0.36, 0.5, 1.1), Vector3(0, 0.52, 0.1))
	for side: int in 2:
		var x := (1.0 if side == 1 else -1.0) * (GymBarbell.COLLAR + 0.24)
		GymOffer.add(self, Vector3(0.52, 0.52, 0.52), _rest + Vector3(x, 0, 0), _ask.bind(side), _load.bind(side))


func capture() -> Variant:
	return bar.capture()


func restore(state: Variant) -> void:
	bar.restore(state)


func _ask(side: int) -> String:
	if lift.in_use():
		return ""
	var held := Hands.carried(self)
	if held != null and held.data.has("pounds") and String(held.id).begins_with("gym_plate:"):
		return "Load the %s lb plate" % GymIron.name_of(held.data.pounds) if bar.fits(side, held.data.pounds) else "No more room on the bar"
	if not bar.sides[side].is_empty():
		return "Take off the %s lb plate" % GymIron.name_of(bar.sides[side].back())
	return "The bar is 45 lb. Fetch a plate from the tree"


func _load(player: Player, side: int) -> void:
	var held := Hands.of(player).item
	var at := bar.position + Vector3((1.0 if side == 1 else -1.0) * 0.8, 0, 0)
	if held != null and String(held.id).begins_with("gym_plate:"):
		if bar.fits(side, held.data.pounds):
			bar.put_on(side, held.data.pounds)
			Hands.of(player).discard()
			sound("gym_training_plate", at, -5.0, randf_range(0.94, 1.06) * (1.25 if float(held.data.pounds) < 20.0 else 1.0))
			if bar.is_even():
				Captions.say(self, "%s pounds, with the bar." % GymIron.name_of(bar.total()))
	elif not bar.sides[side].is_empty():
		Hands.of(player).take(GymIron.held_plate(bar.take_off(side)))
		sound("gym_training_plate", at, -9.0, 1.15)


func pounds() -> float:
	return bar.total()


func refusal() -> String:
	return "" if bar.is_even() else "UNEVEN. LOAD THE OTHER END"


func eye(part: float) -> Transform3D:
	if squat:
		var low := part * 0.52
		return looking(Vector3(0, 1.6 - low, -0.28 + _off * 0.32 + part * 0.05), Vector3(0, 1.45 - low * 1.1, 4.0))
	return looking(Vector3(0, 0.6, -0.5), Vector3(0, 1.6, -0.27), Vector3.FORWARD)


func show_part(part: float, speed: float) -> void:
	var goal := 1.0 if lift.in_use() and bar.is_even() else 0.0
	_off = move_toward(_off, goal, 0.03) if lift.in_use() else 0.0
	var lifted := smoothstep(0.0, 1.0, _off)
	var hands := Vector3(0, 1.43 - part * 0.52, -0.42 + part * 0.05 + 0.32) if squat else Vector3(0, 1.09 - part * 0.27, -0.27 + part * 0.09)
	bar.position = _rest.lerp(hands, lifted)
	if _off > 0.0:
		bar.flex(lifted + clampf(speed * 0.12, -0.3, 0.4) + sin(Time.get_ticks_msec() * 0.022) * 0.1 * absf(speed))
	else:
		bar.flex(0.0)


func on_begin() -> void:
	sound("gym_training_plate", bar.position, -12.0, 0.8)


func on_end() -> void:
	sound("gym_training_bar", bar.position, -5.0)


func landed(_good: bool) -> void:
	if bar.total() > 100.0:
		sound("gym_training_plate", bar.position, -18.0, 1.1)


func on_rep() -> void:
	if squat or bar.total() <= GymIron.BAR:
		return
	if GymClub.post(self, "bench", bar.total()):
		var record: Dictionary = GymClub.records()["bench"]
		var line := "%s pounds. Your best bench." % GymIron.name_of(bar.total())
		if bar.total() > float(record.mark):
			line = "%s pounds. Rooster will want to know." % GymIron.name_of(bar.total())
		Captions.say(self, line)
