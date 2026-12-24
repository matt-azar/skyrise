class_name RestBarViolina
extends Prop
## A machine that plays the violin. Three of them stand inside a round bow of horsehair
## that turns, little levers press their strings, and a piano below keeps them company.
## Choose a paper roll and throw the lever. It stops where it is and goes on from there.
## Now and then it starts by itself, when nobody is looking.
##
## tools/audio/restaurant_bar.py plays the music and writes down what every lever does.

const ROLLS := "res://data/restaurant/bar_rolls.json"
const ORDER: Array[String] = ["je_te_veux", "reve", "diva"]
const BOW_AT := Vector3(0, 1.72, -0.01)
const BOW_RATE := 0.82 # Turns a second, as heard in the music.
const SHUT_DB := -6.0 ## How much the glass doors take away.
const ROWS := 24.0 # Rows of the paper's picture for each second.

var roll := ORDER[0]
var at := 0.0 ## Seconds into the roll.
var playing := false
var doors_open := false

var _rolls: Dictionary = {}
var _speaker: AudioStreamPlayer3D
var _keys: PianoKeys
var _voice: PianoVoice
var _bow: Node3D
var _bow_speed := 0.0
var _violins: Array[Node3D] = []
var _levers: Array[Node3D] = [] # Four for each violin.
var _pressed: Array[int] = [-1, -1, -1]
var _next_note := 0
var _next_key := 0
var _violin_until: Array[float] = [0.0, 0.0, 0.0]
var _key_until: Dictionary[int, float] = {}
var _paper: ShaderMaterial
var _pictures: Dictionary[String, Texture2D] = {}
var _lever: Node3D
var _start: Interactable
var _doors: Array[Node3D] = []
var _door_handle: Interactable
var _boxes: Dictionary[String, Interactable] = {}
var _card: Label3D
var _timer: Timer


func _ready() -> void:
	remember()
	_rolls = Building.read_json(ROLLS)
	_build_top()
	await FloorManager.breathe(self)
	_build_front()
	await FloorManager.breathe(self)
	_speaker = loop("restaurant_bar_" + roll, Vector3(0, 1.6, 0.2), 0.0, 26.0)
	_speaker.finished.connect(_finish)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_by_itself)
	add_child(_timer)
	_wait_a_while()
	set_process(false)
	_load()
	_show()
	Blocks.light_from_probes(self)


func _build_top() -> void:
	_bow = pivot(BOW_AT)
	lathe([Vector2(0.298, -0.014), Vector2(0.32, -0.014), Vector2(0.32, 0.014), Vector2(0.298, 0.014)], Vector3.ZERO, "#6b2f16 r0.25", _bow)
	lathe([Vector2(0.297, 0.013), Vector2(0.297, -0.013)], Vector3.ZERO, "#e9e2cc r0.8", _bow) # The hair, on the inside.
	for i: int in 12:
		ball(0.007, Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * 0.321, RestDish.GILT, _bow)
	var scene := load("res://game/props/generated/rest_bar_violin.tscn") as PackedScene
	for i: int in 3:
		var turn := deg_to_rad([-60.0, 0.0, 60.0][i])
		var stand := pivot(Vector3(sin(turn) * 0.25, BOW_AT.y - 0.175, BOW_AT.z + cos(turn) * 0.25))
		stand.rotation.y = turn
		var one := scene.instantiate() as Node3D
		stand.add_child(one)
		_violins.append(stand)
		for j: int in 4:
			var lever := pivot(Vector3(0.062, 0.27 + j * 0.036, 0.034), stand)
			box(Vector3(0.06, 0.005, 0.006), Vector3(-0.027, 0, 0.006), "#b8923f r0.26 m0.9", lever)
			ball(0.0055, Vector3(-0.058, 0, 0.003), "#efe6d0 r0.7", lever)
			_levers.append(lever)
		tube([Vector3(0.062, 0.25, 0.034), Vector3(0.062, 0.4, 0.034), Vector3(0.045, 0.52, 0.0), Vector3(0.02, 0.7, -0.2)], 0.0045, "#b8923f r0.26 m0.9", stand)
	for side: int in 2:
		var way := -1.0 if side == 0 else 1.0
		var hinge := pivot(Vector3(way * 0.695, 1.215, 0.322))
		var wide := 0.688
		box(Vector3(wide - 0.05, 1.08, 0.003), Vector3(-way * wide / 2.0, 0.57, 0), "#dcebe4 r0.05 a0.05", hinge)
		for x: float in [0.02, wide - 0.02]:
			box(Vector3(0.036, 1.14, 0.022), Vector3(-way * x, 0.57, 0), "#5a2a17 r0.35", hinge)
		for y: float in [0.018, 1.122]:
			box(Vector3(wide, 0.036, 0.022), Vector3(-way * wide / 2.0, y, 0), "#5a2a17 r0.35", hinge)
		tube([Vector3(-way * 0.04, 0.05, 0.012), Vector3(-way * 0.1, 0.3, 0.012), Vector3(-way * 0.05, 0.62, 0.012), Vector3(-way * 0.2, 0.98, 0.012), Vector3(-way * 0.62, 1.09, 0.012)], 0.0055, RestDish.GILT, hinge)
		ball(0.012, Vector3(-way * (wide - 0.022), 0.5, 0.02), RestDish.GILT, hinge)
		_doors.append(hinge)
	_door_handle = handle("", Vector3(0.3, 0.8, 0.08), Vector3(0, 1.72, 0.36), func(_player: Player) -> void: open_doors(not doors_open))


