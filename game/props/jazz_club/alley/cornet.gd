class_name LullAlleyCornet
extends Prop
## A battered cornet left on a crate, to practice on. The music clipped to it is numbered for the
## keys: the next note is red, and moves on when it is played. The alley gives each note back twice.

const HINT := "[1] to [9]  Play a note, and hold it      [Esc]  Put it down"
const NOTES: Array[int] = [58, 60, 62, 63, 65, 67, 69, 70, 72] # B flat major.
## "When the Saints Go Marching In," as places in NOTES counted from 1.
const TUNE: Array[Array] = [[1, 3, 4, 5], [1, 3, 4, 5], [1, 3, 4, 5, 3, 1, 3, 2], [3, 3, 2, 1, 1, 3, 5, 5, 4], [3, 4, 5, 3, 1, 2, 1]]
const LOWEST := 55
const STEP := 4
const ECHOES: Array[Vector2] = [Vector2(0.24, -11.0), Vector2(0.52, -18.0)] # Seconds later, how much softer.
const LYING := Vector3(0, 0.622, 0)

## How many times the tune has been played to its end.
var times := 0
## The next note of the tune, counted through all its lines.
var at := 0

var _station: PropStation
var _horn: Node3D
var _valves: Array[MeshInstance3D] = []
var _players: Array[AudioStreamPlayer3D] = []
var _down := -1 # Which of NOTES is sounding.
var _marks: Array[Label3D] = []
var _tune: Array[int] = []


func _ready() -> void:
	remember()
	_horn = pivot(LYING)
	_build(_horn)
	_write(_horn)
	for i: int in 3: # The note, and the walls saying it again.
		var speaker := AudioStreamPlayer3D.new()
		speaker.bus = Sounds.ROOM_BUS
		speaker.unit_size = 4.0
		speaker.max_distance = 30.0
		speaker.position = [Vector3(0, 1.4, 0.4), Vector3(4.5, 2.5, 4.0), Vector3(-4.0, 3.5, 2.0)][i]
		add_child(speaker)
		_players.append(speaker)
	_station = station("Pick up the cornet", HINT, Vector3(0.5, 0.2, 0.3), Vector3(0, 0.66, 0), Vector3(0.0, 1.62, 0.55), Vector3(0.1, 2.1, 4.5))
	_station.field_of_view = 62.0
	_station.began.connect(func() -> void:
		at = 0
		_show()
		_lift(true))
	_station.finished.connect(func() -> void:
		_let_go()
		_lift(false))
	_station.pressed.connect(_on_pressed)
	_show()


## The card of music, in the clip that a marching player has on the horn.
func _write(on: Node3D) -> void:
	var card := pivot(Vector3(-0.03, 0.2, 0.0), on)
	card.rotation.y = -PI / 2.0
	card.rotation.x = 0.0
	tube([Vector3(0, -0.12, 0), Vector3(0, -0.05, 0)], 0.002, "#c9c8c4 r0.25 m1", card)
	box(Vector3(0.17, 0.12, 0.001), Vector3.ZERO, "#efe6cc r0.85", card)
	words("When the Saints Go Marching In", 0.0085, Vector3(0, 0.049, 0.001), Color("26241f"), "serif", card)
	for line: int in TUNE.size():
		for i: int in TUNE[line].size():
			_tune.append(int(TUNE[line][i]) - 1)
			_marks.append(words(str(TUNE[line][i]), 0.0125, Vector3(-0.07 + i * 0.0165, 0.03 - line * 0.0185, 0.001), Color.BLACK, "typed", card))


func _show() -> void:
	for i: int in _marks.size():
		_marks[i].modulate = Color("c02a1c") if i == at else Color("26241f")


