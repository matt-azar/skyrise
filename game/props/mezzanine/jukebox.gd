extends Prop
## A jukebox with real records in it. The arm lays one on the turntable, and it
## plays to the end or until stopped. Nobody remembers what the last card was.

const RECORDS: Array[Array] = [
	["entertainer", "The Entertainer", "S. Joplin"],
	["daisy_bell", "Daisy Bell", "H. Dacre"],
	["gymnopedie", "Gymnopédie No. 1", "E. Satie"],
	["fur_elise", "Für Elise", "L. van Beethoven"],
	["moonlight", "Moonlight", "L. van Beethoven"],
	["blank", "", ""],
]
const DISC := Vector3(0, 1.17, 0.03)
const RACK := Vector3(0, 1.1, -0.16)

var playing := -1

var _speaker: AudioStreamPlayer3D
var _disc: Node3D
var _arm: Node3D
var _keys: Array[Node3D] = []
var _lights: Array[MeshInstance3D] = []
var _stop: Interactable
var _changing: Tween


func _ready() -> void:
	set_process(false)
	_speaker = loop("mezzanine/entertainer", Vector3(0, 0.45, 0.3), -5.0, 26.0)
	_speaker.finished.connect(stop)
	_disc = pivot(RACK)
	var record := cylinder(0.125, 0.004, Vector3.ZERO, "#0c0b0c r0.25", _disc)
	record.name = "Record"
	cylinder(0.045, 0.0046, Vector3.ZERO, "#1f6a46 r0.5", _disc)
	box(Vector3(0.05, 0.0008, 0.012), Vector3(0.012, 0.0024, 0), "#d8c490 r0.6", _disc)
	_disc.rotation.x = PI / 2.0
	_arm = pivot(DISC + Vector3(0.19, 0.03, -0.08))
	box(Vector3(0.016, 0.014, 0.2), Vector3(0, 0, 0.1), "#c8c4b8 r0.3 m0.8", _arm)
	box(Vector3(0.022, 0.028, 0.03), Vector3(0, -0.008, 0.2), "#1a1a1a r0.5", _arm)
	for i: int in RECORDS.size():
		var at := Vector3((i % 2 - 0.5) * 0.36, 0.955 - (i / 2) * 0.068, 0.318 + (i / 2) * 0.022)
		var card := box(Vector3(0.27, 0.05, 0.003), at, "#efe4c4 r0.6 g0.35")
		card.rotation.x = -0.32
		_lights.append(card)
		var title := words(RECORDS[i][1], 0.017, Vector3(0, 0.007, 0.0022), Color("5a1f18"), "sign", card)
		title.visibility_range_end = 7.0
		var singer := words(RECORDS[i][2], 0.011, Vector3(0, -0.013, 0.0022), Color("33302a"), "sign_light", card)
		singer.visibility_range_end = 7.0
		var key := pivot(at + Vector3(0.162 * (-1 if i % 2 == 0 else 1), 0, 0.008))
		rounded(Vector3(0.03, 0.034, 0.024), 0.004, Vector3.ZERO, "#b8302a r0.3" if i < 5 else "#d8d2c0 r0.3", key)
		_keys.append(key)
		var play := handle("Play " + (RECORDS[i][1] if i < 5 else "the blank card"), Vector3(0.34, 0.062, 0.05), at + Vector3(0, 0, 0.01), func(_player: Player) -> void: choose(i))
		play.name = "Key%d" % (i + 1)
	_stop = handle("Stop the music", Vector3(0.7, 0.36, 0.2), Vector3(0, 1.22, 0.2), func(_player: Player) -> void:
		sound("click", Vector3(0, 1.0, 0.3), -8.0)
		stop())
	_stop.name = "Stop"
	_stop.enabled = false


func choose(number: int) -> void:
	sound("click", _keys[number].position, -6.0)
	var tap := create_tween()
	tap.tween_property(_keys[number], "position:z", _keys[number].position.z - 0.008, 0.06)
	tap.tween_property(_keys[number], "position:z", _keys[number].position.z, 0.12)
	stop()
	playing = number
	_show()
	_stop.enabled = true
	if _changing != null:
		_changing.kill()
	_changing = create_tween().set_trans(Tween.TRANS_SINE)
	_changing.tween_callback(sound.bind("mezzanine/slide", RACK, -8.0, 0.8))
	_changing.tween_property(_disc, "position", RACK + Vector3(0, 0.14, 0.05), 0.5)
	_changing.tween_property(_disc, "rotation:x", 0.0, 0.5)
	_changing.parallel().tween_property(_disc, "position", DISC + Vector3.UP * 0.05, 0.5)
	_changing.tween_property(_disc, "position", DISC, 0.25)
	_changing.tween_callback(set_process.bind(true))
	_changing.tween_property(_arm, "rotation:y", -0.62, 0.7)
	_changing.tween_callback(func() -> void:
		_speaker.stream = Sounds.stream("mezzanine/" + String(RECORDS[number][0]))
		_speaker.play()
		fact("jukebox:" + String(RECORDS[number][0]))
		if number == 5:
			Captions.say(self, "It takes a moment to notice that it is running backward.", 6.0))


func stop() -> void:
	if playing < 0:
		return
	playing = -1
	_stop.enabled = false
	_speaker.stop()
	_show()
	set_process(false)
	if _changing != null:
		_changing.kill()
	_changing = create_tween().set_trans(Tween.TRANS_SINE)
	_changing.tween_property(_arm, "rotation:y", 0.0, 0.4)
	_changing.tween_property(_disc, "position", RACK + Vector3(0, 0.14, 0.05), 0.4)
	_changing.parallel().tween_property(_disc, "rotation:x", PI / 2.0, 0.4)
	_changing.tween_property(_disc, "position", RACK, 0.3)


func _show() -> void:
	for i: int in _lights.size():
		(_lights[i].mesh as BoxMesh).material = Blocks.material("#ffe9b0 r0.6 g1.1" if i == playing else "#efe4c4 r0.6 g0.35")


func _process(delta: float) -> void:
	_disc.rotate_y(-delta * 4.7) # 45 turns a minute.
