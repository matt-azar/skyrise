class_name LullBackGramophone
extends LullBackProp
## A table gramophone with a horn, and five records, all of them real and made before 1926.
## It runs on a spring: crank it, or it slows and sinks and stops.

const RECORDS: Array[Dictionary] = [
	{"id": "down_home", "title": "Down Home Blues", "by": "Mamie Smith and Her Jazz Band", "year": "1921", "paint": "#7a2430 r0.5"},
	{"id": "ny_glide", "title": "The New York Glide", "by": "Ethel Waters", "year": "1921", "paint": "#18203f r0.5"},
	{"id": "chirping", "title": "Chirping the Blues", "by": "Alberta Hunter", "year": "1923", "paint": "#1c1a18 r0.5"},
	{"id": "stomp", "title": "New Orleans Stomp", "by": "King Oliver’s Jazz Band", "year": "1923", "paint": "#2f5a4a r0.5"},
	{"id": "careless", "title": "Careless Love Blues", "by": "Bessie Smith", "year": "1925", "paint": "#5a3a22 r0.5"},
]
const FOLDER := "res://art/music/jazz_back/"
const SPRING := 230.0
const PLATTER := Vector3(0.0, 0.985, 0.04)
const BRASS := "#c79a4a r0.25 m0.95"

var record := 0
var playing := false
var spring := SPRING

var _disc: Node3D
var _label: MeshInstance3D
var _arm: Node3D
var _crank: Node3D
var _music: AudioStreamPlayer3D
var _crackle: AudioStreamPlayer3D
var _start: Interactable
var _sleeves: Array[Node3D] = []


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	# The horn, flared like a morning glory, with its inside painted.
	made.lathe([Vector2(0.018, 0), Vector2(0.03, 0.12), Vector2(0.055, 0.26), Vector2(0.11, 0.38), Vector2(0.2, 0.455), Vector2(0.245, 0.468), Vector2(0.248, 0.472)], Vector3(-0.02, 1.2, -0.17), "#18203f r0.35 m0.2", Vector3(52, 0, 0), 18)
	made.lathe([Vector2(0.248, 0), Vector2(0.244, 0.0), Vector2(0.198, -0.013), Vector2(0.107, -0.09), Vector2(0.052, -0.21), Vector2(0.027, -0.35), Vector2(0, -0.37)], Vector3(-0.02, 1.2, -0.17) + Basis(Vector3.RIGHT, deg_to_rad(52)) * Vector3(0, 0.472, 0), "#d9694f r0.45", Vector3(52, 0, 0), 18)
	made.tube([Vector3(-0.02, 1.2, -0.17), Vector3(-0.02, 1.12, -0.23), Vector3(-0.02, 1.04, -0.225)], 0.018, BRASS, 10)
	made.tube([Vector3(-0.02, 0.96, -0.24), Vector3(-0.02, 1.05, -0.235)], 0.012, BRASS, 8)
	put(made)
	_disc = pivot(PLATTER)
	cylinder(0.135, 0.01, Vector3(0, 0.005, 0), "#d9694f r1", _disc)
	cylinder(0.127, 0.004, Vector3(0, 0.012, 0), "#0c0c0f r0.18", _disc)
	for r: float in [0.06, 0.085, 0.11]:
		cylinder(r, 0.0043, Vector3(0, 0.012, 0), "#15151a r0.3", _disc)
	_label = cylinder(0.045, 0.0046, Vector3(0, 0.0122, 0), "#7a2430 r0.5", _disc)
	box(Vector3(0.05, 0.0006, 0.007), Vector3(0, 0.0148, 0.02), "#d9b86a r0.5", _disc)
	cylinder(0.003, 0.02, Vector3(0, 0.018, 0), "#c9c8c4 r0.25 m1", _disc)
	_arm = pivot(Vector3(0.17, 1.025, -0.13))
	tube([Vector3(0, -0.03, 0), Vector3(0, 0, 0), Vector3(-0.02, 0.02, 0.06), Vector3(-0.055, 0.012, 0.16)], 0.008, BRASS, _arm)
	var box_ := cylinder(0.026, 0.014, Vector3(-0.06, 0.0, 0.178), BRASS, _arm)
	box_.rotation.z = 1.2
	_crank = pivot(Vector3(0.235, 0.9, 0.02))
	tube([Vector3.ZERO, Vector3(0.05, 0, 0), Vector3(0.055, -0.085, 0)], 0.006, BRASS, _crank)
	cylinder(0.011, 0.055, Vector3(0.083, -0.085, 0), "#4a2f1c r0.4", _crank).rotation.z = PI / 2.0
	handle("Wind the gramophone", Vector3(0.14, 0.24, 0.16), Vector3(0.3, 0.86, 0.02), func(_player: Player) -> void: wind())
	_start = handle("", Vector3(0.34, 0.12, 0.32), PLATTER + Vector3(0, 0.05, 0.02), func(_player: Player) -> void:
		if playing:
			stop()
		else:
			start())
	for i: int in RECORDS.size(): # In the open front of the cabinet, on their edges.
		var sleeve := pivot(Vector3(-0.19 + i * 0.095, 0.5, 0.22))
		var paper := BowlingAssembly.new()
		paper.box(Vector3(0.012, 0.25, 0.25), Vector3(0, 0, -0.1), ["#c9b98f r0.9", "#b9a988 r0.9", "#d2c29a r0.9", "#a9b0a0 r0.9", "#c9a98a r0.9"][i])
		paper.box(Vector3(0.05, 0.1, 0.002), Vector3(0.0, -0.02, 0.026), RECORDS[i].paint)
		put(paper, sleeve)
		var name_ := words(String(RECORDS[i].title), 0.0125, Vector3(0, -0.02, 0.0275), Color("ead9a8"), "deco", sleeve)
		name_.autowrap_mode = TextServer.AUTOWRAP_WORD
		name_.width = 0.046 / name_.pixel_size
		_sleeves.append(sleeve)
		handle("Play “%s,” %s, %s" % [RECORDS[i].title, RECORDS[i].by, RECORDS[i].year], Vector3(0.088, 0.27, 0.08), Vector3(-0.19 + i * 0.095, 0.5, 0.24), func(_player: Player) -> void: play_record(i))
	Sounds.set_up()
	_music = AudioStreamPlayer3D.new()
	_music.bus = Sounds.ROOM_BUS
	_music.unit_size = 4.0
	_music.max_distance = 26.0
	_music.volume_db = -3.0
	_music.position = Vector3(0, 1.45, 0.2)
	_music.finished.connect(_run_out)
	add_child(_music)
	_crackle = loop("loop_jazz_back_surface", PLATTER, -14.0, 8.0)
	_show()
	set_process(false)