func _build_front() -> void:
	_keys = PianoKeys.new()
	_keys.position = Vector3(0, 0.736, 0.36)
	add_child(_keys)
	_voice = PianoVoice.new()
	_voice.volume_db = -10.0
	_voice.position = Vector3(0, 0.8, 0.1)
	add_child(_voice)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.3, 0.27)
	_paper = ShaderMaterial.new()
	_paper.shader = load("res://game/music/paper.gdshader")
	sheet.material = _paper
	part(sheet, Vector3(0, 0.985, 0.1))
	words("AUTOMATIC VIOLINS", 0.052, Vector3(0, 2.53, 0.298), Color("d9b25c"), "deco")
	_card = words("", 0.017, Vector3(0, 0.815, 0.1365), Color("ead9a8"), "serif_italic")
	# The lever on the right.
	rounded(Vector3(0.07, 0.17, 0.012), 0.005, Vector3(0.47, 0.985, 0.14), RestDish.GILT)
	_lever = pivot(Vector3(0.47, 0.985, 0.146))
	tube([Vector3.ZERO, Vector3(0, 0.02, 0.03), Vector3(0, 0.055, 0.06)], 0.006, RestDish.GILT, _lever)
	ball(0.014, Vector3(0, 0.062, 0.066), RestDish.PLATE, _lever)
	_start = handle("", Vector3(0.18, 0.26, 0.14), Vector3(0.47, 0.99, 0.18), func(_player: Player) -> void: set_playing(not playing))
	# The rolls in their boxes, on the ledge to the left.
	for i: int in ORDER.size():
		var place := Vector3(-0.47, 0.824 + i * 0.062, 0.18)
		var about: Dictionary = _rolls[ORDER[i]]
		rounded(Vector3(0.33, 0.058, 0.066), 0.004, place, ["#14464c r0.7", "#5a1f2c r0.7", "#7a5a2c r0.7"][i])
		box(Vector3(0.27, 0.036, 0.001), place + Vector3(0, 0, 0.0333), "#e9dfc2 r0.9")
		words(String(about.title), 0.0155, place + Vector3(0, 0.004, 0.0342), Color("2a2018"), "serif_italic")
		words("%s, %d" % [about.composer, int(about.year)], 0.008, place + Vector3(0, -0.011, 0.0342), Color("2a2018"), "serif")
		_boxes[ORDER[i]] = handle("", Vector3(0.33, 0.058, 0.09), place + Vector3(0, 0, 0.01), func(_player: Player) -> void: choose(ORDER[i]))
	handle("Press a key", Vector3(1.22, 0.06, 0.16), Vector3(0, 0.73, 0.29), _touch_key)


