class_name LabTalksPolygraph
extends Prop
## Four pens on moving paper: breath, heart, hand, and one that nobody has explained.
## The interview pokes it. With nobody in the chair, the last pen follows whoever
## walks about.

const GROUP := &"lab_talks_polygraph"
const SAMPLES := 240
const RATE := 20.0
const PAPER := Vector2(0.3, 0.29)
const TOP := 0.112
const PENS := -0.112 # Where the points touch, along z.
const ARM := 0.07
const NEAR := 5.0

var on := true
var gain := 1
## True while somebody sits in the interview chair.
var attached := false
## The newest value of each pen, from -1 to 1.
var values := PackedFloat32Array([0, 0, 0, 0])

var _image: Image
var _traces: ImageTexture
var _paper: ShaderMaterial
var _count := 0
var _until := 0.0
var _clock := 0.0
var _nerves := 0.0 # What the answers have stirred up. It fades.
var _hunch := 0.0 # The last pen's own business.
var _arms: Array[Node3D] = []
var _scratch: AudioStreamPlayer3D
var _light: MeshInstance3D
var _switch: Node3D
var _knob: Node3D
var _power: Interactable
var _last_look := Vector2.ZERO


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_image = Image.create_empty(SAMPLES, 4, false, Image.FORMAT_RF)
	for i: int in SAMPLES: # There was paper in it already, with somebody calm on it.
		_write()
	_traces = ImageTexture.create_from_image(_image)
	_paper = ShaderMaterial.new()
	_paper.shader = load("res://game/props/secret_lab/talks_chart.gdshader") as Shader
	_paper.set_shader_parameter(&"traces", _traces)
	_paper.set_shader_parameter(&"paper", PAPER)
	_paper.set_shader_parameter(&"head", float(_count))
	var sheet := PlaneMesh.new()
	sheet.size = PAPER
	sheet.material = _paper
	part(sheet, Vector3(0, TOP + 0.002, PENS + PAPER.y / 2.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 4:
		var arm := pivot(Vector3((i - 1.5) * PAPER.x / 4.0, TOP + 0.014, PENS - ARM))
		part(LabTalksKit.join([[LabTalksKit.pipe(0.018, 0.02, LabTalksKit.ALUMINUM), Vector3(0, -0.004, 0)],
			[LabTalksKit.box(Vector3(0.0035, 0.003, ARM - 0.004), "#c8a860 r0.3 m0.8" if i < 3 else "#a81f6b r0.5"), Vector3(0, 0.004, ARM / 2.0)],
			[LabTalksKit.lathe([[0, -0.012], [0.003, -0.004], [0.004, 0.008], [0, 0.009]], LabTalksKit.DARK, 8), Vector3(0, 0, ARM)]]), Vector3.ZERO, arm)
		_arms.append(arm)
	var labels: Array = []
	for i: int in 4:
		labels.append([LabTalksKit.printed(["breath", "heart", "hand", "other"][i], 0.014), LabTalksKit.at((i - 1.5) * PAPER.x / 4.0, TOP + 0.0305, PENS - ARM - 0.006, Vector3(-0.5, 0, 0))])
	labels.append([LabTalksKit.printed("polygraph", 0.021), Vector3(-0.05, 0.03, 0.2015)])
	labels.append([LabTalksKit.printed("power", 0.013), LabTalksKit.at(0.198, TOP + 0.0015, 0.125, Vector3(-PI / 2.0, 0, 0))])
	labels.append([LabTalksKit.printed("gain", 0.013), LabTalksKit.at(0.198, TOP + 0.0015, 0.04, Vector3(-PI / 2.0, 0, 0))])
	labels.append([LabTalksKit.printed("mark", 0.013), LabTalksKit.at(0.198, TOP + 0.0015, -0.045, Vector3(-PI / 2.0, 0, 0))])
	part(LabTalksKit.join(labels), Vector3.ZERO).visibility_range_end = 9.0
	_light = part(LabTalksKit.ball(Vector3.ONE * 0.012, "#ffb347 g2", 8), Vector3(0.198, TOP + 0.004, 0.145))
	_switch = pivot(Vector3(0.198, TOP, 0.1))
	var lever := part(LabTalksKit.lever(), Vector3.ZERO, _switch)
	lever.rotation.x = -PI / 2.0
	_knob = pivot(Vector3(0.198, TOP, 0.012))
	part(LabTalksKit.knob(0.026), Vector3.ZERO, _knob).rotation.x = -PI / 2.0
	var stud := part(LabTalksKit.pipe(0.018, 0.012, "#a03028 r0.4", 12), Vector3(0.198, TOP + 0.006, -0.075))
	_power = handle("", Vector3(0.07, 0.05, 0.075), Vector3(0.2, TOP + 0.02, 0.115), func(_player: Player) -> void:
		sound("lab_talks_switch", _switch.position, -10.0)
		_run(not on))
	handle("Turn the gain", Vector3(0.07, 0.05, 0.075), Vector3(0.2, TOP + 0.02, 0.025), func(_player: Player) -> void:
		gain = (gain + 1) % 3
		sound("lab_talks_stopwatch", _knob.position, -14.0, 0.8)
		Captions.say(self, ["The pens calm down.", "The pens take an interest.", "The pens hear everything."][gain], 1.6)
		_turn_knob())
	handle("Mark the chart", Vector3(0.07, 0.05, 0.075), Vector3(0.2, TOP + 0.02, -0.065), func(_player: Player) -> void:
		create_tween().tween_property(stud, "position:y", TOP + 0.006, 0.12).from(TOP + 0.001)
		mark())
	_scratch = loop("loop_lab_talks_pens", Vector3(0, TOP, 0), -14.0, 7.0)
	_turn_knob()
	_run(on)


func capture() -> Variant:
	return {"on": on, "gain": gain}


func restore(state: Variant) -> void:
	gain = int(state.get("gain", 1))
	_turn_knob()
	_run(bool(state.get("on", true)))


## A jolt, from 0 to 1, as when somebody has said something.
func poke(strength: float) -> void:
	_nerves = minf(_nerves + strength, 1.4)
	if on and strength > 0.5 and _count > SAMPLES:
		sound("lab_talks_pen_jump", Vector3(0, TOP, PENS), -14.0, randf_range(0.9, 1.1))


## The last pen moves before anything has happened.
func hunch(strength := 1.0) -> void:
	_hunch = strength


func mark() -> void:
	if not on:
		return
	sound("lab_talks_pen_jump", Vector3(0, TOP, PENS), -10.0)
	for side: float in [0.95, -0.95, 0.0]:
		for i: int in 4:
			values[i] = side
		_store()


func _turn_knob() -> void:
	_knob.rotation.y = 0.9 - gain * 0.9


func _run(now: bool) -> void:
	on = now
	_power.prompt = "Stop the pens" if on else "Start the pens"
	_light.visible = on
	_switch.rotation.x = -0.4 if on else 0.4
	if not on:
		_scratch.stop()


func _process(delta: float) -> void:
	var who := LabTalksKit.player(self)
	if not on or who == null or who.global_position.distance_to(global_position) > NEAR:
		if _scratch.playing:
			_scratch.stop()
		return
	if not _scratch.playing:
		_scratch.play()
	_clock += delta
	_until += delta
	var look := Vector2(who.yaw, who.pitch)
	var turned := absf(angle_difference(look.x, _last_look.x)) + absf(look.y - _last_look.y)
	_last_look = look
	if attached:
		_nerves = minf(_nerves + turned * 0.35, 1.4)
	else:
		_hunch = maxf(_hunch, clampf(who.velocity.length() * 0.22, 0.0, 0.9))
	_nerves = move_toward(_nerves, 0.0, delta * 0.32)
	_hunch = move_toward(_hunch, 0.0, delta * 0.9)
	while _until > 1.0 / RATE:
		_until -= 1.0 / RATE
		_write()
		_store_texture()
	_paper.set_shader_parameter(&"head", _count - 2.0 + _until * RATE)
	for i: int in 4:
		_arms[i].rotation.y = asin(clampf(values[i] * PAPER.x / 8.0 / ARM, -0.9, 0.9))


func _write() -> void:
	var t := _count / RATE
	var loud: float = [0.45, 0.8, 1.25][gain]
	var live := 1.0 if attached else 0.06
	var beat := fmod(t * (1.15 + _nerves * 0.7), 1.0)
	values[0] = sin(t * (1.7 + _nerves * 1.6)) * (0.42 + _nerves * 0.25) * live
	values[1] = (exp(-pow((beat - 0.2) * 22.0, 2.0)) * 0.8 - exp(-pow((beat - 0.32) * 18.0, 2.0)) * 0.3) * live
	values[2] = ((_nerves - 0.3) * 0.9 + sin(t * 0.43) * 0.12) * live + randf_range(-0.05, 0.05) * _nerves
	values[3] = sin(t * 9.0) * _hunch * 0.9 + randf_range(-0.02, 0.02)
	for i: int in 4:
		values[i] = clampf(values[i] * loud, -0.94, 0.94)
	_store()


func _store() -> void:
	_count += 1
	for i: int in 4:
		_image.set_pixel(_count % SAMPLES, i, Color(values[i], 0, 0))


func _store_texture() -> void:
	_traces.update(_image)