func play_record(i: int) -> void:
	record = i
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_sleeves[i], "position:z", 0.3, 0.15)
	tween.tween_property(_sleeves[i], "position:z", 0.22, 0.25)
	start()


func start() -> void:
	if spring < 12.0:
		say("It needs winding.")
		sound("click", PLATTER, -10.0)
		return
	playing = true
	_music.stream = load(FOLDER + String(RECORDS[record].id) + ".ogg") as AudioStream
	_music.pitch_scale = 1.0
	_crackle.stop()
	sound("hotel_needle", PLATTER, -8.0)
	_music.play()
	create_tween().tween_property(_arm, "rotation:y", -0.62, 0.4)
	_show()
	set_process(true)
	fact("jazz_gramophone")
	say("“%s.” %s, %s." % [RECORDS[record].title, RECORDS[record].by, RECORDS[record].year])


func stop() -> void:
	playing = false
	_music.stop()
	_crackle.stop()
	create_tween().tween_property(_arm, "rotation:y", 0.0, 0.5)
	_show()
	set_process(false)


func wind() -> void:
	spring = SPRING
	sound("hotel_crank", _crank.position, -6.0)
	create_tween().tween_property(_crank, "rotation:x", _crank.rotation.x - TAU * 2.0, 1.3)


## The song is over. The needle goes round in the last groove until somebody lifts it.
func _run_out() -> void:
	if playing:
		_crackle.play()


func _show() -> void:
	_start.prompt = "Lift the needle" if playing else "Start the record"
	_label.material_override = Blocks.material(String(RECORDS[record].paint))


func _process(delta: float) -> void:
	spring -= delta
	var pace := clampf(spring / 10.0, 0.05, 1.0) ** 0.6
	_disc.rotation.y -= delta * 8.2 * pace
	_music.pitch_scale = maxf(pace, 0.3)
	_arm.rotation.y = lerpf(_arm.rotation.y, -0.62 - 0.22 * clampf(_music.get_playback_position() / 200.0, 0.0, 1.0), delta)
	if spring <= 0.4:
		stop()


func capture() -> Variant:
	return record


func restore(state: Variant) -> void:
	record = clampi(int(state), 0, RECORDS.size() - 1)
	_show()
