class_name TvTransmitter
extends Prop
## The transmitter panel. Filaments, two knife switches, power, then the sign-on
## key: a lamp marks the next step. Signing off runs the same way backward and
## ends in silence. Receivers get snow while there is no carrier.

const GROUP := &"tv_transmitter"
const SOURCE := &"continuity"
const WARM_SECONDS := 4.0

## Each step's name, in sign-on order.
enum Step { FILAMENTS, LEFT, RIGHT, POWER, KEY }

var filaments := true
var knives: Array[bool] = [true, true]
var power := 3
var signed_on := true

var _warm := 1.0
var _ceremony := false
var _closing := false # After signing off, the lamp leads down to silence.
var _before := "card"
var _picture: ContinuityPicture
var _net: TvNet
var _needles: Array[Node3D] = []
var _blades: Array[Node3D] = []
var _marks: Array[MeshInstance3D] = []
var _filament: Node3D
var _dial: Node3D
var _handles: Array[Interactable] = []
var _tubes: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _hum: AudioStreamPlayer3D
var _anthem: AudioStreamPlayer3D
var _voice: Voice


static func has_carrier(from: Node) -> bool:
	var found := from.get_tree().get_first_node_in_group(GROUP) as TvTransmitter
	return found == null or found.is_radiating()


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_picture = ContinuityPicture.new()
	_net = TvNet.of(self)
	_net.add_picture(SOURCE, "Continuity", _picture)
	for i: int in 3:
		_needles.append(_meter(Vector3(-0.72 + i * 0.72, 1.86, 0.32), ["PLATE VOLTS", "PLATE CURRENT", "FORWARD POWER"][i]))
	# Filament switch.
	_filament = pivot(Vector3(-1.02, 1.16, 0.33))
	box(Vector3(0.05, 0.1, 0.03), Vector3(0, 0.02, 0.02), "#c9652a r0.4", _filament)
	_step(Step.FILAMENTS, "FILAMENTS", -1.02, 0.24, func() -> void: _set_filaments(not filaments))
	for i: int in 2:
		var x := -0.62 + i * 0.36
		for y: float in [1.04, 1.28]:
			box(Vector3(0.09, 0.03, 0.05), Vector3(x, y, 0.335), "#b08a45 r0.3 m1")
		var blade := pivot(Vector3(x, 1.04, 0.36))
		for side: float in [-0.028, 0.028]:
			box(Vector3(0.012, 0.27, 0.02), Vector3(side, 0.13, 0), "#c8843c r0.25 m1", blade)
		cylinder(0.018, 0.16, Vector3(0, 0.28, 0.0), "#0f1013 r0.4", blade).rotation.z = PI / 2.0
		_blades.append(blade)
		_step([Step.LEFT, Step.RIGHT][i], ["MAIN", "PLATE"][i], x, 0.3, _throw.bind(i))
	_dial = pivot(Vector3(0.18, 1.16, 0.34))
	cylinder(0.075, 0.03, Vector3.ZERO, "#1a1b1f r0.4", _dial).rotation.x = PI / 2.0
	box(Vector3(0.008, 0.06, 0.004), Vector3(0, 0.042, 0.017), "#d9cfb8 r0.5", _dial)
	_step(Step.POWER, "POWER", 0.18, 0.3, _turn_power)
	rounded(Vector3(0.2, 0.12, 0.05), 0.015, Vector3(0.72, 1.16, 0.33), "#c9652a r0.35 g0.5")
	words("SIGN\nON / OFF", 0.034, Vector3(0.72, 1.16, 0.357), Color("#f3ead3"), "bold")
	_step(Step.KEY, "CONTINUITY", 0.72, 0.36, _turn_key)
	for i: int in 5: # The output tubes, behind a window.
		_tubes.append(lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.044, 0.12), Vector2(0.026, 0.19), Vector2(0, 0.2)], Vector3(-0.42 + i * 0.21, 0.5, 0.345), "#ff7a2a r0.3 g1.1"))
	_light = lamp(Vector3(0, 0.62, 0.6), Color("#ff9a50"), 0.5, 2.2)
	_hum = loop("loop_tv_hum", Vector3(0, 0.6, 0.2), -20.0, 9.0)
	_anthem = loop("tv_anthem", Vector3(0, 1.9, 0.4), -4.0, 30.0)
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.4), -4.0)
	_show()


