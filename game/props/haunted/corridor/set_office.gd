extends HauntedProp
## An office from about floor 30, with the lights on and the desk of somebody who
## is expected back.

const PROPS := "res://game/props/generated/%s.tscn"

var _bell: AudioStreamPlayer3D
var _voice: Voice
var _calls := 0
var _left := 6.0


func _ready() -> void:
	_add("res://game/props/steel_desk.tscn", Vector3(-0.3, 0.012, -2.75), 0.0)
	_add(PROPS % "computer_off", Vector3(-0.45, 0.8, -2.8), 0.0)
	_add(PROPS % "office_chair", Vector3(-0.3, 0.012, -1.95), PI + 0.3)
	_add("res://game/props/small_plant.tscn", Vector3(1.95, 1.36, -3.9), 0.0)
	_add(PROPS % "waste_bin", Vector3(-1.5, 0.012, -2.6), 0.0)
	_add("res://game/props/wall_clock.tscn", Vector3(2.29, 2.0, -2.2), -PI / 2.0)
	var phone := pivot(Vector3(0.42, 0.8, -2.6))
	phone.rotation.y = -0.15
	rounded(Vector3(0.19, 0.045, 0.21), 0.012, Vector3(0, 0.022, 0), "#26282c r0.5", phone)
	rounded(Vector3(0.05, 0.03, 0.2), 0.013, Vector3(-0.06, 0.062, 0), "#26282c r0.5", phone)
	for i: int in 12:
		rounded(Vector3(0.02, 0.008, 0.016), 0.003, Vector3(0.012 + (i % 3) * 0.027, 0.047, -0.03 + i / 3 * 0.024), "#d8d4c8 r0.6", phone)
	handle("Pick up the phone", Vector3(0.24, 0.14, 0.26), Vector3(0, 0.05, 0), _on_answered, phone)
	_bell = loop("loop_phone_ring", phone.position, -8.0, 14.0)
	_voice = Voice.add_to(self, phone.position, -4.0)
	var note := Document.new()
	note.text = "haunted_corridor/moved"
	note.position = Vector3(-0.95, 0.802, -2.55)
	note.rotation.y = 0.2
	add_child(note)
	var light := lamp(Vector3(0, 2.4, -2.2), Color("#eef2ff"), 1.7, 6.0)
	light.light_specular = 0.1
	loop("loop_ventilation", Vector3(0, 2.6, -2.3), -14.0, 8.0).autoplay = true
	Blocks.light_from_probes(self)


## Rings once the player is well inside, and goes on until it is picked up.
func _process(delta: float) -> void:
	var room := get_parent() as HauntedChangingRoom
	if _calls > 0 or room == null or not room.is_player_inside():
		_bell.stop()
		return
	_left -= delta
	if _left < 0.0 and not _bell.playing:
		_bell.play()


func _on_answered(_player: Player) -> void:
	if _voice.is_speaking():
		return
	_bell.stop()
	_calls += 1
	sound("phone_lift", Vector3(0.42, 0.85, -2.6), -8.0)
	_voice.speak("haunted_corridor/office_%d" % (1 + (_calls - 1) % 3))


func _add(path: String, at: Vector3, yaw: float) -> void:
	var made := (load(path) as PackedScene).instantiate() as Node3D
	made.position = at
	made.rotation.y = yaw
	add_child(made)
