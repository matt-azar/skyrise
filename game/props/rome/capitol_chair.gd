class_name RomeCapitolChair
extends Prop
## Caesar's chair, and the last session of the Senate. The player sits down and answers
## what is handed up. Whenever their eyes are on a paper, the cloaks that were left on
## the benches come nearer. It ends in thunder and the dark, and nothing is shown.
##
## The session can be left at any moment and goes on from the same petition. The words
## are in data/julius_caesar/capitol_petitions.json.

const FILE := "res://data/julius_caesar/capitol_petitions.json"
const LINES := "rome_capitol/"
const HERE := Vector3(0, 0.36, -11.75) # This prop in the room's own coordinates.
const EYE := Vector3(0, 1.26, 0.04)
const LAP := deg_to_rad(-84.0)
const LOOK := Vector2(1.95, 1.05) # How far the head turns, sideways and up.
const PAPER := Vector2(0.24, 0.32)
const LATE := 11.0
## Where each empty cloak is after so many petitions: its shape, and x, height and z in the room.
const CLOAKS: Array[Array] = [
	# Brutus
	[["lie", -5.12, 0.16, -10.8], ["sit", -5.1, 0.16, -10.8], ["stand", -3.7, 0, -9.7], ["stand", -2.9, 0, -8.7], ["stand", -1.6, 0, -9.3], ["kneel", -0.55, 0, -9.85], ["stand", -0.42, 0.12, -10.45]],
	# Cassius
	[["lie", -6.33, 0.52, -11.43], ["sit", -6.31, 0.52, -11.43], ["sit", -5.1, 0.16, -11.43], ["stand", -3.6, 0, -10.6], ["stand", 1.8, 0, -9.4], ["kneel", 1.35, 0, -10.0], ["stand", 0.95, 0.36, -11.05]],
	# Casca, who comes round behind
	[["lie", -7.55, 0.88, -13.07], ["sit", -7.53, 0.88, -13.07], ["sit", -6.31, 0.52, -13.07], ["sit", -5.1, 0.16, -13.07], ["stand", -2.35, 0.36, -11.5], ["stand", 1.05, 0.36, -12.0], ["stand", 0.78, 0.36, -11.95]],
	# Decius
	[["lie", 5.12, 0.16, -10.17], ["sit", 5.1, 0.16, -10.17], ["stand", 3.7, 0, -9.3], ["stand", 1.5, 0, -7.5], ["stand", -2.7, 0, -10.0], ["stand", 2.0, 0, -10.05], ["stand", 0.38, 0.12, -10.42]],
	# Metellus
	[["lie", 5.12, 0.16, -11.43], ["sit", 5.1, 0.16, -11.43], ["sit", 5.1, 0.16, -10.8], ["stand", 2.8, 0, -9.1], ["kneel", 0.35, 0, -9.6], ["kneel", 0.42, 0, -9.9], ["kneel", 0.0, 0, -9.6]],
	# Cinna
	[["lie", 6.33, 0.52, -10.8], ["sit", 6.31, 0.52, -10.8], ["sit", 6.31, 0.52, -11.43], ["stand", 3.6, 0, -10.8], ["stand", 2.6, 0, -10.1], ["stand", -1.45, 0, -10.0], ["stand", -0.98, 0.36, -11.1]],
	# Ligarius
	[["lie", 7.55, 0.88, -13.7], ["sit", 7.53, 0.88, -13.7], ["sit", 7.53, 0.88, -11.43], ["sit", 5.1, 0.16, -13.07], ["stand", -0.5, 0, -8.2], ["stand", -1.7, 0.36, -11.35], ["stand", -0.85, 0.36, -11.9]],
]

## How many petitions have been answered in this session.
var at := 0
var answers: Array[String] = []
var reading := false

var _petitions: Array
var _ending: Array
var _opening: Array
var _station: PropStation
var _voice: Voice
var _murmur: AudioStreamPlayer3D
var _gloom: ColorRect
var _paper: MeshInstance3D
var _sheet: SubViewport
var _lap: Node3D
var _cloaks: Array[MeshInstance3D] = []
var _shapes: Dictionary[String, Mesh] = {}
var _stage: Array[int] = []
var _turn := 0 # Goes up whenever what was going on is over.
var _asking := false
var _ends := false
var _down := 0.0
var _wants_down := false
var _look := Vector2.ZERO
var _tween: Tween


