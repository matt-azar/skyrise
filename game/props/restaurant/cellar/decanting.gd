class_name RestCellarDecanting
extends Prop
## Pouring an old bottle off its sediment. The neck lies in front of a candle, so that the
## dark can be seen coming. Tilt slowly, and stop in time.

const TOP := 0.92
const MOUTH := Vector3(0.06, 1.235, 0.04) ## The lip of the bottle, which it turns about.
const JUG := Vector3(0.085, TOP, 0.04)
const FLAME := Vector3(-0.03, 1.215, -0.1)
const LEVEL := deg_to_rad(80.0) ## From upright: the neck a little raised.
const FULL_TILT := deg_to_rad(72.0)
const GENTLE := deg_to_rad(16.0) ## A second. Quicker wakes the sediment.
const SPEED := 0.1 ## Of the bottle, each second, at a full pour.
const HINT := "[A] [D]  Another bottle      Mouse or [W] [S]  Tilt it, slowly      [Space] or click  Set it down      [Esc]  Leave"

var chosen := 0
var left := 1.0 ## In the bottle.
var tilt := 0.0
var stirred := 0.0 ## How awake the sediment is.
var silt := 0.0 ## How much of it got through.
var poured := 0.0

var _wanted := 0.0
var _finished := false
var _warned := false
var _station: PropStation
var _bottle: Node3D
var _jug: RestCellarGlass
var _stream: MeshInstance3D
var _stream_paint: StandardMaterial3D
var _in_neck: MeshInstance3D
var _neck_paint: StandardMaterial3D
var _motes: MultiMeshInstance3D
var _label: Label3D
var _pour: AudioStreamPlayer3D
var _flame: HauntedFlame
var _drawn := -1.0
var _clock := 0.0


func _ready() -> void:
	RestCellarThings.turned(self, [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.008), Vector2(0.014, 0.018), Vector2(0.01, 0.1), Vector2(0.018, 0.12), Vector2(0.018, 0.13), Vector2(0, 0.13)], "#b08a45 r0.34 m0.85", Vector3(FLAME.x, TOP, FLAME.z))
	RestCellarThings.turned(self, [Vector2(0, 0), Vector2(0.012, 0), Vector2(0.0115, 0.15), Vector2(0.008, 0.156), Vector2(0, 0.153)], RestCellarThings.WAX, Vector3(FLAME.x, TOP + 0.13, FLAME.z))
	_flame = HauntedFlame.add_to(self, FLAME + Vector3(0, -0.004, 0), 1.25, 0.55, 3.0)
	_bottle = pivot(MOUTH)
	var lie := pivot(Vector3(0, -RestCellarThings.TALL, 0), _bottle) # So that it turns about its lip.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.16, 0.26, 0.13, 0.42)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.06
	glass.render_priority = 2
	RestCellarThings.turned(lie, [Vector2(0, 0), Vector2(0.034, 0), Vector2(0.038, 0.008), Vector2(0.038, 0.19)], "#20331f r0.1")
	RestCellarThings.meshed(lie, Shapes.lathe(PackedVector2Array([Vector2(0.038, 0.19), Vector2(0.032, 0.215), Vector2(0.0165, 0.236), Vector2(0.0148, 0.285), Vector2(0.018, 0.287), Vector2(0.018, 0.297), Vector2(0.0125, 0.3)]), glass, 20))
	RestCellarThings.turned(lie, [Vector2(0.0384, 0.04), Vector2(0.0384, 0.15)], "#d9ceb0 r0.95")
	_label = words("", 0.017, Vector3(0, 0.095, 0.0392), Color("2a2018"), "script", lie)
	_label.rotation.z = PI / 2.0 # Reads along the bottle, as it lies.
	_label.width = 0.1 / _label.pixel_size
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_neck_paint = StandardMaterial3D.new()
	_neck_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_neck_paint.roughness = 0.1
	_neck_paint.emission_enabled = true
	_neck_paint.emission_energy_multiplier = 0.55 # The flame shines through.
	_in_neck = RestCellarThings.meshed(lie, Shapes.lathe(PackedVector2Array([Vector2(0, 0.195), Vector2(0.034, 0.196), Vector2(0.029, 0.216), Vector2(0.014, 0.238), Vector2(0.0125, 0.292), Vector2(0, 0.293)]), _neck_paint, 16))
	_motes = MultiMeshInstance3D.new()
	_motes.multimesh = MultiMesh.new()
	_motes.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var speck := Shapes.sphere(Vector3(0.005, 0.011, 0.005), null, 6)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.01, 0.01, 0.8)
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.render_priority = 3
	_motes.material_override = dark
	_motes.multimesh.mesh = speck
	_motes.multimesh.instance_count = 60
	_motes.multimesh.visible_instance_count = 0
	lie.add_child(_motes)
	_jug = RestCellarGlass.new("decanter")
	_jug.position = JUG
	add_child(_jug)
	RestCellarThings.meshed(self, Shapes.lathe(PackedVector2Array([Vector2(0.012, 0.0), Vector2(0.013, 0.035), Vector2(0.045, 0.065), Vector2(0.046, 0.068), Vector2(0.043, 0.067), Vector2(0.01, 0.036)]), Blocks.material("#c9c8c2 r0.22 m0.95"), 20), JUG + Vector3(0, 0.205, 0)) # A silver funnel.
	_stream_paint = StandardMaterial3D.new()
	_stream_paint.roughness = 0.1
	_stream_paint.emission_enabled = true
	_stream_paint.emission_energy_multiplier = 0.25
	var fall := CylinderMesh.new()
	fall.top_radius = 0.0035
	fall.bottom_radius = 0.0025
	fall.height = 1.0
	fall.radial_segments = 8
	fall.material = _stream_paint
	_stream = part(fall, Vector3.ZERO)
	_stream.visible = false
	_pour = loop("loop_pour", MOUTH, -18.0, 8.0)
	_station = station("Decant an old bottle", HINT, Vector3(0.5, 0.5, 0.4), Vector3(0, 1.18, 0), Vector3(0.0, 1.36, 0.66), Vector3(-0.015, 1.15, 0.0))
	_station.field_of_view = 50.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_press)
	set_process(false)
	_reset()


