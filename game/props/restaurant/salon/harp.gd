class_name RestSalonHarp
extends Prop
## Eight wine glasses that sing. A finger round a rim sounds one, and water tunes it:
## the fuller, the lower. Each has a gold line at the height where it is in tune.
## The table is in the data. The player's side is +Z.

signal played(tune: String)

const TOP := 0.82
const COUNT := 8
const NOTES: Array[int] = [72, 74, 76, 77, 79, 81, 83, 84] # C major, from C5.
const LINES: Array[float] = [0.86, 0.76, 0.66, 0.6, 0.5, 0.4, 0.3, 0.24] # How full, at the gold line.
const START: Array[float] = [0.86, 0.76, 0.36, 0.6, 0.5, 0.1, 0.3, 0.24] # Somebody has been thirsty.
const BEND := 7.0 # Half steps from a full glass to an empty one.
const TRUE_ENOUGH := 0.035 # Near enough to the line.
const RIM := 0.039
const TALL := 0.175
const FOOT := 0.078 # Where the bowl begins.
const BOWL: Array[Vector2] = [Vector2(0.004, 0.0), Vector2(0.021, 0.006), Vector2(0.036, 0.026), Vector2(0.042, 0.052), Vector2(0.0415, 0.076), Vector2(0.039, 0.097)]
const TUNES: Dictionary[String, Array] = {
	"Frère Jacques": [1, 2, 3, 1, 1, 2, 3, 1, 3, 4, 5],
	"Au clair de la lune": [1, 1, 1, 2, 3, 2, 1, 3, 2, 2, 1],
	"Sur le pont d'Avignon": [1, 1, 1, 2, 2, 2, 3, 4, 5, 1],
	"Ah! vous dirai-je, maman": [1, 1, 5, 5, 6, 6, 5, 4, 4, 3, 3, 2, 2, 1],
}

## How full each glass is, from 0 to 1.
var water := PackedFloat32Array(START)
## How loudly each one sings.
var singing := PackedFloat32Array()
var tunes: Array[String] = []

var _station: PropStation
var _voices: Array[AudioStreamPlayer3D] = []
var _bowls: Array[Node3D] = []
var _waters: Array[MeshInstance3D] = []
var _rims: Array[MeshInstance3D] = []
var _glows: Array[StandardMaterial3D] = []
var _drawn := PackedFloat32Array()
var _held: Dictionary[int, bool] = {}
var _sounded: Array[bool] = [] # Counted since the finger came to it.
var _rubbed := PackedFloat32Array() # Seconds since a finger was on it.
var _last: Array[int] = []
var _at := 0 # The glass in question for those without a mouse.
var _pour := 0.0 # 1 pours, -1 takes out.
var _pouring: AudioStreamPlayer3D
var _answer: AudioStreamPlayer3D
var _jug: Node3D
var _tag: Label3D
var _was_true: Array[bool] = []


static func place(i: int) -> Vector3:
	var off := (i - (COUNT - 1) / 2.0)
	return Vector3(off * 0.118, TOP, -0.075 + off * off * 0.0085)


func _ready() -> void:
	remember()
	singing.resize(COUNT)
	_rubbed.resize(COUNT)
	_drawn.resize(COUNT)
	for i: int in COUNT:
		_make_glass(i)
		if i == 3:
			await FloorManager.breathe(self)
	_make_jug()
	_tag = words("", 0.02, Vector3.ZERO, Color("ffe9bd"), "serif_italic")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.outline_size = 14
	_tag.outline_modulate = Color(0.05, 0.03, 0.02, 0.85)
	_tag.hide()
	_pouring = loop("loop_penthouse_pour", Vector3(0, TOP + 0.2, 0), -16.0, 8.0)
	_answer = loop("loop_restaurant_salon_glass", Vector3(1.4, 1.0, 3.1), -60.0, 16.0)
	_station = station("Play the glasses", "Circle a rim, or hold [1] to [8].  Hold the right button to pour, [E] to sip some off.   [Q]  Leave",
			Vector3(1.0, 0.24, 0.4), Vector3(0, TOP + 0.12, 0.0), Vector3(0, TOP + 0.52, 0.52), Vector3(0, TOP + 0.09, -0.03))
	_station.wants_mouse = true
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_point(_at)
		set_process(true))
	_station.finished.connect(func() -> void:
		_held.clear()
		_pour = 0.0
		_tag.hide())
	set_process(false)
	Blocks.light_from_probes(self)


