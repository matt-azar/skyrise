class_name CathedralPipesTuning
extends Prop
## Eight small pipes with tuning slides, and one that has wandered. A true pipe sounds beside the chosen one. Where
## they disagree the sound beats, and the candle in front of the mouths shakes with it. Tapping the slide up makes
## a pipe longer and lower. When the beating stops the pipe is in tune.

const NOTES: Array[int] = [60, 62, 64, 65, 67, 69, 71, 72]
const NAMES: Array[String] = ["C", "D", "E", "F", "G", "A", "B", "high C"]
const SAMPLE := 69
const PITCH := 0.115 # Meters between pipes
const TOP := 0.95 # The chest's
const TAP := 0.8 # Cents for each tap
const HOLD_RATE := 11.0 # Cents a second while held
const TRUE_ENOUGH := 1.3
const LISTEN := 1.6 # Seconds without a beat before it counts

## Which pipe has wandered, and by how many cents.
var stray := 4
var cents := -27.0
var chosen := 0

var _slides: Array[MeshInstance3D] = []
var _station: PropStation
var _true: AudioStreamPlayer3D
var _other: AudioStreamPlayer3D
var _candle: Node3D
var _flame: MeshInstance3D
var _mark: MeshInstance3D
var _clock := 0.0
var _still := 0.0
var _held := 0.0
var _is_done := false
var _has_wind := true


func _ready() -> void:
	remember()
	var parts := CathedralPipesKit.meshes()
	for i: int in NOTES.size():
		var long := _length(i)
		var wide := 0.062 * pow(long / 0.62, 0.7)
		var x := (i - 3.5) * PITCH
		part(parts["mouth_spotted"], Vector3(x, TOP + 0.19, 0), self).scale = Vector3(wide, 0.0633, wide)
		part(parts["tube_spotted"], Vector3(x, TOP + 0.327, 0), self).scale = Vector3(wide, long - 0.137, wide)
		var slide := lathe([Vector2(wide * 0.505, 0), Vector2(wide * 0.56, 0.003), Vector2(wide * 0.56, 0.052), Vector2(wide * 0.505, 0.055)], Vector3.ZERO, "#a8843f r0.32 m0.9")
		_slides.append(slide)
		slide.position.x = x
	_candle = pivot(Vector3.ZERO)
	lathe([Vector2(0.0, 0), Vector2(0.04, 0.0), Vector2(0.042, 0.008), Vector2(0.012, 0.012), Vector2(0.012, 0.03), Vector2(0.0, 0.03)], Vector3(0, TOP, 0), "#a8843f r0.32 m0.9", _candle)
	cylinder(0.009, 0.13, Vector3(0, TOP + 0.09, 0), "#e8dcbd r0.55", _candle)
	_flame = lathe([Vector2(0, 0), Vector2(0.008, 0.01), Vector2(0.006, 0.022), Vector2(0, 0.04)], Vector3(0, TOP + 0.158, 0), "#ffc477 g3", _candle)
	_mark = box(Vector3(0.05, 0.004, 0.02), Vector3.ZERO, "#1f3f94 r0.5")
	_true = loop("loop_cathedral_pipes_principal", Vector3(0, 1.3, 0), -13.0, 9.0)
	_other = loop("loop_cathedral_pipes_principal", Vector3(0, 1.3, 0), -13.0, 9.0)
	_station = station("Tune the pipes", "[A] [D]  Pipe     [W] [S]  Slide up, slide down. Tap for a hair, hold for more     Tune until the beating stops",
			Vector3(0.95, 0.9, 0.3), Vector3(0, TOP + 0.35, 0), Vector3(0, TOP + 0.62, 0.95), Vector3(0, TOP + 0.4, 0))
	_station.field_of_view = 62.0
	_station.began.connect(_begin)
	_station.finished.connect(_silence)
	_station.pressed.connect(_on_pressed)
	set_process(false)
	_show()


func capture() -> Variant:
	return {"stray": stray, "cents": cents, "done": _is_done}