## The key that the player looks at sounds.
func _touch_key(player: Player) -> void:
	var from := _keys.to_local(player.camera.global_position)
	var way := _keys.global_basis.inverse() * -player.camera.global_basis.z
	var note := _keys.note_at(from + way * (-from.y / way.y)) if way.y < -0.01 else -1
	if note < 0:
		note = [60, 64, 67, 72].pick_random()
	_keys.press(note)
	_voice.strike(note, 0.5)
	await get_tree().create_timer(0.35, false).timeout
	if not _key_until.has(note):
		_keys.release(note)
	_voice.let_go(note)


# --- Playing


func choose(id: String) -> void:
	if id == roll and playing:
		Captions.say(self, "It is playing that one.")
		return
	var was := playing
	set_playing(false)
	roll = id
	at = 0.0
	sound("restaurant_bar_rewind", Vector3(0, 1.0, 0.1), -10.0)
	_load()
	_show()
	if was:
		await get_tree().create_timer(1.8, false).timeout
		if roll == id and not playing:
			set_playing(true)


func set_playing(now: bool) -> void:
	if playing == now:
		return
	playing = now
	sound("restaurant_bar_lever", Vector3(0.47, 0.98, 0.14), -8.0)
	if now:
		_speaker.stream = Sounds.stream("restaurant_bar_" + roll)
		_speaker.play(at)
		_seek()
		set_process(true)
		fact("violin_machine")
	else:
		_speaker.stop()
		_let_go()
		_wait_a_while()
	_show()


## The end of the roll. The paper runs back by itself.
func _finish() -> void:
	if not playing:
		return
	playing = false
	at = 0.0
	_speaker.stop()
	_let_go()
	sound("restaurant_bar_rewind", Vector3(0, 1.0, 0.1), -12.0)
	_wait_a_while()
	_show()


func seconds() -> float:
	return float(_rolls[roll].seconds)


func _wait_a_while() -> void:
	_timer.start(randf_range(260.0, 480.0))


func _by_itself() -> void:
	var restaurant := Personne.of(self)
	if restaurant == null or playing:
		return
	restaurant.when_unseen(self, Vector3(0, 1.5, 0.2), start_alone)


## Puts on another roll and begins, with nobody near.
func start_alone() -> void:
	if playing:
		return
	if at <= 0.0:
		roll = ORDER[(ORDER.find(roll) + 1) % ORDER.size()]
		_load()
	set_playing(true)


func _load() -> void:
	_speaker.stream = Sounds.stream("restaurant_bar_" + roll)
	_paper.set_shader_parameter(&"seconds", seconds() + 1.0)
	_seek()


## The holes for the violins and the piano, as a picture with a column for each note.
func _picture() -> Texture2D:
	if not _pictures.has(roll):
		var image := Image.create_empty(88, int((seconds() + 1.0) * ROWS), false, Image.FORMAT_R8)
		for list: String in ["violins", "keys"]:
			for hole: Array in _rolls[roll][list]:
				image.fill_rect(Rect2i(int(hole[2]) - PianoVoice.LOW, int(float(hole[0]) * ROWS), 1, maxi(int(float(hole[1]) * ROWS) - 1, 1)), Color.WHITE)
		_pictures[roll] = ImageTexture.create_from_image(image)
	return _pictures[roll]


## Finds the first notes that are still to come.
func _seek() -> void:
	_paper.set_shader_parameter(&"holes", _picture())
	_paper.set_shader_parameter(&"now", at)
	_next_note = 0
	_next_key = 0
	var violins: Array = _rolls[roll].violins
	var keys: Array = _rolls[roll].keys
	while _next_note < violins.size() and float(violins[_next_note][0]) < at:
		_next_note += 1
	while _next_key < keys.size() and float(keys[_next_key][0]) < at:
		_next_key += 1


