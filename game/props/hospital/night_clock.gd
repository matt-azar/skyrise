class_name HospitalNightClock
extends Prop
## Master Clock No. 1, in its glass case. All the others step when it does. It can be
## opened, wound, and stopped with one finger on the pendulum, and then every clock in
## the hospital waits.

const DIAL := Vector3(0, 1.68, 0.035)
const HANG := Vector3(0, 1.42, -0.01)
const SWING := 0.062
const NEAR := 7.0

var is_open := false
var wound := 0.6

var _door: Node3D
var _door_handle: Interactable
var _station: PropStation
var _pendulum: Node3D
var _hour: Node3D
var _minute: Node3D
var _second: Node3D
var _weight: Node3D
var _key: Node3D
var _arm: Node3D
var _spark: MeshInstance3D
var _phase := 0.0
var _reach := 1.0 # How much of its swing the pendulum makes.
var _beat := 0
var _shown := -1
var _was_held := false
var _held_for := 0.0


func _ready() -> void:
	remember()
	_make_movement()
	_station = station("Look at the movement", "[Space]  Hold the pendulum      [D]  Wind it      [Q]  Step away",
			Vector3(0.46, 1.2, 0.1), Vector3(0, 1.35, 0.06), Vector3(0.1, 1.34, 0.78), Vector3(0.0, 1.3, 0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			wind()
		elif event.is_action_pressed(&"extra"):
			_station.leave())
	_station.finished.connect(func() -> void: _hold(false))
	_make_door()
	Hospital.listen_to(self, "loop_hospital_clock", "The one the others are listening to.")
	var timer := Timer.new() # It swings only for company.
	timer.wait_time = 0.7
	timer.timeout.connect(func() -> void:
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		set_process(player != null and player.global_position.distance_to(global_position) < NEAR))
	add_child(timer)
	timer.start()
	set_process(false)
	FloorManager.when_complete(_show_time)


func capture() -> Variant:
	return {"open": is_open, "wound": wound}


func restore(saved: Variant) -> void:
	var from: Dictionary = saved if saved is Dictionary else {}
	wound = clampf(float(from.get("wound", 0.6)), 0.0, 1.0)
	_weight.position.y = _weight_at()
	swing_door(bool(from.get("open", false)), true)


func swing_door(now: bool, instant := false) -> void:
	is_open = now
	_door_handle.prompt = "Close the case" if now else "Open the case"
	HospitalNight.allow(_station, now)
	if instant:
		_door.rotation.y = -1.9 if now else 0.0
		return
	sound("cupboard_open" if now else "cupboard_close", DIAL, -14.0, 0.9)
	create_tween().tween_property(_door, "rotation:y", -1.9 if now else 0.0, 0.6).set_trans(Tween.TRANS_SINE)


func wind() -> void:
	if wound >= 1.0:
		Captions.say(self, "Fully wound. It would have been polite and gone on anyway.", 2.4)
		return
	wound = minf(wound + 0.2, 1.0)
	sound("hospital_night_wind", _key.position, -10.0)
	create_tween().tween_property(_key, "rotation:z", _key.rotation.z - TAU, 0.9)
	create_tween().tween_property(_weight, "position:y", _weight_at(), 0.9)


func _weight_at() -> float:
	return lerpf(0.72, 1.18, wound)


## A finger on the pendulum, and the whole hospital waits.
func _hold(now: bool) -> void:
	if now == _was_held:
		return
	_was_held = now
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.set_process(not now)
	if now:
		_held_for = 0.0
		sound("hospital_night_tick", _pendulum.position, -16.0, 0.7)
		Captions.say(self, "Every clock in the building stops. Nobody minds.", 3.0)
	else:
		if _held_for > 1.5:
			Captions.say(self, "They go on, as if you had only asked them to wait.", 3.0)
			HospitalNight.tell(self, &"pendulum")
			if hospital != null:
				hospital.remark("Stopped the time, briefly. Gave it back.")


func _exit_tree() -> void:
	_hold(false)


func _process(delta: float) -> void:
	var held := _station.is_held() if _station.in_use() else false
	_hold(held)
	if held:
		_held_for += delta
	_reach = move_toward(_reach, 0.0 if held else 1.0, delta * (3.0 if held else 0.6))
	if not held:
		_phase += delta * PI # Two seconds, there and back.
	_pendulum.rotation.z = sin(_phase) * SWING * _reach
	var beat := floori(_phase / PI)
	if beat != _beat and not held:
		_beat = beat
		sound("hospital_night_tick", HANG, -22.0, 1.0 if beat % 2 == 0 else 0.94)
		_second.rotation.z = -TAU * (beat % 60) / 60.0
		_show_time()


func _show_time() -> void:
	var hospital := Hospital.of(self)
	var now := int(hospital.minutes()) if hospital != null else Hospital.FIRST_MINUTE
	if now == _shown:
		return
	var is_first := _shown < 0
	_shown = now
	_hour.rotation.z = -TAU * now / 720.0
	_minute.rotation.z = -TAU * (now % 60) / 60.0
	if is_first or not is_inside_tree():
		return
	# The arm drops, and tells the others.
	var drop := create_tween()
	drop.tween_property(_arm, "rotation:z", -0.35, 0.05)
	drop.tween_callback(func() -> void: _spark.visible = true)
	drop.tween_interval(0.12)
	drop.tween_callback(func() -> void: _spark.visible = false)
	drop.tween_property(_arm, "rotation:z", 0.1, 0.25)
	sound("hospital_clock_step", _arm.position, -12.0, 0.85)


func _make_movement() -> void:
	for i: int in 60:
		if i % 5 == 0:
			var turn := i * TAU / 60.0
			box(Vector3(0.006, 0.026 if i % 15 else 0.036, 0.0015), DIAL + Vector3(sin(turn), cos(turn), 0) * 0.158 + Vector3(0, 0, 0.0008), "#23211f r0.6").rotation.z = -turn
	HospitalNight.small_words(self, "HALE MEMORIAL", 0.014, DIAL + Vector3(0, 0.062, 0.002), Color("17307f"), "serif_bold")
	_hour = pivot(DIAL + Vector3(0, 0, 0.004))
	box(Vector3(0.011, 0.1, 0.0015), Vector3(0, 0.04, 0), "#17307f r0.3", _hour)
	_minute = pivot(DIAL + Vector3(0, 0, 0.007))
	box(Vector3(0.007, 0.155, 0.0015), Vector3(0, 0.062, 0), "#17307f r0.3", _minute)
	ball(0.008, DIAL + Vector3(0, 0, 0.008), "#b58a3e r0.25 m0.9")
	_second = pivot(DIAL + Vector3(0, -0.075, 0.003))
	box(Vector3(0.0018, 0.036, 0.001), Vector3(0, 0.012, 0), "#8a2018 r0.4", _second)
	_pendulum = pivot(HANG)
	cylinder(0.004, 0.62, Vector3(0, -0.31, 0), "#b9bcbc r0.28 m0.85", _pendulum)
	var bob := pivot(Vector3(0, -0.62, 0), _pendulum)
	for side: float in [-1.0, 1.0]: # Two jars of mercury, as good clocks had.
		cylinder(0.026, 0.13, Vector3(side * 0.03, 0, 0), "#d8dce0 r0.06 m1", bob)
		cylinder(0.029, 0.014, Vector3(side * 0.03, 0.07, 0), "#b58a3e r0.25 m0.9", bob)
		cylinder(0.029, 0.014, Vector3(side * 0.03, -0.07, 0), "#b58a3e r0.25 m0.9", bob)
	rounded(Vector3(0.12, 0.012, 0.03), 0.004, Vector3(0, 0.082, 0), "#b58a3e r0.25 m0.9", bob)
	rounded(Vector3(0.12, 0.012, 0.03), 0.004, Vector3(0, -0.082, 0), "#b58a3e r0.25 m0.9", bob)
	_weight = pivot(Vector3(0.17, _weight_at(), 0.0))
	cylinder(0.024, 0.15, Vector3.ZERO, "#b58a3e r0.25 m0.9", _weight)
	cylinder(0.0015, 0.5, Vector3(0, 0.32, 0), "#8a7a5a r0.6", _weight)
	_key = pivot(Vector3(0.17, 1.44, 0.03))
	cylinder(0.022, 0.012, Vector3.ZERO, "#b58a3e r0.25 m0.9", _key).rotation.x = PI / 2.0
	rounded(Vector3(0.05, 0.016, 0.006), 0.002, Vector3(0, 0, 0.012), "#b58a3e r0.25 m0.9", _key)
	_arm = pivot(Vector3(-0.19, 1.42, 0.0))
	box(Vector3(0.085, 0.008, 0.012), Vector3(0.036, 0, 0), "#b58a3e r0.25 m0.9", _arm)
	ball(0.008, Vector3(0.078, 0, 0), "#23211f r0.4", _arm)
	_arm.rotation.z = 0.1
	_spark = ball(0.006, Vector3(-0.112, 1.39, 0.004), "#9ac0ff g6")
	_spark.visible = false


func _make_door() -> void:
	_door = pivot(Vector3(-0.27, 1.27, 0.158))
	var middle := Vector3(0.27, 0, 0)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.05, 1.5, 0.024), 0.005, middle + Vector3(side * 0.245, 0, 0), "hospital_birch", _door)
		rounded(Vector3(0.49, 0.05, 0.024), 0.005, middle + Vector3(0, side * 0.725, 0), "hospital_birch", _door)
	box(Vector3(0.44, 1.4, 0.004), middle, "glass", _door)
	ball(0.012, middle + Vector3(0.245, 0, 0.018), "#b58a3e r0.25 m0.9", _door)
	_door_handle = handle("", Vector3(0.54, 1.5, 0.04), middle, func(_player: Player) -> void: swing_door(not is_open), _door)
	swing_door(false, true)
