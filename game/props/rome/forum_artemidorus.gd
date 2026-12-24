class_name RomeForumArtemidorus
extends Prop
## The stone where Artemidorus waited with his paper. Caesar comes by with his friends,
## who are only footsteps and shadows, and the player holds it out to him three times.
## He never takes it. He nearly does.

const PASSES := 2.55 # How far in front of the stone they walk.
const START := 6.4
const PACE := 0.95
const REACH_OUT := 1.5
const FOLLOWERS: Array[Vector2] = [Vector2(2.6, 0.2), Vector2(2.0, -0.35), Vector2(1.3, 0.3), Vector2(0, 0), Vector2(-1.2, -0.3), Vector2(-1.5, 0.35), Vector2(-2.1, 0.0), Vector2(-2.7, 0.4), Vector2(-3.2, -0.2)]
const REST := Vector3(-0.3, 1.2, 0.42)
const OUT := Vector3(-0.12, 1.4, 1.02)

## How often he has been offered it this time.
var offers := 0
var is_passing := false
## Where Caesar is, along the way he walks. He is in front at 0.
var caesar := START

var _station: PropStation
var _paper: Node3D
var _train: Node3D
var _ink: ShaderMaterial
var _steps: AudioStreamPlayer3D
var _mine: Voice
var _his: Voice
var _busy := false # Somebody is speaking.
var _out := 0.0
var _wait := 0.0


func _ready() -> void:
	_station = station("Stand where Artemidorus stood", "[Space]  Hold out the paper as Caesar passes      [Esc]  Step down", Vector3(0.8, 0.5, 0.7), Vector3(-0.1, 0.3, 0.05), Vector3(-0.1, 1.74, 0.0), Vector3(0.1, 0.95, 2.6))
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_offer())
	_paper = pivot(REST)
	_paper.rotation_degrees = Vector3(-58, 8, 4)
	var sheet := BowlingAssembly.new()
	sheet.box(Vector3(0.17, 0.23, 0.0012), Vector3(0, 0.12, 0), "#dccfa8 r0.9")
	for i: int in 9:
		sheet.box(Vector3(0.12 - (0.05 if i == 8 else 0.0), 0.0035, 0.0004), Vector3(-0.02 if i == 8 else 0.0, 0.205 - i * 0.02, -0.0009), "#3a2a20 r0.9")
	sheet.cylinder(0.012, 0.18, Vector3(0, 0.236, 0), "#cdbf96 r0.9", Vector3(0, 0, 90))
	part(sheet.build(), Vector3.ZERO, _paper)
	_paper.visible = false
	_train = pivot(Vector3.ZERO)
	_train.visible = false
	_ink = ShaderMaterial.new()
	_ink.shader = load("res://game/props/rome/forum_shadow.gdshader") as Shader
	_ink.set_shader_parameter(&"walking", 1.0)
	var card := PlaneMesh.new()
	card.size = Vector2(1.5, 2.3)
	card.center_offset = Vector3(0, 0, -1.15)
	card.material = _ink
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = card
	many.instance_count = FOLLOWERS.size()
	for i: int in FOLLOWERS.size():
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (1.12 if i == 3 else 1.0)), Vector3(FOLLOWERS[i].x, 0.014 + i * 0.0002, PASSES + FOLLOWERS[i].y)))
		many.set_instance_custom_data(i, Color(fposmod(0.31 + i * 0.618034, 1.0), 0, 0))
	var shadows := MultiMeshInstance3D.new()
	shadows.multimesh = many
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadows.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_train.add_child(shadows)
	_steps = loop("loop_rome_forum_steps", Vector3(0, 0.2, PASSES), 0.0, 16.0, _train)
	_mine = Voice.add_to(self, Vector3(0, 1.5, 0.3))
	_his = Voice.add_to(_train, Vector3(0, 1.6, PASSES), 1.0)
	_mine.said.connect(func(_line: String) -> void: _busy = false)
	_his.said.connect(func(_line: String) -> void: _busy = false)
	set_process(false)


func _begin() -> void:
	_paper.visible = true
	_paper.position = REST
	_speak(_mine, "stand")
	_wait = 2.4
	is_passing = false
	_start()
	set_process(true)


func _finish() -> void:
	set_process(false)
	is_passing = false
	_paper.visible = false
	_train.visible = false
	_steps.stop()
	_mine.stop()
	_mine.line = ""
	_his.stop()
	_his.line = ""


func _start() -> void:
	offers = 0
	caesar = START
	is_passing = true
	_train.visible = true
	_steps.play()


func _process(delta: float) -> void:
	_out = move_toward(_out, 0.0, delta * 0.55)
	_paper.position = _paper.position.lerp(REST.lerp(OUT, smoothstep(0.0, 0.4, _out)), 1.0 - exp(-9.0 * delta))
	if not is_passing:
		return
	_wait -= delta
	if _wait > 0.0:
		_steps.volume_db = -30.0
		return
	# He slows down to be polite, and stops once.
	var pace := PACE
	if offers > 0 and absf(caesar) < REACH_OUT + 0.5:
		pace = 0.0 if offers == 3 and _busy else 0.24
	caesar -= pace * delta
	_train.position.x = caesar
	_ink.set_shader_parameter(&"walking", clampf(pace / 0.5, 0.0, 1.0))
	_ink.set_shader_parameter(&"clock", _out)
	_ink.set_shader_parameter(&"strength", 0.8 * smoothstep(-11.0, -9.0, caesar) * smoothstep(START, START - 2.0, caesar))
	_steps.volume_db = linear_to_db(0.02 + clampf(pace, 0.0, 1.0) * 0.9)
	if caesar < -9.0:
		_gone()


func _offer() -> void:
	if not is_passing: # Caesar goes to the Capitol every day, if asked.
		_wait = 0.6
		_start()
		_station.say_hint("[Space]  Hold out the paper as Caesar passes      [Esc]  Step down")
		return
	if _busy or offers >= 3:
		return
	_out = 1.0
	sound("page", OUT, -10.0)
	if caesar > REACH_OUT:
		Captions.say(self, "Not yet. That's only Decius." if caesar < 4.2 else "Nobody is here to take it.", 2.0)
		return
	if caesar < -REACH_OUT - 0.4:
		Captions.say(self, "He's past.", 1.6)
		return
	offers += 1
	match offers:
		1:
			_speak(_mine, "hail")
		2:
			_speak(_mine, "mine_first")
			_reply("last")
		3:
			_speak(_mine, "delay")
			_reply("mad")


func _speak(voice: Voice, id: String) -> void:
	_busy = true
	voice.speak("rome_forum_crowd/" + id)


func _reply(id: String) -> void:
	await _mine.said
	if is_passing and _station.in_use():
		_speak(_his, id)


func _gone() -> void:
	is_passing = false
	_train.visible = false
	_steps.stop()
	Captions.say(self, ["He went by. The paper is still yours.", "He nodded, as one does to people with papers.", "He'll read it last. He won't reach the last.", "He looked at it. He has never done that before."][offers], 4.5)
	_station.say_hint("[Space]  Wait for him again      [Esc]  Step down")
	if offers > 0:
		Rome.play(self, "2.3")
		var rome := Rome.of(self)
		if rome != null:
			rome.memory["artemidorus_offers"] = maxi(int(rome.memory.get("artemidorus_offers", 0)), offers)
			rome.tell(&"paper_refused", {"offers": offers})