func facts() -> Dictionary:
	return RestCellarThings.data().vintages[chosen]


func _begin() -> void:
	set_process(true)
	_reset()
	Captions.say(self, "%s. %s" % [facts().name, facts().about], 5.0)


func _end() -> void:
	set_process(false)
	_pour.stop()
	_reset()


func _reset() -> void:
	left = 1.0
	tilt = 0.0
	_wanted = 0.0
	stirred = 0.0
	silt = 0.0
	poured = 0.0
	_finished = false
	_warned = false
	_drawn = -1.0
	_label.text = String(facts().name).get_slice(",", 0)
	var color := Color(String(facts().color))
	_neck_paint.albedo_color = Color(color, 0.8)
	_neck_paint.emission = color.lightened(0.25)
	_stream_paint.albedo_color = color
	_stream_paint.emission = color
	_show()


func _press(event: InputEvent) -> void:
	if _finished:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		_wanted = clampf(_wanted + motion.relative.y * 0.0016, 0.0, FULL_TILT)
		return
	if event.is_echo():
		return
	if event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		if poured < 0.01:
			chosen = posmod(chosen + (1 if event.is_action_pressed(&"right") else -1), (RestCellarThings.data().vintages as Array).size())
			sound("hotel_clink", MOUTH, -16.0, 0.8)
			_begin()
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		if poured < 0.15:
			Captions.say(self, "Hardly any wine has been poured yet. Tilt the bottle.")
		else:
			finish()


## How far it must lean before anything runs. An emptier bottle leans further.
func needed() -> float:
	return deg_to_rad(4.0) + pow(1.0 - left, 1.25) * deg_to_rad(58.0)


## The sediment in the neck, from none to all of it.
func cloud() -> float:
	return clampf(smoothstep(0.2, 0.05, left) + stirred, 0.0, 1.0)


