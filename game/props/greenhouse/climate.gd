class_name GreenhouseClimate
extends Node
## The air of the greenhouse. It works out warmth and damp from the settings in
## the Garden, turns the mist off again, ends the night when the player leaves,
## and keeps the watering log.
##
##   var climate := GreenhouseClimate.of(self)    # From _ready() on.

## The air changed a little, or somebody touched a setting.
signal sampled

const MIST_SECONDS := 600.0
const STEP := 2.0
const STEPS_PER_POINT := 3
const POINTS := 120
## How long the air takes to follow a setting, in seconds.
const SLOWNESS := 45.0
## Plants in the building, as the log has it.
const EVERY_PLANT := 214
## Things worth a mark on the chart.
const NOTABLE: Array[StringName] = [&"night", &"mist", &"fountain", &"lamp"]

var garden: Garden
## Percent.
var humidity := 0.0
## Degrees Fahrenheit.
var temperature := 0.0
## [humidity, temperature, what changed or ""], oldest first.
var history: Array[Array] = []
var mist_left := 0.0

var _wait := 0.0
var _steps := 0
var _event := ""
var _watered_before := 0


## The climate of the floor that holds a node.
static func of(from: Node) -> GreenhouseClimate:
	var shared := Garden.of(from)
	if shared.has_meta(&"climate"):
		return shared.get_meta(&"climate") as GreenhouseClimate
	var found := GreenhouseClimate.new()
	found.name = "Climate"
	shared.set_meta(&"climate", found)
	found._start(shared)
	shared.add_child(found)
	return found


func _start(shared: Garden) -> void:
	garden = shared
	# A game closed at night starts again by day.
	garden.put(&"night", false)
	garden.put(&"mist", false)
	garden.changed.connect(_on_changed)
	_watered_before = int(garden.value(&"watered", 0))
	var log_so_far := visit_log()
	while log_so_far.size() < garden.visits:
		log_so_far.append(0)
	garden.put(&"climate_visits", log_so_far)
	humidity = wanted_humidity()
	temperature = wanted_temperature()
	# It has been running all along, with nobody here.
	for i: int in POINTS:
		var part := float(i) / POINTS
		history.append([
			humidity + 1.6 * sin(part * 11.0 + garden.visits) + 0.7 * sin(part * 37.0),
			temperature + 0.7 * sin(part * 7.0 + garden.visits * 2.0) + 0.3 * sin(part * 29.0), ""])
	var veil := (load("res://game/props/greenhouse/night_veil.gd") as GDScript).new() as Node
	veil.name = "NightVeil"
	add_child(veil)


func is_on(key: StringName) -> bool:
	return bool(garden.value(key, key == &"radiator"))


func wanted_humidity() -> float:
	return 68.0 + (24.0 if is_on(&"mist") else 0.0) + (5.0 if is_on(&"fountain") else 0.0) \
			- (4.0 if is_on(&"radiator") else 0.0) + (3.0 if is_on(&"night") else 0.0)


func wanted_temperature() -> float:
	var lamps: Dictionary = {"white": 3.0, "red": 4.0, "blue": 1.5}
	return 71.0 + float(lamps.get(garden.value(&"lamp", "white"), 0.0)) + (4.0 if is_on(&"radiator") else 0.0) \
			- (3.0 if is_on(&"mist") else 0.0) - (8.0 if is_on(&"night") else 0.0)


## Plants the player watered on each visit, first visit first.
func visit_log() -> Array:
	return garden.value(&"climate_visits", []) as Array


## The watering log, newest line first: [when, plants, who]. Someone else fills
## in every day between the visits, today included.
func watering_log() -> Array[PackedStringArray]:
	var lines: Array[PackedStringArray] = []
	var counts := visit_log()
	lines.append(PackedStringArray(["Today", str(EVERY_PLANT), "\u2014"]))
	for i: int in range(counts.size() - 1, -1, -1):
		var count := int(counts[i])
		lines.append(PackedStringArray(["Visit %d" % (i + 1), str(count) if count > 0 else "none", "you"]))
		var between := "Before visit 1" if i == 0 else "After visit %d" % i
		lines.append(PackedStringArray([between, str(EVERY_PLANT - (int(counts[i - 1]) if i > 0 else 0)), "\u2014"]))
	return lines


func _process(delta: float) -> void:
	if mist_left > 0.0:
		mist_left -= delta
		if mist_left <= 0.0:
			garden.put(&"mist", false)
	_wait += delta
	if _wait < STEP:
		return
	_wait = 0.0
	var pull := 1.0 - exp(-STEP / SLOWNESS)
	humidity = lerpf(humidity, wanted_humidity(), pull) + randf_range(-0.12, 0.12)
	temperature = lerpf(temperature, wanted_temperature(), pull) + randf_range(-0.05, 0.05)
	_steps += 1
	if _steps >= STEPS_PER_POINT or not _event.is_empty():
		_steps = 0
		history.append([humidity, temperature, _event])
		_event = ""
		if history.size() > POINTS:
			history.pop_front()
	sampled.emit()


func _on_changed(key: StringName) -> void:
	if key == &"mist":
		mist_left = MIST_SECONDS if is_on(key) else 0.0
	elif key == &"watered" and garden.visits > 0:
		visit_log()[garden.visits - 1] = maxi(int(garden.value(key, 0)) - _watered_before, 0)
	elif key == &"night" and is_on(key) and is_inside_tree():
		_hear_flowers()
	if key in NOTABLE:
		_event = String(key)
	sampled.emit()


## Every flower opening at once can be heard from anywhere.
func _hear_flowers() -> void:
	Sounds.set_up()
	var speaker := AudioStreamPlayer.new()
	speaker.stream = Sounds.stream("greenhouse_bloom")
	speaker.bus = Sounds.ROOM_BUS
	speaker.volume_db = -16.0
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	await get_tree().create_timer(1.6, false).timeout
	speaker.play()


## The player has left: night and mist end without anyone hearing of it.
func _exit_tree() -> void:
	garden.set_block_signals(true)
	garden.put(&"night", false)
	garden.put(&"mist", false)
	garden.set_block_signals(false)
