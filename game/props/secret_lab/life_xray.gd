class_name LabLifeXray
extends LabLife
## A light box on the wall with three clips, and a rack of eight X-ray films.
## The origin is on the floor by the wall and it faces +Z.

const CLIPS: Array[Vector3] = [Vector3(-0.42, 1.52, 0.115), Vector3(0.0, 1.52, 0.115), Vector3(0.42, 1.52, 0.115)]
const SIZE := Vector2(0.36, 0.45)
const RACK := Vector3(-0.525, 0.86, 0.13)
const FILMS: Array[Array] = [
	["lunch", "One sandwich, one apple, one flask. Dell says the apple was a plant."],
	["box", "A box, and what is in it, and what is in that."],
	["Specimen 9", "Asleep. No bones at all. Three buttons, so that is where they went."],
	["hand", "Sgt. Dell's hand. It was easier to X-ray both."],
	["suitcase", "Found packed by the elevator in 1956. Nobody had packed it."],
	["pear", "An ordinary canteen pear. We ate the rest of that crate very slowly."],
	["seed", "Packet 4. It is looking for the way out. We gave it a pot."],
	["empty box", "Checked. Empty. Do stand back a little, though."],
]

var hung: Array[int] = [-1, -1, -1]
var is_lit := false

var _films: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _panel: MeshInstance3D
var _switch: Interactable
var _buzz: AudioStreamPlayer3D
var _tweens: Array[Tween] = []


func _ready() -> void:
	remember()
	_panel = box(Vector3(1.3, 0.52, 0.004), Vector3(0, 1.52, 0.106), "#c9ccc4 r0.4")
	for i: int in 2:
		box(Vector3(0.02, 0.52, 0.008), Vector3((i - 0.5) * 0.42, 1.52, 0.108), "#b9bcbd r0.35 m0.85")
	for clip: Vector3 in CLIPS:
		rounded(Vector3(0.3, 0.016, 0.02), 0.005, clip + Vector3(0, 0.235, 0.004), "#b9bcbd r0.3 m0.9")
	for i: int in FILMS.size():
		var film := part(card(SIZE, Rect2(i % 4 / 4.0, floori(i / 4.0) / 2.0, 0.25, 0.5), paper("films.webp"), true), Vector3.ZERO)
		_films.append(film)
		_tweens.append(null)
		var grip := handle("Hang the film: " + String(FILMS[i][0]), Vector3(0.13, 0.4, 0.08), _in_rack(i).origin + Vector3(0, 0.1, 0.02), func(_player: Player) -> void: _use(i))
		_handles.append(grip)
		var tab := words(str(i + 1), 0.03, RACK + Vector3(i * 0.15, -0.115, 0.055), INK, "typed")
		tab.visibility_range_end = 6.0
	_switch = handle("Turn on the light box", Vector3(0.12, 0.14, 0.1), Vector3(0.74, 1.4, 0.08), func(_player: Player) -> void: light(not is_lit))
	_buzz = loop("loop_lab_life_tubes", Vector3(0, 1.52, 0.1), -20.0, 6.0)
	_arrange(true)
	_show()


func capture() -> Variant:
	return {"hung": hung, "lit": is_lit}


func restore(state: Variant) -> void:
	var saved: Array = (state as Dictionary).get("hung", [])
	for i: int in mini(saved.size(), 3):
		hung[i] = int(saved[i])
	is_lit = bool((state as Dictionary).get("lit", false))
	_arrange(true)
	_show()


static func _in_rack(i: int) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(-0.22, 0.95, 0)), RACK + Vector3(i * 0.15, 0.08, 0))


func light(now: bool) -> void:
	is_lit = now
	noise("lab_life_tubes" if now else "click", Vector3(0, 1.5, 0.1), -9.0)
	_switch.prompt = "Turn off the light box" if now else "Turn on the light box"
	if now: # They catch on the third try.
		var tween := create_tween()
		for step: Array in [[true, 0.08], [false, 0.22], [true, 0.06], [false, 0.26], [true, 0.0]]:
			tween.tween_callback(_glow.bind(step[0]))
			tween.tween_interval(step[1])
		tween.tween_callback(_show)
	else:
		_show()


func _show() -> void:
	_glow(is_lit)
	_switch.prompt = "Turn off the light box" if is_lit else "Turn on the light box"
	if is_lit and away() < 9.0:
		_buzz.play()
	else:
		_buzz.stop()


func _glow(lit: bool) -> void:
	_panel.set_surface_override_material(0, Blocks.material("#eef4ee g1.1" if lit else "#c9ccc4 r0.4"))
	for i: int in _films.size():
		_films[i].set_surface_override_material(0, paper("films.webp", 1.1) if lit and i in hung else paper("films.webp"))


func _use(i: int) -> void:
	var clip := hung.find(i)
	if clip >= 0:
		hung[clip] = -1
	else:
		clip = hung.find(-1)
		if clip < 0: # All full: the first one makes room.
			clip = 0
			hung[0] = -1
		hung[clip] = i
		say(FILMS[i][1], 5.0)
	noise("lab_life_film", CLIPS[clip], -7.0, randf_range(0.92, 1.08))
	_arrange()
	_glow(is_lit)


func _arrange(instant := false) -> void:
	for i: int in _films.size():
		var clip := hung.find(i)
		var goal := _in_rack(i) if clip < 0 else Transform3D(Basis.IDENTITY, CLIPS[clip])
		_handles[i].prompt = ("Hang" if clip < 0 else "Take down") + " the film: " + String(FILMS[i][0])
		_handles[i].position = goal.origin + (Vector3(0, 0.1, 0.02) if clip < 0 else Vector3(0, 0, 0.02))
		if _tweens[i] != null:
			_tweens[i].kill()
			_tweens[i] = null
		if instant:
			_films[i].transform = goal
		elif not _films[i].transform.is_equal_approx(goal):
			_tweens[i] = create_tween()
			_tweens[i].tween_property(_films[i], ^"transform", goal, 0.45).set_trans(Tween.TRANS_SINE)
