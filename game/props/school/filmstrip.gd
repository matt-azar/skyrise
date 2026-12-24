extends Prop
## A filmstrip projector beside a record player. The record beeps when it is
## time to turn the knob. Left alone with nobody looking, it is turned anyway.
##
## The origin is on top of the cart. It throws its picture toward -Z.

const FRAMES: Array[String] = ["film_title", "film_tim", "film_leaving", "film_waits", "film_count", "film_bedtime", "film_door", "film_still", "film_coat", "film_later", "film_last", "film_talk", "film_tim_far", "film_end"]
const PLATTER := Vector3(-0.27, 0.1, 0.02)
const KNOB := Vector3(0.31, 0.16, 0.06)
const PATIENCE := 9.0

@export var screen := Vector3(0, 0.9, -3.0)
@export var screen_height := 1.5

var frame := 0
var running := false
var is_waiting := false # For the knob.

var _picture: MeshInstance3D
var _lamp: OmniLight3D
var _voice: Voice
var _record: AudioStreamPlayer3D
var _fan: AudioStreamPlayer3D
var _platter: Node3D
var _arm: Node3D
var _knob: Node3D
var _start: Interactable
var _waited := 0.0


func _ready() -> void:
	remember()
	_picture = part(null, screen)
	_lamp = lamp(Vector3(0.1, 0.42, -0.1), Color("ffe2b0"), 0.35, 1.8)
	_voice = Voice.add_to(self, PLATTER)
	_voice.earshot = 11.0
	_voice.said.connect(func(_line: String) -> void:
		if running:
			sound("school_film_beep", PLATTER, -7.0)
			is_waiting = true
			_waited = 0.0
			if frame == 0:
				_voice.line = "")
	_platter = pivot(PLATTER)
	cylinder(0.125, 0.012, Vector3(0, 0.006, 0), "#2a2b2c r0.5", _platter)
	cylinder(0.12, 0.004, Vector3(0, 0.014, 0), "#121213 r0.25", _platter)
	cylinder(0.042, 0.005, Vector3(0, 0.0145, 0), "#b8602e r0.6", _platter)
	box(Vector3(0.03, 0.001, 0.008), Vector3(0.02, 0.0176, 0), "#efe3c4 r0.7", _platter)
	_arm = pivot(PLATTER + Vector3(0.155, 0.045, -0.1))
	tube([Vector3.ZERO, Vector3(0, 0.004, 0.13), Vector3(-0.02, -0.012, 0.17)], 0.004, SchoolKit.CHROME, _arm)
	cylinder(0.014, 0.04, Vector3(0, -0.015, 0), SchoolKit.STEEL, _arm)
	_knob = pivot(KNOB)
	cylinder(0.026, 0.03, Vector3.ZERO, "#1a1b1c r0.4", _knob).rotation.z = PI / 2.0
	box(Vector3(0.034, 0.008, 0.044), Vector3(0.004, 0, 0), "#d8d2c2 r0.4", _knob)
	_start = handle("Start the record", Vector3(0.36, 0.2, 0.36), PLATTER + Vector3(0, 0.03, 0), func(_player: Player) -> void: start(not running))
	handle("Turn the knob", Vector3(0.12, 0.14, 0.16), KNOB, func(_player: Player) -> void: turn())
	_show()


func capture() -> Variant:
	return {"frame": frame, "running": running}


func restore(state: Variant) -> void:
	frame = int(state.frame)
	_show()


func start(on: bool) -> void:
	running = on
	is_waiting = false
	if _record == null:
		_record = loop("loop_school_record", PLATTER, -14.0, 14.0)
		_fan = loop("loop_school_projector", Vector3(0.12, 0.2, 0), -14.0, 14.0)
	if on:
		if frame == FRAMES.size() - 1:
			frame = 0
		sound("school_needle", PLATTER, -8.0)
		_record.play()
		_fan.play()
		_say()
		fact("school_filmstrip")
	else:
		_record.stop()
		_fan.stop()
		_voice.quiet()
	_show()


func turn() -> void:
	sound("school_film_advance", KNOB, -5.0)
	create_tween().tween_property(_knob, "rotation:x", _knob.rotation.x + TAU / 4.0, 0.18)
	frame = (frame + 1) % FRAMES.size()
	is_waiting = false
	if running:
		_say()
	_show()


func _say() -> void:
	_voice.speak("school/film_%d" % (frame + 1))


func _show() -> void:
	_picture.visible = running
	_lamp.visible = running
	_picture.mesh = SchoolKit.picture(FRAMES[frame], Vector2(screen_height * 4.0 / 3.0, screen_height), 1.0)
	_picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_start.prompt = "Lift the needle" if running else "Start the record"


func _process(delta: float) -> void:
	_arm.rotation.y = lerp_angle(_arm.rotation.y, -0.55 - frame * 0.03 if running else 0.0, 1.0 - exp(-5.0 * delta))
	if not running:
		return
	_platter.rotation.y -= delta * TAU * 0.55
	if not is_waiting:
		return
	_waited += delta
	if frame == FRAMES.size() - 1:
		if _waited > 3.0:
			start(false)
	elif _waited > PATIENCE and not SchoolKit.is_watched(self, to_global(KNOB)):
		turn()