func _process(delta: float) -> void:
	if _finished:
		return
	_clock += delta
	_wanted = clampf(_wanted + _station.stick().y * delta * deg_to_rad(5.5), 0.0, FULL_TILT)
	var before := tilt
	tilt = lerpf(tilt, _wanted, 1.0 - exp(-9.0 * delta))
	var haste := absf(tilt - before) / maxf(delta, 0.001)
	stirred = clampf(stirred + maxf(haste - GENTLE, 0.0) * delta * 0.9 - delta * 0.05, 0.0, 1.0)
	var push := (tilt - needed()) / deg_to_rad(9.0) # Over 1, it gulps.
	var flow := clampf(push, 0.0, 1.0)
	stirred = clampf(stirred + maxf(push - 1.3, 0.0) * delta * 0.8, 0.0, 1.0)
	if flow > 0.0:
		var run := minf(flow * SPEED * delta, left)
		left -= run
		poured += run
		silt += run * cloud()
	if not _warned and cloud() > 0.25 and flow > 0.0:
		_warned = true
		Captions.say(self, "The sediment has reached the neck. Stop soon." if left < 0.3 else "The bottle moved too fast and stirred up the sediment.")
	_flow(flow)
	_show()
	if left <= 0.005:
		finish()


func _flow(flow: float) -> void:
	_stream.visible = flow > 0.0
	if flow > 0.0:
		var top := MOUTH.y - 0.012
		var bottom := JUG.y + 0.24
		_stream.position = Vector3(MOUTH.x + 0.016, (top + bottom) / 2.0, MOUTH.z)
		_stream.scale = Vector3(0.5 + flow, top - bottom, 0.5 + flow)
	if (flow > 0.0) != _pour.playing:
		if flow > 0.0:
			_pour.play()
		else:
			_pour.stop()


func _show() -> void:
	_bottle.rotation.z = -(LEVEL + tilt)
	if absf(poured - _drawn) > 0.012: # A new shape each time, so not every frame.
		_drawn = poured
		_jug.fill(poured * 0.8, Color(String(facts().color)).lerp(Color("4a3426"), clampf(silt * 4.0, 0.0, 0.6)))
	var amount := cloud()
	_in_neck.visible = left > 0.02
	_motes.multimesh.visible_instance_count = int(amount * 60.0)
	for i: int in _motes.multimesh.visible_instance_count:
		var along := fposmod(i * 0.618 + _clock * 0.12 * (1.0 if _stream.visible else 0.15), 1.0)
		var wide := lerpf(0.022, 0.009, clampf(along * 2.2, 0.0, 1.0))
		var round_ := i * 2.4 + sin(_clock * 0.7 + i)
		_motes.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, sin(i * 1.7) * 0.5), Vector3(cos(round_) * wide, 0.2 + along * 0.09, absf(sin(round_)) * wide)))


## From 0 to 1: how much came out, and how clear.
func quality() -> float:
	return clampf(poured / 0.8, 0.0, 1.0) * clampf(1.0 - silt * 9.0, 0.0, 1.0)


## Sets the bottle down and hands over the decanter.
func finish() -> void:
	if _finished:
		return
	_finished = true
	_flow(0.0)
	var good := quality()
	var told := {"id": facts().id, "name": facts().name}
	var home := Personne.of(self)
	if home != null:
		home.memory["wine"] = told.duplicate()
		home.tell(&"wine", told.duplicate())
	fact("restaurant_decanted")
	sound("hotel_clink", JUG, -10.0, 0.7)
	create_tween().tween_property(_bottle, ^"rotation:z", -LEVEL + 0.1, 0.8).set_trans(Tween.TRANS_SINE)
	RestCellarLucien.say(self, "decant_clear" if good > 0.6 else "decant_cloudy")
	var held := RestCellarDecanter.held(facts(), minf(poured * 0.8, 0.8), silt)
	var player := _station.player
	await get_tree().create_timer(0.9, false).timeout
	if player != null and _station.player == player:
		_station.leave()
	Hands.of(player).take(held)