func capture() -> Variant:
	return {"filaments": filaments, "knives": knives, "power": power, "signed_on": signed_on, "before": _before}


func restore(saved: Variant) -> void:
	var old := saved as Dictionary
	filaments = bool(old.get("filaments", true))
	for i: int in 2:
		knives[i] = bool((old.get("knives", [true, true]) as Array)[i])
	power = int(old.get("power", 3))
	signed_on = bool(old.get("signed_on", true))
	_before = String(old.get("before", "card"))
	_warm = 1.0 if filaments else 0.0
	_picture.start(ContinuityPicture.Mode.CARD if signed_on else ContinuityPicture.Mode.DARK)
	_show()


func is_radiating() -> bool:
	return filaments and knives[0] and knives[1] and power > 0 and signed_on


## What the lamp points at. Signing on goes up the list, signing off down it.
func next_step() -> int:
	if _ceremony:
		return -1
	if signed_on:
		if not is_radiating():
			return _first_missing()
		return Step.KEY
	if _closing:
		return Step.POWER if power > 0 else Step.RIGHT if knives[1] else Step.LEFT if knives[0] else Step.FILAMENTS
	return _first_missing() if _first_missing() >= 0 else Step.KEY


func _first_missing() -> int:
	if not filaments or _warm < 1.0:
		return Step.FILAMENTS
	if not knives[0]:
		return Step.LEFT
	if not knives[1]:
		return Step.RIGHT
	return Step.POWER if power < 3 else -1


func _set_filaments(now: bool) -> void:
	if not now and (knives[0] or knives[1]):
		_balk("Open both knife switches first.")
		return
	filaments = now
	sound("breaker", _filament.position, -6.0)
	if not now:
		_closing = false
		Captions.say(self, "The transmitter is off.")
	else:
		Captions.say(self, "The filaments are warming up.")


func _throw(which: int) -> void:
	if not knives[which] and _warm < 1.0:
		_balk("The filaments are not warm yet.")
		return
	knives[which] = not knives[which]
	sound("tv_knife", _blades[which].position, -2.0)
	_spark(_blades[which].position + Vector3(0, 0.25, 0.02))


func _turn_power() -> void:
	if not (knives[0] and knives[1]):
		power = 0
		_balk("No plate voltage. Close both knife switches.")
		return
	if _closing:
		power = maxi(power - 1, 0)
	else:
		power = power + 1 if power < 3 else 0
	sound("tv_clunk", _dial.position, -4.0, 0.9 + power * 0.08)


func _turn_key() -> void:
	if _ceremony:
		return
	if not signed_on and _first_missing() >= 0:
		_balk("The transmitter is not ready. Follow the blinking lamp.")
		return
	_ceremony = true
	_run(not signed_on)


func _run(turning_on: bool) -> void:
	sound("tv_clunk", Vector3(0.72, 1.16, 0.35), -4.0)
	if not turning_on:
		_before = String(_net.program) if _net.program != SOURCE else "card"
	signed_on = true # The carrier is up for all of it.
	_picture.start(ContinuityPicture.Mode.SIGN_ON if turning_on else ContinuityPicture.Mode.SIGN_OFF)
	_net.cut(SOURCE)
	_anthem.play()
	_voice.speak("tv_tapes/" + ("sign_on" if turning_on else "sign_off"))
	_show()
	await get_tree().create_timer(ContinuityPicture.SECONDS).timeout
	_ceremony = false
	signed_on = turning_on
	fact("sign_on" if turning_on else "sign_off")
	if turning_on:
		_picture.start(ContinuityPicture.Mode.CARD)
		_net.cut(StringName(_before))
		Captions.say(self, "On the air.")
	else:
		_picture.start(ContinuityPicture.Mode.DARK)
		_closing = true
		Captions.say(self, "Signed off. Turn the power down.")
	_show()


func _balk(why: String) -> void:
	sound("wrong", Vector3(0, 1.2, 0.3), -14.0)
	Captions.say(self, why)


func _spark(at: Vector3) -> void:
	var flash := ball(0.03, at, "#cfe0ff g8")
	create_tween().tween_property(flash, "scale", Vector3.ONE * 0.01, 0.15)
	get_tree().create_timer(0.2).timeout.connect(flash.queue_free)


