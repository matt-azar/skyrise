class_name PoolTapeDeck
extends Prop
## A reel-to-reel recorder. It plays whatever tape is on it, at two speeds.
## Tapes come from PoolTapeShelf and are carried by hand.

const GROUP := &"pool_tape_decks"
const DRY := preload("res://game/props/aquarium/pool_dry.gdshader")
const HELD := "tape"
const FACE := Vector3(0, 1.06, 0.128)
const TILT := deg_to_rad(-9.0)

## Title, date, cover, the loop it plays, its pitch, and lines in
## data/voices/aquarium_pool.json.
const TAPES: Dictionary[String, Dictionary] = {
	"whale": {"title": "Humpback", "date": "June 9, 1962", "cover": "#2f5f66", "loop": "loop_aquarium_whale", "pitch": 0.8, "lines": ["whale_1", "whale_2", "whale_3"]},
	"tuesday": {"title": "An Ordinary Tuesday", "date": "April 3, 1973", "cover": "#a8823c", "loop": "loop_aquarium_ferry", "pitch": 1.0, "lines": ["tuesday_1", "tuesday_2", "tuesday_3"]},
	"nights": {"title": "The Building, Nights", "date": "Reel 88 of 90", "cover": "#3d4a5c", "loop": "loop_aquarium_lift", "pitch": 0.94, "lines": ["nights_1", "nights_2", "nights_3"]},
	"counting": {"title": "Counting", "date": "Every year", "cover": "#7a3a30", "loop": "loop_aquarium_counting", "pitch": 0.9, "lines": ["counting_1", "counting_2"]},
	"blank": {"title": "Blank", "date": "", "cover": "#cfc6ad", "loop": "loop_aquarium_piano", "pitch": 0.97, "lines": ["blank_1", "blank_2"]},
}

var tape := "nights"
var playing := false
var fast := false

var _reels: Array[Node3D] = []
var _speaker: AudioStreamPlayer3D
var _voice: Voice
var _button: Interactable
var _spool: Interactable
var _speed_switch: Interactable
var _keys: Array[Node3D] = []
var _knob: Node3D
var _needles: Array[Node3D] = []
var _strip: MeshInstance3D
var _label: Label3D
var _turn := 0.0
var _next_line := 0
var _wait := 0.0


static func carried_tape(from: Node) -> String:
	var held := Hands.carried(from)
	return String(held.id).get_slice(":", 1) if held != null and String(held.id).begins_with(HELD + ":") else ""


## A tape in its box, to carry.
static func box_of(id: String) -> Held:
	var facts := TAPES[id]
	var held := Held.new(StringName(HELD + ":" + id), "Tape, \"%s\"" % facts.title, Vector3(0.185, 0.02, 0.185))
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.15, -0.2, -0.42))
	var case := MeshInstance3D.new()
	case.mesh = Blocks.rounded_mesh(Vector3(0.185, 0.018, 0.185), 0.003, String(facts.cover) + " r0.75")
	case.position.y = 0.009
	held.add_child(case)
	var page := cover(id)
	page.rotation.x = -PI / 2.0
	page.position.y = 0.0185
	held.add_child(page)
	return held


