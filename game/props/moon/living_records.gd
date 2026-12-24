extends Prop
## The record player in its walnut cabinet. Four records about the Moon, all older than anybody here.
## The cabinet is in the data.

const RECORDS: Array[Array] = [ # file, title, who, sleeve, label
	["silvery", "By the Light of the Silvery Moon", "Ada Jones, 1912", "#27406e", "#c8a24a"],
	["alabama", "Alabama Moon", "Hawaiian Trio, 1920", "#c8602c", "#e8dcc0"],
	["bright", "Bright Moon Waltz", "Ferera and Franchini, 1920", "#4a6a4a", "#d8c890"],
	["hello", "Good-Bye Sunshine, Hello Moon!", "Helen Clark, 1920", "#8a2f2a", "#e2b84a"],
]
const PLATTER := Vector3(-0.2, 0.845, 0.0)
const ARM := Vector3(0.05, 0.875, -0.13)
const TURNS := 78.0 / 60.0 * TAU

var record := 0
var playing := true
var lid_open := true

var _disc: Node3D
var _label: MeshInstance3D
var _arm: Node3D
var _lid: Node3D
var _lid_use: Interactable
var _play: Interactable
var _sleeves: Array[Node3D] = []
var _speaker: AudioStreamPlayer3D
var _from := 12.0 # It was put on a while ago.


func _ready() -> void:
	remember()
	cylinder(0.155, 0.018, PLATTER - Vector3(0, 0.012, 0), "#2a2d2e r0.6")
	_disc = pivot(PLATTER)
	cylinder(0.127, 0.004, Vector3.ZERO, "#0c0c0e r0.2", _disc)
	for i: int in 3:
		lathe([Vector2(0.06 + i * 0.024, 0), Vector2(0.0595 + i * 0.024, 0.0012), Vector2(0.056 + i * 0.024, 0.0012), Vector2(0.0555 + i * 0.024, 0)], Vector3(0, 0.0015, 0), "#2c2c30 r0.15", _disc)
	_label = cylinder(0.044, 0.0052, Vector3.ZERO, "#ffffff r0.6", _disc)
	box(Vector3(0.05, 0.0012, 0.007), Vector3(0, 0.003, 0.018), "#26262a r0.6", _disc)
	box(Vector3(0.03, 0.0012, 0.005), Vector3(0, 0.003, -0.02), "#26262a r0.6", _disc)
	cylinder(0.003, 0.02, Vector3(0, 0.008, 0), "#b4b9bb r0.3 m0.8", _disc)
	cylinder(0.024, 0.05, ARM - Vector3(0, 0.02, 0), "#b4b9bb r0.3 m0.8")
	_arm = pivot(ARM)
	tube([Vector3(0, 0, -0.05), Vector3(0, 0.004, 0.05), Vector3(0, 0, 0.17), Vector3(-0.014, -0.01, 0.215)], 0.005, "#e9ebe5 r0.3", _arm)
	box(Vector3(0.02, 0.014, 0.035), Vector3(-0.016, -0.014, 0.222), "#d2571e r0.4", _arm)
	_lid = pivot(Vector3(0, 0.955, -0.21))
	rounded(Vector3(1.36, 0.022, 0.44), 0.008, Vector3(0, 0, 0.22), "office80_walnut", _lid)
	_lid.rotation.x = -1.35
	_lid_use = handle("Close the lid", Vector3(1.3, 0.05, 0.42), Vector3(0, 0.0, 0.22), func(_player: Player) -> void: _open_lid(not lid_open), _lid)
	for i: int in RECORDS.size():
		var sleeve := pivot(Vector3(0.36, 0.8, -0.13 + i * 0.062))
		box(Vector3(0.262, 0.262, 0.006), Vector3(0, 0.0, 0), String(RECORDS[i][3]) + " r0.8", sleeve)
		box(Vector3(0.2, 0.055, 0.001), Vector3(0, 0.085, 0.0038), "#efe6cc r0.8", sleeve)
		var title := words(String(RECORDS[i][1]), 0.0135, Vector3(0, 0.09, 0.0048), Color("22262a"), "serif_bold", sleeve)
		title.width = 1500
		title.pixel_size = minf(0.0135 / 64.0, 0.0002)
		words(String(RECORDS[i][2]), 0.009, Vector3(0, 0.072, 0.0048), Color("6a4a2a"), "serif", sleeve)
		sleeve.rotation.x = -0.22
		handle("Put on \"%s\"" % RECORDS[i][1], Vector3(0.26, 0.05, 0.03), Vector3(0, 0.104, 0.0), func(_player: Player) -> void: put_on(i), sleeve)
		_sleeves.append(sleeve)
	_play = handle("Lift the needle", Vector3(0.36, 0.09, 0.36), PLATTER + Vector3(0, 0.03, 0), func(_player: Player) -> void:
		if playing:
			stop()
		else:
			start())
	_speaker = AudioStreamPlayer3D.new()
	Sounds.set_up()
	_speaker.bus = Sounds.ROOM_BUS
	_speaker.volume_db = -5.0
	_speaker.unit_size = 4.0
	_speaker.max_distance = 17.0
	_speaker.attenuation_filter_cutoff_hz = 7000.0
	_speaker.position = Vector3(0, 0.45, 0.3)
	add_child(_speaker)
	_speaker.finished.connect(_on_end)
	_show()
	_arm.rotation.y = -_groove() if playing else 0.0
	FloorManager.when_complete(func() -> void:
		if playing and is_inside_tree() and not _speaker.playing:
			_spin(_from))