func _process(delta: float) -> void:
	var was := _warm
	_warm = move_toward(_warm, 1.0 if filaments else 0.0, delta / WARM_SECONDS)
	if was < 1.0 and _warm >= 1.0:
		sound("tv_clunk", _filament.position, -10.0, 1.4)
		_show()
	var volts := 0.72 if filaments and knives[0] and _warm >= 1.0 else 0.0
	var current := volts * (0.3 + power * 0.2) if knives[1] else 0.0
	var goals: Array[float] = [volts, current, current * 1.15 * (power / 3.0)]
	for i: int in 3:
		var shiver := sin(Time.get_ticks_msec() * (0.004 + i * 0.0013)) * 0.008 if goals[i] > 0.0 else 0.0
		_needles[i].rotation.z = lerp_angle(_needles[i].rotation.z, lerpf(0.85, -0.85, goals[i] + shiver), 1.0 - exp(-4.0 * delta))
	var glow := _warm * (0.5 + 0.17 * power)
	_light.light_energy = 0.8 * glow
	for tube_part: MeshInstance3D in _tubes:
		tube_part.visible = glow > 0.02
		tube_part.transparency = 1.0 - clampf(glow, 0.0, 1.0)
	if (_warm > 0.1) != _hum.playing:
		if _warm > 0.1:
			_hum.play()
		else:
			_hum.stop()
	_hum.volume_db = -30.0 + 12.0 * glow
	var next := next_step()
	for i: int in _marks.size():
		_marks[i].visible = i == next and fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.6


func _show() -> void:
	_filament.rotation.x = -0.35 if filaments else 0.35
	for i: int in 2:
		create_tween().tween_property(_blades[i], "rotation:x", 0.0 if knives[i] else 1.15, 0.12)
	_dial.rotation.z = 1.2 - power * 0.8
	_handles[Step.FILAMENTS].prompt = "Filaments: " + ("on" if filaments else "off")
	_handles[Step.LEFT].prompt = ("Open" if knives[0] else "Close") + " the main switch"
	_handles[Step.RIGHT].prompt = ("Open" if knives[1] else "Close") + " the plate switch"
	_handles[Step.POWER].prompt = "Power: " + ["none", "low", "medium", "full"][power]
	_handles[Step.KEY].prompt = "Sign off" if signed_on else "Sign on"
	_handles[Step.KEY].enabled = not _ceremony


func _step(_which: int, title: String, x: float, wide: float, action: Callable) -> void:
	words(title, 0.034, Vector3(x, 1.42, 0.316), Color("#f3ead3"), "sign")
	cylinder(0.018, 0.006, Vector3(x, 1.475, 0.315), "#3a2010 r0.4").rotation.x = PI / 2.0
	var mark := cylinder(0.017, 0.008, Vector3(x, 1.475, 0.316), "#ffae3c g2")
	mark.rotation.x = PI / 2.0
	_marks.append(mark)
	_handles.append(handle(title, Vector3(wide, 0.46, 0.14), Vector3(x, 1.18, 0.37), func(_player: Player) -> void:
		action.call()
		_show()))


func _meter(at: Vector3, title: String) -> Node3D:
	rounded(Vector3(0.5, 0.36, 0.05), 0.02, at, "#0f1013 r0.3")
	box(Vector3(0.44, 0.27, 0.052), at + Vector3(0, 0.02, 0), "#f0d8a0 r0.6 g0.7")
	for i: int in 11:
		var tick := pivot(at + Vector3(0, -0.13, 0.028))
		tick.rotation.z = lerpf(0.85, -0.85, i / 10.0)
		box(Vector3(0.004 if i % 5 else 0.008, 0.03, 0.001), Vector3(0, 0.215, 0), "#14213d r0.6" if i < 8 else "#b03020 r0.6", tick)
	words(title, 0.028, at + Vector3(0, -0.075, 0.029), Color("#14213d"), "sign")
	var needle := pivot(at + Vector3(0, -0.13, 0.031))
	box(Vector3(0.005, 0.2, 0.002), Vector3(0, 0.1, 0), "#b03020 r0.5", needle)
	cylinder(0.022, 0.012, Vector3.ZERO, "#0f1013 r0.3", needle).rotation.x = PI / 2.0
	return needle