func _build(on: Node3D) -> void:
	var gold := "#b08a46 r0.34 m0.85"
	var bell := part(Shapes.lathe(PackedVector2Array([Vector2(0.006, 0.0), Vector2(0.0085, 0.12), Vector2(0.013, 0.2), Vector2(0.024, 0.255), Vector2(0.044, 0.288), Vector2(0.06, 0.3), Vector2(0.061, 0.302), Vector2(0.043, 0.292), Vector2(0.022, 0.258), Vector2(0.0, 0.2)]), Blocks.material(gold), 26), Vector3(0, 0.045, -0.02), on)
	bell.rotation.z = -PI / 2.0
	var tubes: Array[Array] = [
		[Vector3(0.0, 0.045, -0.02), Vector3(-0.09, 0.045, -0.02), Vector3(-0.12, 0.03, -0.02), Vector3(-0.12, 0.0, -0.01), Vector3(-0.09, -0.015, 0.0), Vector3(0.05, -0.015, 0.0)],
		[Vector3(-0.27, 0.045, 0.02), Vector3(0.09, 0.045, 0.02), Vector3(0.125, 0.03, 0.02), Vector3(0.125, 0.0, 0.01), Vector3(0.09, -0.015, 0.0), Vector3(0.03, -0.015, 0.0)],
		[Vector3(0.03, 0.01, 0.0), Vector3(0.03, 0.01, 0.05), Vector3(0.055, 0.01, 0.062), Vector3(0.08, 0.01, 0.05), Vector3(0.08, 0.01, 0.0)],
	]
	for path: Array in tubes:
		part(Shapes.tube(PackedVector3Array(path), 0.0062, Blocks.material(gold), 9), Vector3.ZERO, on)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.005, 0), Vector2(0.006, 0.03), Vector2(0.012, 0.055), Vector2(0.0135, 0.06), Vector2(0.009, 0.06), Vector2(0.003, 0.045)]), Blocks.material("#c9c8c4 r0.25 m1"), 16), Vector3(-0.255, 0.045, 0.02), on).rotation.z = PI / 2.0
	for i: int in 3:
		var x := -0.035 + i * 0.026
		part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.045), Vector2(0.0105, -0.045), Vector2(0.0115, -0.04), Vector2(0.0115, 0.055), Vector2(0.0125, 0.056), Vector2(0.0125, 0.066), Vector2(0, 0.068)]), Blocks.material("#c9c8c4 r0.28 m1"), 14), Vector3(x, 0.01, 0.0), on)
		_valves.append(part(Shapes.lathe(PackedVector2Array([Vector2(0.002, 0), Vector2(0.002, 0.018), Vector2(0.0075, 0.019), Vector2(0.0075, 0.023), Vector2(0, 0.024)]), Blocks.material("#e6dabd r0.25"), 12), Vector3(x, 0.076, 0.0), on))


func _lift(up: bool) -> void:
	var held := Transform3D(Basis.from_euler(Vector3(0.12, -PI / 2.0 + 0.12, 0.0)), Vector3(0.05, 1.5, 0.87))
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_horn, ^"transform", held if up else Transform3D(Basis.IDENTITY, LYING), 0.4)
	sound("click", LYING, -14.0, 0.6)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	var which := key.keycode - KEY_1
	if which < 0 or which >= NOTES.size():
		return
	if key.pressed:
		blow(which)
	elif which == _down:
		_let_go()


func blow(which: int) -> void:
	_down = which
	_say(0, NOTES[which], 0.0)
	for i: int in ECHOES.size():
		create_tween().tween_callback(_say.bind(i + 1, NOTES[which], ECHOES[i].y)).set_delay(ECHOES[i].x)
	if which == _tune[at]:
		at += 1
		if at == _tune.size():
			at = 0
			times += 1
			fact("jazz_alley_cornet")
			Captions.say(self, "You played the whole tune.")
		_show()
	var fingers: Array = [[], [0, 2], [0, 1], [0], [], [0, 1], [1], [], [0]][which]
	for i: int in 3:
		create_tween().tween_property(_valves[i], ^"position:y", 0.062 if i in fingers else 0.076, 0.05)


func _say(place: int, note: int, volume: float) -> void:
	var speaker := _players[place]
	var from := clampi(roundi((note - LOWEST) / float(STEP)), 0, 6) * STEP + LOWEST
	speaker.stream = Sounds.stream("jazz_alley_cornet_%d" % from)
	speaker.pitch_scale = 2.0 ** ((note - from) / 12.0)
	speaker.volume_db = volume
	speaker.set_meta(&"note", note)
	speaker.play()


func _hush(place: int, note: int) -> void:
	var speaker := _players[place]
	if speaker.playing and int(speaker.get_meta(&"note", 0)) == note:
		create_tween().tween_property(speaker, ^"volume_db", -45.0, 0.12 + 0.1 * place)


func _let_go() -> void:
	if _down < 0:
		return
	var note := NOTES[_down]
	_hush(0, note)
	for i: int in ECHOES.size():
		create_tween().tween_callback(_hush.bind(i + 1, note)).set_delay(ECHOES[i].x)
	_down = -1
	for valve: MeshInstance3D in _valves:
		create_tween().tween_property(valve, ^"position:y", 0.076, 0.08)


func capture() -> Variant:
	return times


func restore(state: Variant) -> void:
	times = int(state)
