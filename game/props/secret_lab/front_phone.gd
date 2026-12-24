class_name LabFrontPhone
extends Prop
## A wall telephone with a dial. Everybody left something on their line before going
## home. Once, about halfway through the visit, the nearest one rings.

const DIAL := Vector3(0, 0.02, 0.105)
const REST := Vector3(0, 0.155, 0.085)
const EXTENSIONS: Dictionary[int, String] = {1: "tull", 2: "vail", 3: "halasz", 4: "okafor", 5: "rourke", 6: "crane", 7: "dell"}
const CALL_AT := 4 # Stamps.
const CORD := Vector3(-0.05, -0.135, 0.05) # Where it leaves the case.
const LIFTED := Vector3(-0.2, 0.035, 0.17)
const HEARD := 7.0

var is_lifted := false
var is_ringing := false
var line := ""

var _station: PropStation
var _wheel: Node3D
var _handset: Node3D
var _voice: Voice
var _cord: MeshInstance3D
var _cords: Array[ArrayMesh] = [] # Hung up, and lifted.
var _bell: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _tone: AudioStreamPlayer3D
var _calls := 0 # Counts what was dialed, so an old call never answers a new one.


func _ready() -> void:
	add_to_group(&"lab_front_phones")
	part(LabFrontKit.picture("dial"), DIAL)
	part(LabFrontKit.picture("directory"), Vector3(0.27, 0.0, 0.004))
	_wheel = pivot(DIAL + Vector3(0, 0, 0.002))
	var made: Array = [[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.024, 0.005), Vector2(0, 0.007)]), Blocks.material("#b9bcbd r0.3 m0.9"), 20), LabFrontKit.at(0, 0, 0, Vector3(PI / 2.0, 0, 0))]]
	for r: float in [0.0295, 0.054]:
		made.append([Shapes.lathe(PackedVector2Array([Vector2(r, 0), Vector2(r + 0.0015, 0.0025), Vector2(r, 0.004), Vector2(r - 0.0015, 0.0025), Vector2(r, 0)]), Blocks.material("#b9bcbd r0.3 m0.9"), 28), LabFrontKit.at(0, 0, 0, Vector3(PI / 2.0, 0, 0))])
	for i: int in 10:
		var angle := deg_to_rad(60 + i * 27)
		made.append([Shapes.lathe(PackedVector2Array([Vector2(0.0098, 0), Vector2(0.0115, 0.002), Vector2(0.0098, 0.0035), Vector2(0.0085, 0.002), Vector2(0.0098, 0)]), Blocks.material("#b9bcbd r0.3 m0.9"), 14),
			LabFrontKit.at(cos(angle) * 0.0418, sin(angle) * 0.0418, 0, Vector3(PI / 2.0, 0, 0))])
	part(LabFrontKit.join(made), Vector3.ZERO, _wheel).visibility_range_end = 6.0
	box(Vector3(0.012, 0.004, 0.004), DIAL + Vector3(0.046, -0.026, 0.004), "#b9bcbd r0.3 m0.9").rotation.z = 0.5
	_handset = pivot(REST)
	var black := "#17130f r0.3"
	part(LabFrontKit.join([[Blocks.rounded_mesh(Vector3(0.16, 0.024, 0.028), 0.01, black), LabFrontKit.at(0, 0.012, 0.012)],
		[Shapes.lathe(PackedVector2Array([Vector2(0, -0.02), Vector2(0.026, -0.018), Vector2(0.028, -0.006), Vector2(0.014, 0.012), Vector2(0, 0.014)]), Blocks.material(black), 16), LabFrontKit.at(-0.085, 0.004, 0.008)],
		[Shapes.lathe(PackedVector2Array([Vector2(0, -0.02), Vector2(0.026, -0.018), Vector2(0.028, -0.006), Vector2(0.014, 0.012), Vector2(0, 0.014)]), Blocks.material(black), 16), LabFrontKit.at(0.085, 0.004, 0.008)]]), Vector3.ZERO, _handset)
	_cords = [LabFrontKit.coil(CORD, REST + Vector3(-0.1, -0.012, 0.01), 0.21, 26, black), LabFrontKit.coil(CORD, LIFTED + Vector3(-0.012, -0.1, 0.004), 0.1, 26, black)]
	_cord = part(_cords[0], Vector3.ZERO)
	_cord.visibility_range_end = 9.0
	_station = station("Use the telephone", "[1]-[8], [0]  Dial     [Esc]  Hang up", Vector3(0.52, 0.42, 0.16), Vector3(0.1, 0.04, 0.09), Vector3(0.04, 0.08, 0.56), Vector3(0.04, 0.01, 0))
	_station.field_of_view = 50.0
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var key := event as InputEventKey
		if key == null or not key.pressed or key.echo:
			return
		var picked := Captions.picked(event)
		if picked >= 0:
			dial(picked + 1)
		elif key.physical_keycode in [KEY_0, KEY_KP_0]:
			dial(0))
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.12), -3.0)
	_voice.earshot = 2.5
	_voice.said.connect(func(_id: String) -> void:
		sound("click", DIAL, -16.0)
		line = "")
	_bell = loop("loop_phone_ring", Vector3.ZERO, -7.0, 24.0)
	_hum = loop("loop_lab_front_line", Vector3(0, 0.1, 0.1), -26.0, 3.0)
	_tone = loop("loop_phone_dial", Vector3(0, 0.1, 0.1), -20.0, 3.0)
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_maybe_ring)
	add_child(clock)


