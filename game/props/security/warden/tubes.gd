extends Prop
## Four speaking tubes, as on a ship. Pull the whistle out, blow, and somebody
## answers from the other end. The last tube has no name on it.

const TO: Array[Array] = [["GATE", "gate", "the gate"], ["LAMP", "lamp", "the lamp deck"], ["RECORDS", "records", "records"], ["", "other", "wherever this goes"]]

var calls: Array[int] = [0, 0, 0, 0]

var _voice: Voice
var _plugs: Array[Node3D] = []
var _call := 0


func _ready() -> void:
	remember()
	_voice = Voice.add_to(self, Vector3(0, 1.45, 0.12), -1.0)
	for i: int in TO.size():
		var x := -0.3 + 0.2 * i
		var bell := lathe([Vector2(0.02, 0), Vector2(0.026, 0.03), Vector2(0.046, 0.06), Vector2(0.05, 0.062), Vector2(0.044, 0.064), Vector2(0.018, 0.03)], Vector3(x, 1.43, 0.07), "hotel_brass")
		bell.rotation.x = 1.25
		var plug := pivot(Vector3(x, 1.446, 0.125))
		plug.rotation.x = 1.25
		lathe([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.024, 0.01), Vector2(0.008, 0.016), Vector2(0.01, 0.04), Vector2(0, 0.044)], Vector3.ZERO, "#2e1d13 r0.5", plug)
		_plugs.append(plug)
		box(Vector3(0.15, 0.036, 0.004), Vector3(x, 1.28, 0.033), "#efe8d2 r0.4")
		if not String(TO[i][0]).is_empty():
			words(TO[i][0], 0.024, Vector3(x, 1.28, 0.036), Color("17302a"), "sign")
		var use_it := handle("Blow down the tube to %s" % TO[i][2], Vector3(0.18, 0.3, 0.16), Vector3(x, 1.44, 0.1), func(_player: Player) -> void: blow(i))
		use_it.name = "Tube%d" % (i + 1)


func blow(i: int) -> void:
	_call += 1
	var mine := _call
	_voice.quiet()
	sound("security_warden_whistle", Vector3(-0.3 + 0.2 * i, 1.44, 0.1), -8.0, 1.0 - i * 0.05)
	var plug := _plugs[i]
	var out := create_tween().set_trans(Tween.TRANS_SINE)
	out.tween_property(plug, "position", Vector3(-0.3 + 0.2 * i, 1.33, 0.16), 0.25)
	out.tween_interval(6.0)
	out.tween_property(plug, "position", Vector3(-0.3 + 0.2 * i, 1.446, 0.125), 0.3)
	calls[i] += 1
	await get_tree().create_timer(1.7, false).timeout
	if mine == _call and is_inside_tree():
		_voice.position = Vector3(-0.3 + 0.2 * i, 1.45, 0.12)
		_voice.speak("security_warden/tube_%s_%d" % [TO[i][1], (calls[i] - 1) % 2 + 1])


func capture() -> Array:
	return calls.duplicate()


func restore(state: Variant) -> void:
	var was := state as Array
	for i: int in mini(was.size(), calls.size()):
		calls[i] = int(was[i])