func capture() -> Variant:
	return {"record": record, "playing": playing, "lid": lid_open}


func restore(state: Variant) -> void:
	record = clampi(int(state.get("record", 0)), 0, RECORDS.size() - 1)
	playing = bool(state.get("playing", true))
	lid_open = bool(state.get("lid", true))
	_lid.rotation.x = -1.35 if lid_open else 0.0
	if not playing:
		_speaker.stop()
		_arm.rotation.y = 0.0
	_show()


func put_on(which: int) -> void:
	if playing:
		stop()
	record = which
	sound("page", PLATTER, -6.0, 0.8)
	_show()
	_disc.position.y = PLATTER.y + 0.16
	var down := create_tween()
	down.tween_property(_disc, "position:y", PLATTER.y, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN) # It floats down.
	down.tween_callback(start)
	Captions.say(self, "\"%s.\" %s." % [String(RECORDS[which][1]).trim_suffix("!"), RECORDS[which][2]])


func start() -> void:
	if not is_inside_tree():
		return
	playing = true
	_show()
	var over := create_tween()
	over.tween_property(_arm, "rotation:y", -0.66, 0.6).set_trans(Tween.TRANS_SINE)
	over.tween_callback(func() -> void:
		if playing:
			sound("moon_living_needle", PLATTER, -8.0)
			_spin(0.0))


func stop() -> void:
	playing = false
	_speaker.stop()
	sound("moon_living_needle", PLATTER, -12.0, 1.3)
	create_tween().tween_property(_arm, "rotation:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	_show()


func _spin(from: float) -> void:
	_speaker.stream = Sounds.stream("moon_living_record_" + String(RECORDS[record][0]))
	_speaker.play(from)


## The next one drops by itself, as it did all evening.
func _on_end() -> void:
	if playing:
		playing = false
		put_on((record + 1) % RECORDS.size())


func _groove() -> float:
	var length := _speaker.stream.get_length() if _speaker.stream != null else 200.0
	return lerpf(0.66, 1.1, clampf(_speaker.get_playback_position() / length, 0.0, 1.0))


func _open_lid(on: bool) -> void:
	lid_open = on
	sound("cupboard_open" if on else "cupboard_close", Vector3(0, 0.9, 0), -10.0)
	MoonLivingKit.swing(_lid, "x", -1.35 if on else 0.0, 0.7)
	_show()


func _show() -> void:
	_label.material_override = Blocks.material(String(RECORDS[record][4]) + " r0.6")
	for i: int in _sleeves.size():
		_sleeves[i].position.y = 0.9 if i == record else 0.86
	_lid_use.prompt = "Close the lid" if lid_open else "Open the lid"
	_play.prompt = "Lift the needle" if playing else "Play the record"
	set_process(playing)


func _process(delta: float) -> void:
	_disc.rotation.y -= TURNS * delta
	if _speaker.playing:
		_arm.rotation.y = -_groove()