func _maybe_ring() -> void:
	var lab := SecretLab.of(self)
	if lab == null or is_lifted or lab.stamps().size() < CALL_AT or lab.memory.has("front_called"):
		_ring(false)
		return
	var player := LabFrontKit.player(self)
	var nearest: Node = null
	var least := HEARD
	for phone: Node in get_tree().get_nodes_in_group(&"lab_front_phones"):
		var away := (phone as Node3D).global_position.distance_to(player.global_position)
		if away < least:
			least = away
			nearest = phone
	_ring(nearest == self and player.station == null)


func _ring(now: bool) -> void:
	if now == is_ringing:
		return
	is_ringing = now
	_bell.playing = now
	_station.prompt = "Answer the telephone" if now else "Use the telephone"


func _lift() -> void:
	is_lifted = true
	_calls += 1
	_cord.mesh = _cords[1]
	sound("phone_lift", REST, -8.0)
	create_tween().tween_property(_handset, "transform", Transform3D(Basis.from_euler(Vector3(0.0, 0.55, 1.5)), LIFTED), 0.3).set_trans(Tween.TRANS_SINE)
	if is_ringing:
		_ring(false)
		var lab := SecretLab.of(self)
		if lab != null:
			lab.memory["front_called"] = true
		_say("call")
	else:
		_tone.play()


func _hang_up() -> void:
	is_lifted = false
	_calls += 1
	line = ""
	if not _voice.is_inside_tree(): # The whole floor is going away.
		return
	_cord.mesh = _cords[0]
	_voice.quiet()
	_tone.stop()
	_hum.stop()
	sound("phone_hang", REST, -8.0)
	create_tween().tween_property(_handset, "transform", Transform3D(Basis.IDENTITY, REST), 0.25).set_trans(Tween.TRANS_SINE)


func dial(number: int) -> void:
	_calls += 1
	var mine := _calls
	_voice.quiet()
	line = ""
	_tone.stop()
	_hum.play()
	sound("lab_front_dial", DIAL, -8.0, 1.12 - 0.02 * (number if number > 0 else 10))
	var turn := deg_to_rad(27.0 * (number if number > 0 else 10) + 35.0)
	var wind := create_tween()
	wind.tween_property(_wheel, "rotation:z", -turn, 0.28).set_trans(Tween.TRANS_SINE)
	wind.tween_property(_wheel, "rotation:z", 0.0, 0.3 + turn * 0.12)
	await get_tree().create_timer(1.5, false).timeout
	if mine != _calls:
		return
	sound("click", DIAL, -12.0)
	_say(_line_for(number))


## Each line has two recordings, taken in turn.
func _line_for(number: int) -> String:
	if EXTENSIONS.has(number):
		var lab := SecretLab.of(self)
		var heard: Dictionary = lab.memory.get_or_add("front_heard", {}) if lab != null else {}
		var who := EXTENSIONS[number]
		var turn := int(heard.get(who, 0))
		heard[who] = turn + 1
		return "%s_%d" % [who, turn % 2 + 1]
	return "time_1" if number == 8 else ("line_9" if number == 9 else "pa_%d" % (randi() % 8 + 1))


func _say(id: String) -> void:
	line = id
	_hum.play()
	_voice.speak("lab_front/" + id)