func restore(state: Variant) -> void:
	stray = clampi(int(state.get("stray", stray)), 0, NOTES.size() - 1)
	cents = float(state.get("cents", cents))
	_is_done = bool(state.get("done", false))
	_show()


func _length(i: int) -> float:
	return 0.62 * pow(2.0, -(NOTES[i] - 60) / 12.0)


## How far the chosen pipe is from true, in cents.
func error() -> float:
	return cents if chosen == stray else 0.0


## How often the sound swells in a second.
func beats() -> float:
	var hertz := 440.0 * pow(2.0, (NOTES[chosen] - SAMPLE) / 12.0)
	return absf(hertz * (pow(2.0, error() / 1200.0) - 1.0))


func _begin() -> void:
	if _is_done: # Another has gone since. They never all stay.
		_is_done = false
		stray = (stray + 3) % NOTES.size()
		cents = 24.0 if stray % 2 == 0 else -31.0
	var wind := CathedralPipesKit.wind(self)
	_has_wind = wind == null or wind.is_on()
	_still = 0.0
	_show()
	if not _has_wind:
		_station.say_hint("There is no wind. The blower is in the engine room, down in the crypt.")
		return
	_true.play()
	_other.play()
	set_process(true)


func _silence() -> void:
	_true.stop()
	_other.stop()
	_flame.scale = Vector3.ONE
	set_process(false)


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0:
		chosen = wrapi(chosen + step, 0, NOTES.size())
		_still = 0.0
		_show()
	if event.is_action_pressed(&"forward"):
		nudge(-TAP)
		sound("cathedral_pipes_tap", _slides[chosen].position, -12.0)
	elif event.is_action_pressed(&"back"):
		nudge(TAP)
		sound("cathedral_pipes_tap", _slides[chosen].position, -12.0, 0.9)


## Moves the chosen pipe's slide. Up lengthens it, which flattens it.
func nudge(by: float) -> void:
	if not _has_wind:
		return
	if chosen != stray: # A pipe the player meddles with becomes the one that is out.
		if absf(cents) > TRUE_ENOUGH:
			Captions.say(self, "This one is true. Leave it, and find the one that beats.", 3.0)
			return
		stray = chosen
		cents = 0.0
	cents = clampf(cents + by, -60.0, 60.0)
	_is_done = false
	_still = 0.0
	_show()


func _process(delta: float) -> void:
	var stick := _station.stick()
	_held = _held + delta if absf(stick.y) > 0.5 else 0.0
	if _held > 0.35:
		nudge(signf(stick.y) * HOLD_RATE * delta * clampf(_held, 0.4, 1.4))
	_clock += delta * beats()
	var swell := 1.0 if beats() < 0.12 else absf(cos(PI * _clock))
	_flame.scale = Vector3(0.75 + 0.35 * swell, 0.45 + 0.75 * swell, 0.75 + 0.35 * swell)
	if _is_done or chosen != stray:
		return
	_still = _still + delta if absf(cents) <= TRUE_ENOUGH else 0.0
	if _still > LISTEN:
		_is_done = true
		cents = 0.0
		_show()
		Captions.say(self, "The beating slows, and stops. One sound where there were two.", 4.0)
		Cathedral.keep(self, "tune")


func _show() -> void:
	for i: int in _slides.size():
		var off := cents if i == stray else 0.0
		_slides[i].position.y = TOP + 0.19 + _length(i) - 0.045 - off * 0.0009
	var x := (chosen - 3.5) * PITCH
	_candle.position = Vector3(x, 0, 0.13)
	_mark.position = Vector3(x, TOP + 0.003, 0.2)
	var base := pow(2.0, (NOTES[chosen] - SAMPLE) / 12.0)
	_true.pitch_scale = base
	_other.pitch_scale = base * pow(2.0, error() / 1200.0)
	if _station.in_use() and _has_wind:
		var rate := beats()
		var pace := "true" if rate < 0.35 else "beating slowly" if rate < 2.5 else "beating" if rate < 6.0 else "beating fast"
		_station.say_hint("%s: %s     [A] [D]  Pipe     [W] [S]  Slide up, down" % [NAMES[chosen], pace])