func _ready() -> void:
	var data := Building.read_json(FILE)
	_petitions = data.petitions
	_opening = data.opening
	_ending = data.ending
	_station = station("Take Caesar's chair", "Mouse  Look round      Number keys  Answer      [Space]  Read      [Esc]  Stand up",
			Vector3(0.86, 0.5, 0.56), Vector3(0, 0.42, 0), EYE, EYE + Vector3(0, -0.04, 1))
	_station.began.connect(_sit)
	_station.finished.connect(_stand)
	_station.pressed.connect(_press)
	_voice = Voice.add_to(self, EYE)
	_murmur = loop("loop_rome_capitol_murmur", Vector3(0, 1, 4), -60.0, 20.0)
	for id: String in ["lie", "sit", "stand", "kneel"]:
		_shapes[id] = RomeCapitol.cloth("cloak_" + id)
	for i: int in CLOAKS.size():
		var cloak := MeshInstance3D.new()
		cloak.name = "Cloak%d" % i
		cloak.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(cloak)
		_cloaks.append(cloak)
		_stage.append(-1)
		_put(i, 0)
	_make_paper()
	_make_lap()
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_gloom = ColorRect.new()
	_gloom.color = Color(0, 0, 0, 0)
	_gloom.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gloom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gloom.visible = false
	layer.add_child(_gloom)
	remember()
	set_process(false)


func _exit_tree() -> void:
	_turn += 1


func capture() -> Dictionary:
	return {"at": at, "answers": answers}


func restore(state: Dictionary) -> void:
	at = clampi(int(state.get("at", 0)), 0, _petitions.size() - 1)
	answers.assign(state.get("answers", []))
	answers.resize(at)
	for i: int in _cloaks.size():
		_put(i, at)


func is_running() -> bool:
	return _station.in_use()


# --- The session

func _sit() -> void:
	_turn += 1
	_ends = false
	_down = 0.0
	_wants_down = false
	_look = Vector2.ZERO
	_lap.visible = true
	_voice.position = EYE
	var mantle := RomeCapitol.other(self, "CapitolMantle") as RomeCapitolMantle
	if mantle != null:
		mantle.lay(RomeCapitolMantle.WORN)
	var blades := RomeCapitol.other(self, "CapitolBlades") as RomeCapitolBlades
	if blades != null:
		blades.clear_away()
	_murmur.volume_db = -26.0
	_murmur.play()
	_gloom.visible = true
	set_process(true)
	answers.resize(at)
	if at == 0:
		_keep_record(false)
	_go_on(_turn, at == 0)


func _stand() -> void:
	if _ends:
		return
	_turn += 1
	if not _voice.is_inside_tree(): # The whole floor is going.
		return
	_put_away()
	_voice.quiet()
	var mantle := RomeCapitol.other(self, "CapitolMantle") as RomeCapitolMantle
	if mantle != null:
		mantle.lay(RomeCapitolMantle.FOLDED)


## Everything that shows only while somebody sits here.
func _put_away() -> void:
	_asking = false
	reading = false
	_lap.visible = false
	_paper.visible = false
	_murmur.stop()
	Captions.offer(self, [])
	if not _ends:
		_gloom.visible = false


func _go_on(turn: int, opens: bool) -> void:
	if opens:
		await _wait(0.7)
		if turn != _turn or not await _say_all(_opening, turn):
			return
	while at < _petitions.size():
		await _hear(_petitions[at], turn)
		if turn != _turn:
			return
	_murmur.stop()
	if not await _say_all(_ending, turn):
		return
	_end()


## One petition, from the hand that holds it up to the answer.
func _hear(petition: Dictionary, turn: int) -> void:
	_asking = false
	var has_paper: bool = petition.has("paper")
	_paper.visible = has_paper
	if has_paper:
		_draw(String(petition.paper))
		_hold_paper(false, 0.01)
		sound(String(petition.get("sound", "page")), Vector3(0, 0.9, 0.7), -10.0)
	reading = false
	_asking = true
	_offer()
	if not await _say_all(petition.say, turn, func() -> bool: return _asking and at < _petitions.size() and _petitions[at] == petition):
		if turn != _turn:
			return
	var waited := 0.0
	while _asking and turn == _turn:
		await get_tree().process_frame
		if turn != _turn:
			return
		waited += get_process_delta_time() if not reading else 0.0
		if waited > LATE and petition.has("late"):
			waited = -1000.0
			_say(String(petition.late))
	if turn != _turn:
		return
	# Eyes down while it is written up, and that is when they move.
	var answer: Array = _answer_of(petition, answers[at])
	at += 1
	_wants_down = true
	Captions.offer(self, [])
	_hold_paper(true, 0.2)
	_keep_record(false)
	await _wait(0.55)
	if turn != _turn:
		return
	if not String(answer[2]).is_empty():
		_say(String(answer[2]))
	else:
		_voice.quiet()
	await _wait(1.0)
	if turn != _turn:
		return
	_paper.visible = false
	reading = false
	_wants_down = false
	while _voice.is_speaking():
		await get_tree().process_frame
		if turn != _turn:
			return
	await _wait(0.9)