func _make_glass(i: int) -> void:
	var glass := pivot(place(i))
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.033, 0), Vector2(0.034, 0.002), Vector2(0.007, 0.009), Vector2(0.0042, 0.03), Vector2(0.0042, FOOT - 0.012)]
	for point: Vector2 in BOWL:
		outline.append(point + Vector2(0, FOOT))
	for n: int in range(BOWL.size() - 1, 0, -1):
		outline.append(BOWL[n] + Vector2(-0.0012, FOOT + 0.0004))
	outline.append(Vector2(0, FOOT + 0.002))
	lathe(outline, Vector3.ZERO, "#e6f2ee r0.03 a0.2", glass)
	# The gold line, and a gilt lip.
	var line := _wide(LINES[i])
	lathe([Vector2(line.x + 0.0004, line.y - 0.0008), Vector2(line.x + 0.0009, line.y), Vector2(line.x + 0.0004, line.y + 0.0008)], Vector3(0, FOOT, 0), "#d0a24e r0.3 m0.8 g0.12", glass)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("d0a24e")
	glow.metallic = 0.7
	glow.roughness = 0.3
	glow.emission_enabled = true
	glow.emission = Color("ffdf9a")
	glow.emission_energy_multiplier = 0.0
	var ring := TorusMesh.new()
	ring.inner_radius = RIM - 0.0011
	ring.outer_radius = RIM + 0.0007
	ring.rings = 30
	ring.ring_segments = 6
	ring.material = glow
	_rims.append(part(ring, Vector3(0, TALL, 0), glass))
	_glows.append(glow)
	_waters.append(part(null, Vector3(0, FOOT, 0), glass))
	_bowls.append(glass)
	cylinder(0.012, 0.003, Vector3(place(i).x, TOP + 0.0015, place(i).z + 0.062), "#efe4c8 r0.4")
	var number := words(str(i + 1), 0.017, Vector3(place(i).x, TOP + 0.0034, place(i).z + 0.062), Color("1f4f55"), "deco")
	number.rotation.x = -PI / 2.0
	number.visibility_range_end = 4.0
	var speaker := loop("loop_restaurant_salon_glass", place(i) + Vector3.UP * TALL, -60.0, 14.0)
	_voices.append(speaker)
	_sounded.append(false)
	_drawn[i] = -1.0
	_was_true.append(is_true(i))
	_fill(i)


func _make_jug() -> void:
	_jug = pivot(Vector3(0.46, TOP, 0.12))
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.041, 0.02), Vector2(0.04, 0.05), Vector2(0.02, 0.085), Vector2(0.017, 0.105), Vector2(0.024, 0.125), Vector2(0.0225, 0.125), Vector2(0.0155, 0.105), Vector2(0.018, 0.085), Vector2(0.037, 0.05), Vector2(0, 0.006)], Vector3.ZERO, "#e6f2ee r0.03 a0.22", _jug)
	lathe([Vector2(0, 0.005), Vector2(0.03, 0.006), Vector2(0.036, 0.03), Vector2(0.035, 0.052), Vector2(0, 0.052)], Vector3.ZERO, "#bcd8d2 r0.02 a0.4", _jug)
	tube([Vector3(0.022, 0.118, 0), Vector3(0.05, 0.11, 0), Vector3(0.056, 0.075, 0), Vector3(0.038, 0.045, 0)], 0.0035, "#c9c8c2 r0.22 m0.95", _jug)