## The label on the front of a box, facing +z.
static func cover(id: String) -> Node3D:
	var facts := TAPES[id]
	var root := Node3D.new()
	var card := MeshInstance3D.new()
	card.mesh = Blocks.box_mesh(Vector3(0.15, 0.062, 0.0008), "#e9e1c8 r0.9")
	card.position = Vector3(0, 0.035, 0)
	root.add_child(card)
	for line: Array in [[facts.title, 0.019, 0.044, "hand"], [facts.date, 0.0125, 0.017, "typed"]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font_size = 64
		label.pixel_size = float(line[1]) / 64.0
		label.outline_size = 0
		label.modulate = Color("2b3550")
		label.font = Lettering.font(line[3])
		label.position = Vector3(0, line[2], 0.001)
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		root.add_child(label)
	return root


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var face := pivot(FACE)
	face.rotation.x = TILT
	var steel := ShaderMaterial.new()
	steel.shader = DRY
	steel.set_shader_parameter(&"rough", 0.35)
	steel.set_shader_parameter(&"metal", 0.35)
	for side: float in [-1.0, 1.0]:
		var reel := PoolModels.add(face, "reel", steel, Vector3(side * 0.128, 0.13, 0.008))
		_reels.append(reel)
	# The tape's way past the heads.
	var path := PackedVector3Array([Vector3(-0.205, 0.075, 0.016), Vector3(-0.16, -0.02, 0.016), Vector3(-0.11, -0.055, 0.016), Vector3(0.11, -0.055, 0.016), Vector3(0.16, -0.02, 0.016), Vector3(0.205, 0.075, 0.016)])
	_strip = part(Shapes.tube(path, 0.0016, Blocks.material("#24150e r0.35"), 4), Vector3.ZERO, face)
	for i: int in 2:
		var gauge := pivot(Vector3(-0.17 + i * 0.12, -0.185, 0.0115), face)
		box(Vector3(0.09, 0.05, 0.002), Vector3(0, 0.0, 0), "#f0dfae r0.6 g0.35", gauge)
		var needle := pivot(Vector3(0, -0.02, 0.0015), gauge)
		box(Vector3(0.0016, 0.036, 0.0008), Vector3(0, 0.018, 0), "#7a1208 r0.5", needle)
		_needles.append(needle)
	for i: int in 4:
		var key := pivot(Vector3(-0.075 + i * 0.05, -0.272, 0.016), face)
		rounded(Vector3(0.043, 0.032, 0.026), 0.005, Vector3.ZERO, ["#d8d2c0 r0.35", "#d8d2c0 r0.35", "#8c2a20 r0.35", "#d8d2c0 r0.35"][i], key)
		_keys.append(key)
	_knob = pivot(Vector3(0.17, -0.185, 0.008), face)
	var dial := lathe([Vector2(0.026, 0), Vector2(0.024, 0.017), Vector2(0.02, 0.022), Vector2(0, 0.022)], Vector3.ZERO, "#17191b r0.35", _knob)
	dial.rotation.x = PI / 2.0
	box(Vector3(0.003, 0.02, 0.002), Vector3(0, 0.012, 0.022), "#e9e1c8 r0.5", _knob)
	words("3 3/4        7 1/2", 0.013, Vector3(0.17, -0.145, 0.0078), Color("2a2c2c"), "sign", face)
	_label = words("", 0.019, Vector3(0, -0.108, 0.0078), Color("2a2c2c"), "typed", face)
	_button = handle("Play the tape", Vector3(0.26, 0.09, 0.09), Vector3(0, -0.272, 0.02), func(_player: Player) -> void: _run(not playing), face)
	_speed_switch = handle("Change the speed", Vector3(0.1, 0.1, 0.06), Vector3(0.17, -0.185, 0.02), func(_player: Player) -> void:
		fast = not fast
		_knob.rotation.z = -0.6 if fast else 0.6
		sound("click", FACE, -14.0, 0.8), face)
	_spool = handle("Take the tape", Vector3(0.52, 0.28, 0.06), Vector3(0, 0.13, 0.02), _swap, face)
	_knob.rotation.z = 0.6
	_speaker = loop("loop_aquarium_lift", Vector3(0, 0.45, 0.25), -8.0, 11.0)
	_voice = Voice.add_to(self, Vector3(0, 0.5, 0.25))
	_voice.earshot = 7.0
	put_on(tape)


## Which tape is on. Empty for none.
func put_on(id: String) -> void:
	_run(false)
	tape = id if TAPES.has(id) else ""
	_next_line = 0
	for reel: Node3D in _reels:
		reel.visible = not tape.is_empty()
	_strip.visible = not tape.is_empty()
	_button.enabled = not tape.is_empty()
	_label.text = String(TAPES[tape].title).to_upper() if not tape.is_empty() else ""
	if not tape.is_empty():
		_speaker.stream = Sounds.stream(TAPES[tape].loop)
	if is_inside_tree():
		get_tree().call_group(PoolTapeShelf.GROUP, &"refresh")


func _swap(player: Player) -> void:
	var coming := carried_tape(self)
	var going := tape
	if coming.is_empty() and going.is_empty():
		return
	sound("aquarium_tape", FACE, -10.0, 1.2)
	if not coming.is_empty():
		Hands.of(player).discard()
	put_on(coming)
	if not going.is_empty():
		Hands.of(player).take(box_of(going))
	if is_inside_tree():
		get_tree().call_group(PoolTapeShelf.GROUP, &"refresh")


func _run(now: bool) -> void:
	if now == playing:
		return
	playing = now
	_button.prompt = "Stop the tape" if now else "Play the tape"
	_keys[1].position.z = 0.009 if now else 0.016
	sound("aquarium_tape", FACE, -8.0)
	if now:
		_speaker.play()
		_wait = 1.6
		fact("tape_" + tape)
	else:
		_speaker.stop()
		_voice.quiet()
		_next_line = 0


func _process(delta: float) -> void:
	var carrying := carried_tape(self)
	if tape.is_empty():
		_spool.prompt = "Put on \"%s\"" % TAPES[carrying].title if not carrying.is_empty() else "No tape"
	else:
		_spool.prompt = "Put on \"%s\"" % TAPES[carrying].title if not carrying.is_empty() else "Take the tape"
	var pace := (2.0 if fast else 1.0) if playing else 0.0
	_turn = lerpf(_turn, pace, 1.0 - exp(-3.0 * delta))
	if _turn < 0.01 and not playing:
		return
	_reels[0].rotation.z += delta * _turn * 1.5
	_reels[1].rotation.z += delta * _turn * 1.9
	_speaker.pitch_scale = maxf(float(TAPES[tape].pitch) * _turn * (1.0 + 0.004 * sin(Time.get_ticks_msec() * 0.004)), 0.05) if not tape.is_empty() else 1.0
	var time := Time.get_ticks_msec() * 0.001
	for i: int in 2:
		var swing := 0.55 - 0.6 * absf(sin(time * (2.1 + i * 0.4)) * sin(time * 0.77 + i)) if playing else 0.75
		_needles[i].rotation.z = lerpf(_needles[i].rotation.z, swing, 1.0 - exp(-9.0 * delta))
	if playing and not _voice.is_speaking():
		_wait -= delta
		var lines: Array = TAPES[tape].lines
		if _wait <= 0.0 and _next_line < lines.size():
			_voice.speak("aquarium_pool/" + String(lines[_next_line]))
			_next_line += 1
			_wait = 6.5


func capture() -> Variant:
	return {"tape": tape, "fast": fast}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	fast = bool(saved.get("fast", false))
	_knob.rotation.z = -0.6 if fast else 0.6
	put_on(String(saved.get("tape", "nights")))