func _let_go() -> void:
	_keys.release_all()
	_key_until.clear()
	for i: int in 3:
		_violin_until[i] = 0.0
		_pressed[i] = -1


func _process(delta: float) -> void:
	_bow_speed = move_toward(_bow_speed, 1.0 if playing else 0.0, delta * 0.9)
	_bow.rotation.y -= TAU * BOW_RATE * _bow_speed * delta
	if playing:
		at += delta
		if at >= seconds():
			_finish()
		else:
			_paper.set_shader_parameter(&"now", at)
			_strike()
	var still := not playing and _bow_speed <= 0.0
	for i: int in 3:
		if at > _violin_until[i]:
			_pressed[i] = -1
		var bowed := _pressed[i] >= 0
		_violins[i].rotation.x = move_toward(_violins[i].rotation.x, 0.045 if bowed else 0.0, delta * 0.7) # Into the bow.
		for j: int in 4:
			var lever := _levers[i * 4 + j]
			var wanted := -0.006 if _pressed[i] == j else 0.0
			lever.position.z = move_toward(lever.position.z, 0.034 + wanted, delta * 0.2)
			still = still and is_equal_approx(lever.position.z, 0.034 + wanted)
		still = still and is_zero_approx(_violins[i].rotation.x)
	if still:
		set_process(false)


func _strike() -> void:
	var violins: Array = _rolls[roll].violins
	while _next_note < violins.size() and float(violins[_next_note][0]) <= at:
		var note: Array = violins[_next_note]
		var which := int(note[3])
		_pressed[which] = int(note[2]) % 4
		_violin_until[which] = float(note[0]) + float(note[1])
		_next_note += 1
	var keys: Array = _rolls[roll].keys
	while _next_key < keys.size() and float(keys[_next_key][0]) <= at:
		var key: Array = keys[_next_key]
		_keys.press(int(key[2]))
		_key_until[int(key[2])] = float(key[0]) + float(key[1]) * 0.9
		_next_key += 1
	for note: int in _key_until.keys():
		if at > _key_until[note]:
			_key_until.erase(note)
			_keys.release(note)


func open_doors(now: bool, instant := false) -> void:
	doors_open = now
	for i: int in 2:
		var turn := deg_to_rad(112.0) * (-1.0 if i == 0 else 1.0) if now else 0.0
		if instant:
			_doors[i].rotation.y = turn
		else:
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_doors[i], "rotation:y", turn, 0.8)
	if instant:
		_speaker.volume_db = 0.0 if now else SHUT_DB
	else:
		sound("door_open" if now else "door_close", Vector3(0, 1.7, 0.25), -16.0, 1.5)
		create_tween().tween_property(_speaker, "volume_db", 0.0 if now else SHUT_DB, 0.6)
	_show()


func _show() -> void:
	_start.prompt = "Stop the machine" if playing else "Start the machine" if at <= 0.0 else "Let it go on"
	_lever.rotation.x = 0.9 if playing else 0.0
	_door_handle.prompt = "Close the glass doors" if doors_open else "Open the glass doors"
	_card.text = "%s, %s" % [_rolls[roll].title, _rolls[roll].composer]
	for id: String in _boxes:
		_boxes[id].prompt = ("Playing: " if id == roll else "Put on: ") + String(_rolls[id].title)


## For pictures: open, and in the middle of a tune.
func pose_at(moment: float) -> void:
	open_doors(true, true)
	at = moment
	set_playing(true)


func capture() -> Variant:
	return {"roll": roll, "at": at, "playing": playing, "doors": doors_open}


func restore(state: Variant) -> void:
	var from := state as Dictionary
	set_playing(false)
	roll = String(from.get("roll", ORDER[0]))
	if not _rolls.has(roll):
		roll = ORDER[0]
	at = clampf(float(from.get("at", 0.0)), 0.0, seconds() - 0.5)
	open_doors(bool(from.get("doors", false)), true)
	_load()
	set_playing(bool(from.get("playing", false)))
	_show()