## Inside the bowl at a level from 0 to 1: how far from the middle, and how high.
static func _wide(level: float) -> Vector2:
	var high := lerpf(BOWL[0].y, BOWL[-1].y, clampf(level, 0.0, 1.0))
	for n: int in range(1, BOWL.size()):
		if high <= BOWL[n].y:
			return Vector2(remap(high, BOWL[n - 1].y, BOWL[n].y, BOWL[n - 1].x, BOWL[n].x), high)
	return BOWL[-1]


func _fill(i: int) -> void:
	var level := snappedf(water[i], 0.02) # So that only a few shapes are ever made.
	_voices[i].pitch_scale = pow(2.0, (pitch(i) - 69.0) / 12.0)
	if level == _drawn[i]:
		return
	_drawn[i] = level
	if level < 0.02:
		_waters[i].mesh = null
		return
	var outline := PackedVector2Array([Vector2(0, 0.003)])
	var top := _wide(level)
	for point: Vector2 in BOWL.slice(1):
		if point.y < top.y - 0.002:
			outline.append(point - Vector2(0.0016, -0.001))
	outline.append(top - Vector2(0.0016, 0))
	outline.append(Vector2(0, top.y))
	_waters[i].mesh = Shapes.lathe(outline, Blocks.material("#bcd8d2 r0.02 a0.42"), 22)


## The note a glass gives now, as a MIDI number.
func pitch(i: int) -> float:
	return NOTES[i] + (LINES[i] - water[i]) * BEND


func is_true(i: int) -> bool:
	return absf(LINES[i] - water[i]) <= TRUE_ENOUGH


## A finger on a rim. The voice swells, and dies away by itself.
func rub(i: int, amount: float) -> void:
	if _rubbed[i] > 0.3:
		_sounded[i] = false
	_rubbed[i] = 0.0
	singing[i] = minf(singing[i] + amount, 1.0)
	if not _sounded[i] and singing[i] > 0.25:
		_sounded[i] = true
		_heard(i)
	set_process(true)


func add_water(i: int, amount: float) -> void:
	water[i] = clampf(water[i] + amount, 0.0, 0.97)
	_fill(i)
	var now := is_true(i)
	if now and not _was_true[i]:
		sound("hotel_clink", place(i) + Vector3.UP * TALL, -22.0, pow(2.0, (NOTES[i] - 76) / 12.0))
	_was_true[i] = now
	_label()


func _heard(i: int) -> void:
	_last.append(i + 1 if is_true(i) else -1)
	if _last.size() > 16:
		_last.remove_at(0)
	for tune: String in TUNES:
		var notes: Array = TUNES[tune]
		if _last.size() >= notes.size() and _last.slice(-notes.size()) == notes:
			_last.clear()
			_finish(tune)
			return


## From the empty table, somebody plays the end of it again.
func _finish(tune: String) -> void:
	if not tunes.has(tune):
		tunes.append(tune)
	played.emit(tune)
	var notes: Array = TUNES[tune]
	await get_tree().create_timer(2.2, false).timeout
	Captions.say(self, "Somewhere along the empty table, a glass answers.", 4.0)
	for note: int in notes.slice(-4):
		_answer.pitch_scale = pow(2.0, (NOTES[note - 1] - 69) / 12.0)
		_answer.volume_db = -34.0
		_answer.play()
		var swell := create_tween()
		swell.tween_property(_answer, ^"volume_db", -13.0, 0.3)
		swell.tween_property(_answer, ^"volume_db", -32.0, 0.42)
		await swell.finished
	_answer.stop()


