class_name HauntedSingingGlasses
extends HauntedProp
## Twelve glasses of water that sing when a rim is rubbed. The player's side is +Z.

const TOP := 0.8
const COUNT := 12
const NOTES: Array[int] = [57, 59, 60, 62, 64, 65, 68, 69, 71, 72, 74, 76]
const RIM := 0.036
const TALL := 0.15
const KEYS: Array[Key] = [KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y]

## How loudly each glass sings, from 0 to 1.
var singing := PackedFloat32Array()

var _voices: Array[AudioStreamPlayer3D] = []
var _held: Dictionary[int, bool] = {}
var _station: PropStation
var _waters: Array[Node3D] = []


static func place(which: int) -> Vector3:
	return Vector3(((which % 6) - 2.5) * 0.105 + (0.026 if which >= 6 else -0.026), TOP, 0.055 if which < 6 else -0.06)


func _ready() -> void:
	singing.resize(COUNT)
	for i: int in COUNT:
		var glass := pivot(place(i))
		lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.002), Vector2(0.005, 0.008), Vector2(0.004, 0.05), Vector2(0.012, 0.062), Vector2(0.032, 0.085), Vector2(0.038, 0.115), Vector2(RIM, TALL), Vector2(RIM - 0.0015, TALL), Vector2(0.036, 0.115), Vector2(0.03, 0.087), Vector2(0, 0.066)], Vector3.ZERO, "#e2efee r0.03 a0.2", glass)
		var full := lerpf(0.125, 0.082, i / float(COUNT - 1)) # The fuller, the lower.
		lathe([Vector2(0, 0.0665), Vector2(0.029, 0.0875), Vector2(0.0345 if full > 0.1 else 0.03, full), Vector2(0, full)], Vector3.ZERO, "#a9c8c4 r0.02 a0.4", glass)
		_waters.append(glass)
		var speaker := loop("loop_haunted_parlor_glass", place(i) + Vector3.UP * TALL, -60.0, 14.0)
		speaker.pitch_scale = pow(2.0, (NOTES[i] + 12 - 69) / 12.0)
		_voices.append(speaker)
	_station = station("Play the glasses", "Hold the mouse and circle a rim, or hold [A] to [H] and [Q] to [Y]      [Esc]  Leave", Vector3(0.74, 0.2, 0.32), Vector3(0, TOP + 0.1, 0), Vector3(0, TOP + 0.56, 0.36), Vector3(0, TOP + 0.1, 0.0))
	_station.wants_mouse = true
	_station.field_of_view = 56.0
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void: _held.clear())
	set_process(false)
	Blocks.light_from_probes(self)


## Rubs a rim. The voice swells and dies away by itself.
func rub(which: int, amount: float) -> void:
	singing[which] = minf(singing[which] + amount, 1.0)
	set_process(true)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and not key.echo:
		var which := KEYS.find(key.physical_keycode)
		if which >= 0:
			if key.pressed:
				_held[which] = true
			else:
				_held.erase(which)
			set_process(true)
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var camera := get_viewport().get_camera_3d()
		var level := Plane(global_basis.y.normalized(), to_global(Vector3(0, TOP + TALL, 0)))
		var hit: Variant = level.intersects_ray(camera.project_ray_origin(motion.position), camera.project_ray_normal(motion.position))
		if hit == null:
			return
		var at := to_local(hit)
		for i: int in COUNT:
			var away := Vector2(at.x - place(i).x, at.z - place(i).z).length()
			if away < RIM + 0.014:
				rub(i, clampf(motion.relative.length() * 0.006, 0.0, 0.12))


func _process(delta: float) -> void:
	var any := false
	for i: int in COUNT:
		if _held.has(i):
			singing[i] = minf(singing[i] + delta * 1.4, 1.0)
		else:
			singing[i] = maxf(singing[i] - delta * 0.65, 0.0)
		var loud := singing[i]
		if loud > 0.01:
			any = true
			_voices[i].volume_db = linear_to_db(loud * loud) - 10.0
			if not _voices[i].playing:
				_voices[i].play(randf() * 3.0)
			_waters[i].position.x = place(i).x + sin(Time.get_ticks_msec() * 0.09 + i) * 0.0005 * loud
		elif _voices[i].playing:
			_voices[i].stop()
	if not any and _held.is_empty():
		set_process(false)
