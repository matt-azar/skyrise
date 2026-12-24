class_name PlantOrgan
extends Prop
## Eight steam valves on one main. Each pipe sings its own note while its valve
## is open, a little flat when the boilers are low.

const NOTES: Array[float] = [1.0, 1.1225, 1.2599, 1.3348, 1.4983, 1.6818, 1.8877, 2.0] # From the C that was recorded.
const STEP := 0.52
## The tune chalked on the wall beside it.
const TUNE: Array[int] = [5, 3, 1, 3, 5, 8]

var open: Array[bool] = [false, false, false, false, false, false, false, false]

var _wheels: Array[Node3D] = []
var _voices: Array[AudioStreamPlayer3D] = []
var _puffs: Array[CPUParticles3D] = []
var _handles: Array[Interactable] = []
var _played: Array[int] = []
var _station: PropStation
var _works: PlantWorks
var _gauge: PlantDial
var _answering := false


func _ready() -> void:
	remember()
	_works = PlantWorks.of(self)
	var still := BowlingAssembly.new()
	still.box(Vector3(4.6, 0.3, 0.6), Vector3(0, 0.15, 0.3), "marble_black")
	still.cylinder(0.17, 4.5, Vector3(0, 0.62, 0.28), PlantKit.CREAM, Vector3(0, 0, 90))
	still.box(Vector3(4.5, 0.1, 0.05), Vector3(0, 2.2, 0.1), PlantKit.GREEN)
	for i: int in 8:
		var x := (i - 3.5) * STEP
		var tall := 2.5 - i * 0.17
		still.cylinder(0.05, 0.6, Vector3(x, 0.95, 0.28), PlantKit.BRASS)
		still.lathe([Vector2(0.05, 0), Vector2(0.12, 0.05), Vector2(0.12, 0.17), Vector2(0.05, 0.22)], Vector3(x, 1.12, 0.28), PlantKit.BRASS)
		still.cylinder(0.02, 0.16, Vector3(x, 1.23, 0.42), PlantKit.STEEL, Vector3(90, 0, 0))
		still.cylinder(0.105 - i * 0.005, tall - 0.8, Vector3(x, 1.45 + (tall - 0.8) / 2.0, 0.28), "#9a5a35 r0.3 m0.7")
		still.lathe([Vector2(0.06, 0), Vector2(0.125, 0.04), Vector2(0.125, 0.09), Vector2(0.09, 0.12)], Vector3(x, 1.4, 0.28), PlantKit.BRASS)
		still.box(Vector3(0.11, 0.05, 0.02), Vector3(x, 1.6, 0.28 + 0.1), "#0d0c0b r1")
		still.cylinder(0.075, 0.012, Vector3(x, 0.98, 0.345), PlantKit.FACE, Vector3(90, 0, 0))
		still.text(str(i + 1), 0.09, Vector3(x, 0.98, 0.353), "#231a14 r0.6", "deco")
	part(still.build(), Vector3.ZERO)
	Blocks.add_shape(self, "Solid", Vector3(4.6, 2.4, 0.5), Vector3(0, 1.2, 0.25))
	for i: int in 8:
		var x := (i - 3.5) * STEP
		var wheel := pivot(Vector3(x, 1.23, 0.52))
		var made := BowlingAssembly.new()
		var ring: Array[Vector3] = []
		for k: int in 17:
			ring.append(Vector3(cos(TAU * k / 16.0), sin(TAU * k / 16.0), 0) * 0.14)
		made.tube(ring, 0.014, "#8c1d14 r0.35")
		for k: int in 3:
			made.box(Vector3(0.27, 0.02, 0.014), Vector3.ZERO, "#8c1d14 r0.35", Vector3(0, 0, k * 60))
		made.cylinder(0.03, 0.05, Vector3.ZERO, PlantKit.BRASS, Vector3(90, 0, 0), 10)
		part(made.build(), Vector3.ZERO, wheel)
		_wheels.append(wheel)
		var voice := loop("loop_plant_pipe", Vector3(x, 2.4, 0.3), -9.0, 30.0)
		_voices.append(voice)
		_puffs.append(PlantKit.steam(self, Vector3(x, 1.62, 0.42), Vector3(0, 0.6, 1), 16, 1.5))
		_handles.append(handle("Open valve %d" % (i + 1), Vector3(0.36, 0.4, 0.2), Vector3(x, 1.23, 0.5), func(_player: Player) -> void: turn(i, not open[i])))
	_gauge = PlantKit.dial(self, Vector3(-1.82, 2.5, 0.14), 0.16, "MAIN", [0, 100, 200], Vector2(0.6, 0.8))
	_station = station("Play the pipes", "[1] to [8]  Open and shut the valves      [Space]  Shut them all      [Esc]  Step back", Vector3(4.2, 0.5, 0.3), Vector3(0, 0.62, 0.55), Vector3(0, 1.75, 2.3), Vector3(0, 1.55, 0))
	_station.pressed.connect(_on_pressed)


func capture() -> Variant:
	return open.duplicate()


func restore(state: Variant) -> void:
	for i: int in 8:
		if state[i]:
			turn(i, true, true)


func turn(i: int, now: bool, quietly := false) -> void:
	open[i] = now
	_handles[i].prompt = ("Close" if now else "Open") + " valve %d" % (i + 1)
	_puffs[i].emitting = now
	if quietly:
		_wheels[i].rotation.z = -2.6 if now else 0.0
	else:
		create_tween().tween_property(_wheels[i], "rotation:z", -2.6 if now else 0.0, 0.3)
		sound("plant_valve", Vector3((i - 3.5) * STEP, 1.2, 0.4), -14.0, 1.0 + 0.04 * i)
	if now:
		_voices[i].play(randf())
		_played.append(i + 1)
		if _played.slice(-TUNE.size()) == TUNE and not _answering:
			_answer()
	else:
		_voices[i].stop()


## Somebody below knows the tune as well.
func _answer() -> void:
	_answering = true
	fact("plant_tune")
	await get_tree().create_timer(1.6, false).timeout
	for i: int in 8:
		turn(i, false)
	await get_tree().create_timer(2.6, false).timeout
	for note: int in TUNE:
		Sounds.play(self, "plant_knock", Vector3(0, -3, 0), -2.0, NOTES[note - 1] * 0.75)
		await get_tree().create_timer(0.55, false).timeout
	Captions.say(self, "Somebody below knocks it back, one note at a time.")
	_answering = false


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked >= 0 and picked < 8:
		turn(picked, not open[picked])
	elif event.is_action_pressed(&"fire") and _station.is_held():
		for i: int in 8:
			if open[i]:
				turn(i, false)


func _process(delta: float) -> void:
	if not PlantKit.is_near(self, 30.0):
		return
	_gauge.follow(_works.pressure - 0.03 * open.count(true), delta)
	for i: int in 8:
		if open[i]:
			_voices[i].pitch_scale = NOTES[i] * lerpf(0.9, 1.0, minf(_works.pressure / 0.6, 1.0)) * (1.0 + 0.002 * sin(Time.get_ticks_msec() * 0.004 + i))
