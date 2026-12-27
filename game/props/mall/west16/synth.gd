extends Prop
## A keyboard on a stand: four sounds, three beats, and a button that repeats
## whatever was just played. Keys are laid out as on the pianos.

const SOUNDS: Array[Array] = [["BRASS", "mall_synth_brass", -4.0], ["BELLS", "mall_synth_bell", -4.0], ["CHOIR", "mall_synth_choir", -3.0], ["BASS", "mall_synth_bass", -4.0]]
const BEATS: Array[String] = ["", "loop_mall_beat_1", "loop_mall_beat_2", "loop_mall_beat_3"]
const LOWEST := 36
const HIGHEST := 84
const WHITE := 0.0365
const REMEMBERED := 8.0 # Seconds that the repeat button keeps.

var voice := 0
var beat := 0
var bottom := 48
var repeating := false

var _station: PropStation
var _words: Label3D
var _drums: AudioStreamPlayer3D
var _played: Array[Array] = [] # [second, note, voice]
var _phrase: Array[Array] = []
var _phrase_long := 0.0
var _clock := 0.0
var _phrase_at := 0.0
var _lamps: Array[MeshInstance3D] = []
var _next_lamp := 0


func _ready() -> void:
	var white := SurfaceTool.new()
	var black := SurfaceTool.new()
	for tool: SurfaceTool in [white, black]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for note: int in range(LOWEST, HIGHEST + 1):
		if _is_black(note):
			black.append_from(Shapes.loose(Blocks.box_mesh(Vector3(0.019, 0.014, 0.085), "#141418 r0.3")), 0, Transform3D(Basis.IDENTITY, Vector3(_x(note), 0.982, 0.066)))
		else:
			white.append_from(Shapes.loose(Blocks.box_mesh(Vector3(WHITE - 0.0015, 0.016, 0.135), "#f4f0e6 r0.3")), 0, Transform3D(Basis.IDENTITY, Vector3(_x(note), 0.97, 0.09)))
	part(white.commit(), Vector3.ZERO).material_override = Blocks.material("#f4f0e6 r0.3")
	part(black.commit(), Vector3.ZERO).material_override = Blocks.material("#141418 r0.3")
	for i: int in 8:
		var lamp_box := box(Vector3(0.014, 0.004, 0.01), Vector3.ZERO, "#ff8fc0 g3")
		lamp_box.hide()
		_lamps.append(lamp_box)
	box(Vector3(0.24, 0.045, 0.002), Vector3(0, 1.012, -0.052), "#1a1408 r0.2").rotation.x = -0.75
	_words = words("", 0.026, Vector3(0, 1.0155, -0.0485), Color("ffb040"), "terminal")
	_words.rotation.x = -0.75
	_drums = loop("loop_mall_beat_1", Vector3(0, 0.95, 0), -10.0, 14.0)
	_station = station("Play the keyboard", "[Z] to [/] and [Q] to [P]  Play      [Left] [Right]  Octave      [Up]  Sound      [Down]  Beat      [Space]  Repeat what you played", Vector3(1.0, 0.18, 0.34), Vector3(0, 1.0, 0.02), Vector3(0, 1.5, 0.52), Vector3(0, 0.98, 0.02))
	_station.pressed.connect(_on_key)
	_show()


func strike(note: int, which := -1) -> void:
	if note < LOWEST or note > HIGHEST:
		return
	var patch := voice if which < 0 else which
	sound(SOUNDS[patch][1], Vector3(0, 1.0, 0), SOUNDS[patch][2], pow(2.0, (note - 60) / 12.0))
	var light := _lamps[_next_lamp]
	_next_lamp = (_next_lamp + 1) % _lamps.size()
	light.position = Vector3(_x(note), 0.995, 0.012)
	light.show()
	var fade := create_tween()
	fade.tween_interval(0.22)
	fade.tween_callback(light.hide)


func change_beat() -> void:
	beat = (beat + 1) % BEATS.size()
	_drums.stop()
	if beat > 0:
		_drums.stream = Sounds.stream(BEATS[beat])
		_drums.play()
	_show()


## Repeats the last few seconds until pressed again.
func repeat() -> void:
	repeating = not repeating and not _played.is_empty()
	if repeating:
		var first := float(_played[0][0])
		_phrase.clear()
		for note: Array in _played:
			_phrase.append([float(note[0]) - first, note[1], note[2]])
		_phrase_long = clampf(_clock - first, 0.5, REMEMBERED)
		_phrase_at = 0.0
	else:
		_played.clear()
	_show()


func _on_key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode
	match code:
		KEY_LEFT:
			bottom = maxi(bottom - 12, LOWEST)
		KEY_RIGHT:
			bottom = mini(bottom + 12, 60)
		KEY_UP:
			voice = (voice + 1) % SOUNDS.size()
			sound("switch", Vector3(0, 1, 0), -14.0)
		KEY_DOWN:
			change_beat()
		KEY_SPACE:
			repeat()
		_:
			var note := -1
			if code in PianoStation.LOWER:
				note = bottom + PianoStation.LOWER.find(code)
			elif code in PianoStation.UPPER:
				note = bottom + 12 + PianoStation.UPPER.find(code)
			if note >= 0:
				strike(note)
				if not repeating:
					_played.append([_clock, note, voice])
	_show()


func _process(delta: float) -> void:
	if not repeating and not _station.in_use():
		return
	_clock += delta
	while not _played.is_empty() and float(_played[0][0]) < _clock - REMEMBERED:
		_played.pop_front()
	if repeating:
		var before := _phrase_at
		_phrase_at += delta
		for note: Array in _phrase:
			if float(note[0]) >= before and float(note[0]) < _phrase_at:
				strike(note[1], note[2])
		if _phrase_at >= _phrase_long:
			_phrase_at = 0.0


func _show() -> void:
	_words.text = "%s   %s%s" % [SOUNDS[voice][0], "BEAT %d" % beat if beat > 0 else "NO BEAT", "   AGAIN" if repeating else ""]


func _is_black(note: int) -> bool:
	return note % 12 in [1, 3, 6, 8, 10]


func _x(note: int) -> float:
	var steps: Array[float] = [0, 0.5, 1, 1.5, 2, 3, 3.5, 4, 4.5, 5, 5.5, 6]
	return ((note / 12 - 3) * 7 + steps[note % 12] - 14.0) * WHITE
