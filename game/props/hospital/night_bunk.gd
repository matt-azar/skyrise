class_name HospitalNightBunk
extends Prop
## Cass's bunk. Lying down shows the slats of the one above, where Cass has pinned
## things. Sleep there and the hospital's clocks go on without you, by twenty minutes
## or, if the alarm is not set, by forty.

const DREAMS: PackedStringArray = [
	"You dreamed of ten beds, and you were in all of them.",
	"You dreamed somebody was counting, and you were a number, and it was all right.",
	"You dreamed the building was asleep, and turned over.",
	"You dreamed of the daytime. It was very bright, and nobody whispered.",
	"You dreamed Miss Greer smiled. In the dream you did not mention it.",
	"You dreamed of soup. It is possible that this was the soup.",
]

var alarm_set := true
var naps := 0

var _station: PropStation
var _is_asleep := false
var _over: CanvasLayer
var _hour: Node3D
var _minute: Node3D
var _alarm: Interactable
var _stem: Node3D
var _cover: Node3D
var _shown := -1


func _ready() -> void:
	remember()
	_station = station("Lie down", "", Vector3(1.8, 0.3, 0.8), Vector3(0, 0.62, 0.03), Vector3(-0.62, 0.72, 0.02), Vector3(-0.2, 1.36, 0.02))
	_station.field_of_view = 80.0
	_station.began.connect(_on_lie_down)
	_station.finished.connect(func() -> void: sound("mall_beds_spring", Vector3(0, 0.5, 0), -16.0, 0.9))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if _is_asleep:
			return
		if event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
			sleep()
		elif event.is_action_pressed(&"extra"):
			_station.leave())
	_cover = pivot(Vector3(0.25, 0.505, 0))
	rounded(Vector3(1.32, 0.05, 0.84), 0.022, Vector3.ZERO, "#e9e5d8 r0.95", _cover)
	for x: float in [-0.5, -0.4, 0.5]:
		box(Vector3(0.04, 0.0515, 0.842), Vector3(x, 0, 0), "#17307f r0.95", _cover)
	_make_clock()
	Hospital.listen_to(self, "loop_haunted_sleep_breath", "Somebody is asleep in it. Nobody is in it.")


func capture() -> Variant:
	return {"alarm": alarm_set, "naps": naps}


func restore(saved: Variant) -> void:
	var from: Dictionary = saved if saved is Dictionary else {}
	naps = int(from.get("naps", 0))
	_set_alarm(bool(from.get("alarm", true)))


func _on_lie_down() -> void:
	sound("mall_beds_lie", Vector3(0, 0.5, 0), -10.0)
	_station.say_hint("[E]  Close your eyes      [Q]  Get up")


func sleep() -> void:
	if _is_asleep:
		return
	_is_asleep = true
	_station.say_hint("")
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over = CanvasLayer.new()
	_over.layer = 0 # Under the captions.
	_over.add_child(dark)
	add_child(_over)
	await _fade(dark, 1.0, 2.0)
	Captions.say(self, DREAMS[naps % DREAMS.size()], 3.6)
	await get_tree().create_timer(4.0, false).timeout
	if not is_inside_tree():
		return
	naps += 1
	var minutes := 20 if alarm_set else 40
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital._seconds += minutes * 60.0
		hospital.tell(&"slept", {"minutes": minutes})
		hospital.remark("Slept in Cass's bunk. Cass has been informed.")
	_step()
	fact("hospital_night_slept")
	if alarm_set:
		sound("hospital_night_alarm", Vector3(-1.2, 0.6, 0.2), -10.0)
	await _fade(dark, 0.0, 1.6)
	if not is_inside_tree():
		return
	_over.queue_free()
	_is_asleep = false
	Captions.say(self, "Twenty minutes, to the second." if alarm_set else "Nobody woke you. Somebody has tucked you in.", 3.4)
	_on_lie_down()


func _fade(dark: ColorRect, to: float, seconds: float) -> void:
	var fading := create_tween()
	fading.tween_property(dark, "color:a", to, seconds)
	await fading.finished


# --- The alarm clock, on the crate by the pillow


func _make_clock() -> void:
	var at := Vector3(-1.2, 0.5, 0.18)
	var clock := pivot(at)
	clock.rotation.y = 0.5
	cylinder(0.058, 0.045, Vector3(0, 0.08, 0), "#17307f r0.22", clock).rotation.x = PI / 2.0
	cylinder(0.05, 0.002, Vector3(0, 0.08, 0.0235), "#f2eee0 r0.5", clock).rotation.x = PI / 2.0
	for i: int in 12:
		var turn := i * TAU / 12.0
		box(Vector3(0.0025, 0.008, 0.001), Vector3(sin(turn) * 0.042, 0.08 + cos(turn) * 0.042, 0.0248), "#23211f r0.6", clock).rotation.z = -turn
	_hour = pivot(Vector3(0, 0.08, 0.0258), clock)
	box(Vector3(0.005, 0.026, 0.001), Vector3(0, 0.011, 0), "#23211f r0.6", _hour)
	_minute = pivot(Vector3(0, 0.08, 0.0268), clock)
	box(Vector3(0.0035, 0.038, 0.001), Vector3(0, 0.017, 0), "#23211f r0.6", _minute)
	for side: float in [-1.0, 1.0]:
		var bell := part(Shapes.sphere(Vector3(0.048, 0.034, 0.048), Blocks.material("#b9bcbc r0.28 m0.85"), 14), Vector3(side * 0.032, 0.148, 0), clock)
		bell.rotation.z = -side * 0.5
		cylinder(0.005, 0.03, Vector3(side * 0.034, 0.014, 0.004), "#b9bcbc r0.28 m0.85", clock).rotation.z = side * 0.4
	_stem = pivot(Vector3(0, 0.15, 0), clock)
	cylinder(0.004, 0.03, Vector3(0, 0.005, 0), "#b9bcbc r0.28 m0.85", _stem)
	_alarm = handle("", Vector3(0.17, 0.2, 0.12), Vector3(0, 0.09, 0), func(_player: Player) -> void:
		_set_alarm(not alarm_set)
		sound("hospital_night_key", at, -12.0, 1.4)
		Captions.say(self, "Set, for twenty minutes." if alarm_set else "Off. Nobody will wake you.", 1.8), clock)
	_set_alarm(alarm_set)
	var timer := Timer.new()
	timer.wait_time = 5.0
	timer.timeout.connect(_step)
	add_child(timer)
	timer.start()
	FloorManager.when_complete(_step)


func _set_alarm(now: bool) -> void:
	alarm_set = now
	_stem.position.y = 0.162 if now else 0.15
	_alarm.prompt = "Turn off the alarm" if now else "Set the alarm"


func _step() -> void:
	var hospital := Hospital.of(self)
	var now := int(hospital.minutes()) if hospital != null else Hospital.FIRST_MINUTE
	if now != _shown:
		_shown = now
		_hour.rotation.z = -TAU * now / 720.0
		_minute.rotation.z = -TAU * (now % 60) / 60.0