## The clap, the dark, and what the light finds when it comes back. Runs to its end by itself.
func _end() -> void:
	_ends = true
	_turn += 1
	var player := _station.player
	player.frozen = true
	var rome := Rome.of(self)
	if rome != null:
		rome.strike(1.0)
	Sounds.play(self, "rome_capitol_clap", EYE, 0.0)
	_fade(1.0, 0.14)
	await _wait(2.0)
	_say("et_tu")
	while _voice.is_speaking():
		await get_tree().process_frame
	_put_away()
	at = 0
	_down = 0.0
	_wants_down = false
	for i: int in _cloaks.size():
		_put(i, 0)
	var mantle := RomeCapitol.other(self, "CapitolMantle") as RomeCapitolMantle
	if mantle != null:
		mantle.lay(RomeCapitolMantle.FALLEN)
	var blades := RomeCapitol.other(self, "CapitolBlades") as RomeCapitolBlades
	if blades != null:
		blades.lay_out()
	_station.leave()
	player.place(to_global(Vector3(0, 0.02 - HERE.y, 4.3)), global_rotation.y, deg_to_rad(-10))
	_keep_record(true)
	await _wait(2.4)
	_fade(0.0, 4.0)
	await _wait(1.6)
	player.frozen = false
	_voice.position = Vector3(0, 1.0, 9.0)
	_say("liberty")
	while _voice.is_speaking():
		await get_tree().process_frame
	_ends = false
	_gloom.visible = false
	set_process(_is_moving())
	Rome.play(self, "3.1")
	if rome != null:
		rome.tell(&"ides", {"constant": answers.size() > 0 and answers[-1] == "refuse", "granted": answers.count("grant")})


func _press(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_turn_head(-motion)
	if not _asking:
		return
	var petition: Dictionary = _petitions[at]
	var has_paper: bool = petition.has("paper")
	var picked := Captions.picked(event)
	if has_paper and (picked == 0 or event.is_action_pressed(&"fire")):
		reading = not reading
		_wants_down = reading
		_hold_paper(reading, 0.35)
		sound("page", Vector3(0, 0.9, 0.4), -14.0, 1.1)
		_offer()
	elif picked >= (1 if has_paper else 0) and picked < (petition.answers as Array).size() + (1 if has_paper else 0):
		answers.append(String(petition.answers[picked - (1 if has_paper else 0)][0]))
		_asking = false


func _offer() -> void:
	var petition: Dictionary = _petitions[at]
	var words: Array = [] if not petition.has("paper") else ["Look up" if reading else "Read it"]
	for answer: Array in petition.answers:
		words.append(answer[1])
	Captions.offer(self, words)


func _answer_of(petition: Dictionary, key: String) -> Array:
	for answer: Array in petition.answers:
		if answer[0] == key:
			return answer
	return petition.answers[0]


## Tells the clerk, who has a pen somewhere behind the desk.
func _keep_record(done: bool) -> void:
	var rome := Rome.of(self)
	if rome == null:
		return
	var today := {"answers": answers.duplicate(), "done": done}
	rome.memory[RomeCapitol.TODAY] = today
	if done:
		var nights: Array = rome.memory.get_or_add(RomeCapitol.NIGHTS, [])
		nights.append(today.duplicate(true))
	rome.tell(&"capitol_record", today)


# --- Voices

func _say(id: String) -> void:
	# Caesar speaks from the chair. The others start by the door and end at its foot.
	var near := clampf(at / 6.0, 0.0, 1.0)
	if id in ["amiss", "last", "cause", "cur", "what_brutus", "star", "moved", "et_tu"]:
		_voice.position = EYE + Vector3(0, -0.1, 0.3)
	elif id in ["thrive", "fare"]:
		_voice.position = EYE + Vector3(-0.5, 0, 0.25)
	elif id == "hands":
		_voice.position = EYE + Vector3(-0.7, 0.2, -0.5)
	elif id != "liberty":
		_voice.position = Vector3(0.6 if at % 2 == 0 else -0.6, 1.0, lerpf(4.5, 1.3, near))
	_voice.speak(LINES + id)


## Says lines one after another. False if they were cut off.
func _say_all(ids: Array, turn: int, wanted := Callable()) -> bool:
	for id: String in ids:
		_say(id)
		while _voice.is_speaking():
			await get_tree().process_frame
			if turn != _turn or wanted.is_valid() and not wanted.call():
				return false
		await _wait(0.25)
		if turn != _turn or wanted.is_valid() and not wanted.call():
			return false
	return true


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


# --- What the player sees

func _turn_head(by: Vector2) -> void:
	_look = (_look + by).clamp(-LOOK, LOOK)


func _process(delta: float) -> void:
	for i: int in _cloaks.size():
		if _stage[i] != at and not (_is_seen(_place(i, _stage[i])) or _is_seen(_place(i, at))):
			_put(i, at)
	if not _station.in_use():
		if not _is_moving() and not _ends:
			set_process(false)
		return
	_turn_head(Vector2(-_station.stick().x, 0.0) * 1.7 * delta)
	_down = move_toward(_down, 1.0 if _wants_down else 0.0, delta / 0.4)
	var part := smoothstep(0.0, 1.0, _down)
	var looking := Basis.from_euler(Vector3(lerpf(_look.y - 0.04, LAP, part), PI + _look.x * (1.0 - part), 0))
	_station.aim(global_transform * Transform3D(looking, EYE))
	_murmur.volume_db = lerpf(-26.0, -12.0, at / 6.0) - 7.0 * part
	if not _ends:
		_gloom.color.a = 0.045 * at


func _is_moving() -> bool:
	return _stage.any(func(stage: int) -> bool: return stage != at)


func _place(i: int, stage: int) -> Array:
	return CLOAKS[i][clampi(stage, 0, CLOAKS[i].size() - 1)]


func _put(i: int, stage: int) -> void:
	var place := _place(i, stage)
	var where := Vector3(place[1], place[2], place[3]) - HERE
	_stage[i] = stage
	if place[0] == "lie":
		where.y += 0.05 # Over the cushion.
	_cloaks[i].mesh = _shapes[place[0]]
	_cloaks[i].position = where
	if place[0] in ["lie", "sit"]:
		_cloaks[i].rotation.y = (PI / 2.0 if where.x < 0.0 else -PI / 2.0) + 0.12 * sin(i * 2.1)
	else:
		_cloaks[i].rotation.y = atan2(-where.x, -where.z)


## True if a cloak in this place would be in the picture.
func _is_seen(place: Array) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var foot := to_global(Vector3(place[1], place[2], place[3]) - HERE)
	for up: float in [0.1, 0.6, 1.2, 1.7]:
		if camera.is_position_in_frustum(foot + Vector3.UP * up):
			return true
	return false


func _fade(to: float, seconds: float) -> void:
	_gloom.visible = true
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_gloom, ^"color:a", to, seconds)


