class_name VaultPhone
extends Prop
## One of the shelter's wall telephones. Turn the knob to a room and ring it: that
## telephone really rings. Number 9 is on the dial but not on the list.

const ROOMS: Dictionary[int, String] = {1: "COMMAND", 2: "AIR PLANT", 3: "GENERATOR", 4: "KITCHEN", 5: "SICKBAY", 6: "DORMITORY", 7: "ENTRY", 8: "ESCAPE HATCH"}
const RINGS := 7.0

@export var extension := 1

var chosen := 1
var ringing := false

var _station: PropStation
var _knob: Node3D
var _receiver: Node3D
var _label: Label3D
var _bell: AudioStreamPlayer3D
var _tone: AudioStreamPlayer3D
var _voice: Voice
var _calls := 0
var _nine := 0


func _ready() -> void:
	add_to_group(&"vault_phones")
	chosen = extension % 8 + 1
	rounded(Vector3(0.22, 0.34, 0.09), 0.015, Vector3(0, 0, 0.045), "#6d7a6c r0.45 m0.2")
	box(Vector3(0.18, 0.045, 0.004), Vector3(0, 0.13, 0.091), "#e2b834 r0.6")
	for i: int in 9:
		var angle := lerpf(2.3, -2.3, i / 8.0)
		words(str(i + 1), 0.018, Vector3(-sin(angle) * 0.06, -0.04 + cos(angle) * 0.06, 0.092), Color("f0ead2"), "sign")
	BarMesh.merge(self)
	words("%d  %s" % [extension, ROOMS[extension]], 0.028, Vector3(0, 0.13, 0.095), Color("1c1e1e"), "sign")
	_label = words("", 0.02, Vector3(0, -0.135, 0.092), Color("f0ead2"), "sign")
	_knob = pivot(Vector3(0, -0.04, 0.095))
	cylinder(0.028, 0.02, Vector3.ZERO, "#16171a r0.35", _knob).rotation.x = PI / 2.0
	box(Vector3(0.006, 0.026, 0.004), Vector3(0, 0.014, 0.011), "#f0ead2 r0.4", _knob)
	_receiver = pivot(Vector3(-0.15, 0, 0.05))
	tube([Vector3(0, 0.1, 0.0), Vector3(0, 0.09, 0.03), Vector3(0, -0.09, 0.03), Vector3(0, -0.1, 0.0)], 0.013, "#16171a r0.35", _receiver)
	for side: float in [-1.0, 1.0]:
		cylinder(0.026, 0.025, Vector3(0, side * 0.1, -0.005), "#16171a r0.35", _receiver).rotation.x = PI / 2.0
	BarMesh.merge(_receiver)
	_station = station("Use the telephone", "[A] [D]  Choose a room      [Space]  Ring      [Esc]  Hang up", Vector3(0.36, 0.38, 0.14), Vector3(-0.03, 0, 0.06), Vector3(0.0, 0.03, 0.46), Vector3(0, 0, 0.05))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_pick_up)
	_station.finished.connect(_hang_up)
	_bell = loop("loop_vault_ring", Vector3(0, 0.1, 0.05), 0.0, 40.0)
	_tone = loop("loop_vault_carrier", Vector3.ZERO, -14.0, 3.0)
	_voice = Voice.add_to(self, Vector3(0, 0, 0.1))
	_voice.earshot = 3.0
	_show()
	Blocks.light_from_probes(self)


func ring(now: bool) -> void:
	ringing = now
	_station.prompt = "Answer the telephone" if now else "Use the telephone"
	if now:
		_bell.play()
	else:
		_bell.stop()


## Rings the chosen room, and lets it ring a while.
func call_room() -> void:
	_calls += 1
	var this := _calls
	sound("office80_relay_clack", Vector3.ZERO, -8.0)
	if chosen == 9:
		Captions.say(self, "It is picked up before it rings.")
		await get_tree().create_timer(1.6, false).timeout
		if this == _calls and _station.in_use():
			_voice.speak("basement_vault/phone_9" + "abc"[_nine % 3])
			_nine += 1
		return
	var there := other(chosen)
	if there == null or there == self:
		_voice.speak("basement_vault/phone_wrong")
		return
	Captions.say(self, "Ringing: %s." % ROOMS[chosen].to_lower())
	there.ring(true)
	await get_tree().create_timer(RINGS, false).timeout
	if is_instance_valid(there) and there.ringing:
		there.ring(false)
		if this == _calls and _station.in_use():
			Captions.say(self, "No answer. You could walk over and look.")


func other(number: int) -> VaultPhone:
	for node: Node in get_tree().get_nodes_in_group(&"vault_phones"):
		if (node as VaultPhone).extension == number:
			return node as VaultPhone
	return null


func _pick_up() -> void:
	sound("phone_lift", Vector3.ZERO, -8.0)
	_receiver.hide()
	_tone.play()
	if ringing:
		ring(false)
		Captions.say(self, "Whoever it was has just put it down.")


func _hang_up() -> void:
	_calls += 1
	_receiver.show()
	_tone.stop()
	_voice.quiet()
	FloorManager.when_complete(_click_down)


func _click_down() -> void:
	if is_inside_tree():
		sound("phone_hang", Vector3.ZERO, -8.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		chosen = maxi(chosen - 1, 1)
	elif event.is_action_pressed(&"right"):
		chosen = mini(chosen + 1, 9)
	elif event.is_action_pressed(&"fire"):
		call_room()
		return
	else:
		return
	sound("vault_tick", Vector3.ZERO, -8.0, 0.7)
	_show()


func _show() -> void:
	_knob.rotation.z = lerpf(2.3, -2.3, (chosen - 1) / 8.0)
	_label.text = ROOMS.get(chosen, "(not listed)")
