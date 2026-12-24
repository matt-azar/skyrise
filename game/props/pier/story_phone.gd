extends Prop
## Mr. Marchbanks's telephone. Its buttons ring other desks on the pier.

const NUMBERS: Array[Array] = [["tickets", "tickets_2"], ["lost", "lost_2"], ["workshop", "workshop_2"], [], ["office", "office_2"]]

var _station: PropStation
var _cup: Node3D
var _voice: Voice
var _band: AudioStreamPlayer3D
var _calls := [0, 0, 0, 0, 0]
var _call := 0


func _ready() -> void:
	var art := BowlingAssembly.new()
	var black := "#141416 r0.25"
	art.lathe([Vector2(0.062, 0), Vector2(0.064, 0.012), Vector2(0.05, 0.024), Vector2(0.018, 0.036), Vector2(0.014, 0.05), Vector2(0.013, 0.2), Vector2(0.018, 0.215), Vector2(0, 0.222)], Vector3.ZERO, black, Vector3.ZERO, 24)
	art.lathe([Vector2(0.014, 0), Vector2(0.018, 0.012), Vector2(0.03, 0.03), Vector2(0.033, 0.034), Vector2(0.024, 0.032), Vector2(0, 0.024)], Vector3(0, 0.218, 0.012), black, Vector3(75, 0, 0), 20)
	art.tube([Vector3(-0.012, 0.165, 0), Vector3(-0.045, 0.168, 0), Vector3(-0.055, 0.178, 0)], 0.004, "#a8874a r0.35 m0.85")
	for i: int in 5: # A row of buttons on the foot
		art.cylinder(0.0065, 0.008, Vector3(-0.034 + i * 0.017, 0.026, 0.04 - absf(i - 2.0) * 0.004), "#e2d2aa r0.4", Vector3(25, 0, 0), 10)
	part(art.build(), Vector3.ZERO)
	_cup = pivot(Vector3(-0.06, 0.12, 0))
	var ear := BowlingAssembly.new()
	ear.lathe([Vector2(0.012, 0), Vector2(0.013, 0.06), Vector2(0.026, 0.085), Vector2(0.027, 0.1), Vector2(0, 0.094)], Vector3.ZERO, black, Vector3.ZERO, 20)
	part(ear.build(), Vector3.ZERO, _cup)
	_voice = Voice.add_to(self, Vector3(0, 0.25, 0.1), -3.0)
	_station = station("Pick up the telephone", "[1] - [5]  Call      [Esc]  Hang up", Vector3(0.18, 0.26, 0.18), Vector3(0, 0.12, 0), Vector3(0, 0.42, 0.42), Vector3(0, 0.12, 0))
	_station.field_of_view = 48.0
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up, CONNECT_DEFERRED)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var number := Captions.picked(event)
		if number >= 0 and number < NUMBERS.size():
			dial(number))
	PierStoryModels.fade(self, 13.0)


func _lift() -> void:
	sound("pier_story_receiver", Vector3(0, 0.15, 0), -6.0, 1.1)
	create_tween().tween_property(_cup, "transform", Transform3D(Basis(Vector3.BACK, 1.3), Vector3(-0.12, 0.2, 0.12)), 0.35).set_trans(Tween.TRANS_SINE)


func _hang_up() -> void:
	_quiet()
	if is_inside_tree():
		sound("pier_story_receiver", Vector3(0, 0.15, 0), -6.0)
		create_tween().tween_property(_cup, "transform", Transform3D(Basis.IDENTITY, Vector3(-0.06, 0.12, 0)), 0.25)


func _quiet() -> void:
	_call += 1
	_voice.quiet()
	if is_instance_valid(_band):
		_band.stop()


func dial(number: int) -> void:
	_quiet()
	var mine := _call
	sound("click", Vector3(0, 0.03, 0.04), -10.0, 1.2)
	_station.say_hint(["Tickets", "Lost children", "Workshop", "Bandstand", "The office"][number] + "      [Esc]  Hang up")
	sound("pier_story_ringing", Vector3(0, 0.25, 0.1), -10.0)
	await get_tree().create_timer(2.6, false).timeout
	if mine != _call or not _station.in_use():
		return
	var lines: Array = NUMBERS[number]
	if lines.is_empty():
		_band = AudioStreamPlayer3D.new() # Somebody left the receiver off beside the organ.
		_band.stream = load("res://art/sounds/pier_story_far_%d.ogg" % (int(_calls[number]) % 3))
		_band.position = Vector3(0, 0.25, 0.1)
		_band.volume_db = -4.0
		_band.finished.connect(_band.queue_free)
		add_child(_band)
		_band.play()
		Captions.say(self, "The organ is playing at the other end.", 5.0)
	else:
		_voice.speak("pier_story/" + String(lines[int(_calls[number]) % lines.size()]))
	_calls[number] += 1
	fact("pier_phone")