func _make_paper() -> void:
	_sheet = SubViewport.new()
	_sheet.disable_3d = true
	_sheet.size = Vector2i(DocumentPage.WIDTH, roundi(DocumentPage.WIDTH * PAPER.y / PAPER.x))
	add_child(_sheet)
	var mesh := QuadMesh.new()
	mesh.size = PAPER
	var material := StandardMaterial3D.new()
	material.roughness = 0.8
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_texture = _sheet.get_texture()
	material.emission_enabled = true
	material.emission_texture = _sheet.get_texture()
	material.emission_energy_multiplier = 0.4
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mesh.material = material
	_paper = part(mesh, Vector3.ZERO, _station.view)
	_paper.visibility_range_end = 0.0
	_paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paper.visible = false


func _draw(id: String) -> void:
	for old: Node in _sheet.get_children():
		old.queue_free()
	_sheet.add_child(DocumentPage.new(Document.find(LINES + id), 0))
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


## Up in front of the eyes on the left, or low in the hand.
func _hold_paper(close: bool, seconds: float) -> void:
	var half := tan(deg_to_rad(Settings.field_of_view) / 2.0)
	var away := PAPER.y * 0.6 / half
	var pose := Transform3D(Basis.IDENTITY, Vector3(-half * away * 1.15, 0, -away)) if close \
			else Transform3D(Basis.from_euler(Vector3(deg_to_rad(-38), deg_to_rad(12), deg_to_rad(4))), Vector3(-0.39, -0.3, -0.6))
	var from := _paper.transform
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_method(func(done: float) -> void: _paper.transform = from.interpolate_with(pose, done), 0.0, 1.0, seconds)


## Caesar's knees under the mantle, for whoever looks down.
func _make_lap() -> void:
	_lap = pivot(Vector3.ZERO)
	var crimson := Blocks.material("rome_crimson")
	var parts: Array = []
	for side: float in [-1.0, 1.0]:
		parts.append([Shapes.sphere(Vector3(0.27, 0.2, 0.66), crimson, 20), Transform3D(Basis.IDENTITY, Vector3(0.14 * side, 0.6, 0.2))])
		parts.append([Shapes.sphere(Vector3(0.24, 0.72, 0.24), crimson, 20), Transform3D(Basis.IDENTITY, Vector3(0.15 * side, 0.34, 0.46))])
		for k: int in 4:
			var x := side * (0.03 + 0.07 * k)
			parts.append([Shapes.tube(PackedVector3Array([Vector3(x, 0.665, -0.05), Vector3(x * 1.1, 0.7 - 0.02 * k, 0.24), Vector3(x * 1.2, 0.62, 0.5), Vector3(x * 1.25, 0.1, 0.57)]), 0.022, crimson, 7), Transform3D.IDENTITY])
	part(RomeCapitol.joined(parts), Vector3.ZERO, _lap)
	_lap.visible = false