func _on_pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		var over := _under(motion.position)
		if over.y >= 0.0:
			_point(int(over.x))
			if motion.button_mask & MOUSE_BUTTON_MASK_LEFT and over.y < RIM + 0.016:
				rub(int(over.x), clampf(motion.relative.length() * 0.0055, 0.0, 0.1))
		return
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_pour = 1.0 if button.pressed else 0.0
		return
	var key := event as InputEventKey
	if key != null and not key.echo:
		var which := int(key.physical_keycode) - KEY_1
		if which >= 0 and which < COUNT:
			if key.pressed:
				_held[which] = true
				_rubbed[which] = 1.0 # Each press is a note of its own.
				_point(which)
			else:
				_held.erase(which)
			return
		if key.physical_keycode == KEY_E:
			_pour = -1.0 if key.pressed else 0.0
			return
	if event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_action_pressed(&"left"):
		_point(posmod(_at - 1, COUNT))
	elif event.is_action_pressed(&"right"):
		_point(posmod(_at + 1, COUNT))


## The glass nearest the mouse at the height of the rims, and how far off, or -1.
func _under(at: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var level := Plane(global_basis.y.normalized(), to_global(Vector3(0, TOP + TALL, 0)))
	var hit: Variant = level.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit == null:
		return Vector2(0, -1)
	var here := to_local(hit)
	var best := Vector2(0, -1)
	for i: int in COUNT:
		var off := Vector2(here.x - place(i).x, here.z - place(i).z).length()
		if off < 0.075 and (best.y < 0.0 or off < best.y):
			best = Vector2(i, off)
	return best


func _point(i: int) -> void:
	_at = i
	_label()


func _label() -> void:
	if not _station.in_use():
		return
	_tag.show()
	_tag.position = place(_at) + Vector3(0, TALL + 0.045, -0.02)
	var off := LINES[_at] - water[_at]
	_tag.text = "in tune" if is_true(_at) else "too high, add water" if off > 0.0 else "too low, take some out"


func _process(delta: float) -> void:
	var stick := _station.stick()
	var flow := _pour if _pour != 0.0 else -stick.y if absf(stick.y) > 0.5 else 0.0
	if flow != 0.0:
		var before := water[_at]
		add_water(_at, flow * delta * 0.16)
		if flow > 0.0:
			_jug.position = place(_at) + Vector3(0.115, TALL + 0.02, 0)
			_jug.rotation.z = 1.15
			if not _pouring.playing:
				_pouring.play(randf())
			_pouring.pitch_scale = 1.1 + water[_at] * 0.7
		elif before > 0.0 and Engine.get_process_frames() % 24 == 0:
			sound("greenhouse_sip", place(_at), -22.0, 1.3)
	if flow <= 0.0:
		_jug.position = Vector3(0.46, TOP, 0.12)
		_jug.rotation.z = 0.0
		_pouring.stop()
	if _station.is_held() and _pour == 0.0:
		rub(_at, delta * 1.5)
	var any := false
	for i: int in COUNT:
		_rubbed[i] += delta
		if _held.has(i):
			rub(i, delta * 2.2)
		elif _rubbed[i] > 0.1:
			singing[i] = maxf(singing[i] - delta * 0.7, 0.0)
		var loud := singing[i]
		_glows[i].emission_energy_multiplier = loud * 1.3
		if loud > 0.01:
			any = true
			_voices[i].volume_db = linear_to_db(loud * loud) - 11.0
			if not _voices[i].playing:
				_voices[i].play(randf() * 3.0)
			_waters[i].scale.y = 1.0 + 0.012 * loud * sin(Time.get_ticks_msec() * 0.07 + i)
		elif _voices[i].playing:
			_voices[i].stop()
	if not any and not _station.in_use():
		_pouring.stop()
		set_process(false)


func capture() -> Variant:
	return {"water": Array(water), "tunes": tunes}


func restore(state: Variant) -> void:
	var kept: Array = (state as Dictionary).get("water", [])
	for i: int in mini(kept.size(), COUNT):
		water[i] = clampf(float(kept[i]), 0.0, 0.97)
		if i < _waters.size():
			_was_true[i] = is_true(i)
			_fill(i)
	tunes.clear()
	for tune: Variant in (state as Dictionary).get("tunes", []):
		tunes.append(String(tune))
