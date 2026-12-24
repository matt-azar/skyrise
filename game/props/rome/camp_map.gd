class_name RomeCampMap
extends Prop
## The argument over marching to Philippi, on the map. "There is a tide in the affairs of
## men": the painted sea comes in and goes out, and the ship has to leave at the flood.

const SIZE := Vector2(1.44, 0.98)
const TOP := 0.804
const TENT := "rome_camp_tent/"
const START := "[1] [2]  Give your opinion      [Esc]  Leave the map"
const SAIL := "[Space]  Put to sea, at the flood      [Esc]  Leave the map"
const PERIOD := 5.6
const FLOOD := 0.84 # The tide that carries a ship over.
## Places on the map, from its top left corner.
const SARDIS := Vector2(0.795, 0.749)
const ABYDOS := Vector2(0.585, 0.365)
const NEAPOLIS := Vector2(0.322, 0.178)
const PHILIPPI := Vector2(0.300, 0.140)

## "ask", "talk", "tide", "sailing" or "done".
var stage := "ask"
var tide := 0.0
var marched := false
var aground := 0

var _station: PropStation
var _water: ShaderMaterial
var _legions: Array[Node3D] = []
var _ship: Node3D
var _voices: Dictionary[bool, Voice] = {}
var _clock := 0.0
var _run := 0

signal went_on


func _ready() -> void:
	_water = ShaderMaterial.new()
	_water.shader = load("res://game/props/rome/camp_map.gdshader") as Shader
	_water.set_shader_parameter(&"chart", load("res://art/textures/rome_camp/map.webp"))
	_water.set_shader_parameter(&"deep", load("res://art/textures/rome_camp/sea.png"))
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	sheet.material = _water
	var paper := part(sheet, Vector3(0, TOP, 0))
	paper.rotation.x = -PI / 2.0
	for i: int in 4: # Brutus's legions, and Cassius's
		var legion := pivot(Vector3.ZERO)
		rounded(Vector3(0.04, 0.022, 0.026), 0.004, Vector3(0, 0.011, 0), "#7a1a1c r0.6", legion)
		tube([Vector3(0.012, 0.02, 0), Vector3(0.012, 0.06, 0)], 0.0015, RomeCampKit.WOOD, legion)
		box(Vector3(0.022, 0.014, 0.002), Vector3(0.001, 0.051, 0), "#b8923f r0.5", legion)
		_legions.append(legion)
	for i: int in 3: # The other army
		var enemy := pivot(_on_map(Vector2(0.17 + i * 0.03, 0.26 + 0.022 * (i % 2))))
		enemy.rotation.y = 0.3 * i
		rounded(Vector3(0.04, 0.022, 0.026), 0.004, Vector3(0, 0.011, 0), "#1f2630 r0.6", enemy)
	_ship = pivot(Vector3.ZERO)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.034, 0.018), Vector2(-0.022, 0), Vector2(0.022, 0), Vector2(0.04, 0.022), Vector2(0.024, 0.014), Vector2(-0.024, 0.013)]), 0.017, Blocks.material(RomeCampKit.WOOD)), Vector3.ZERO, _ship)
	tube([Vector3(0, 0.01, 0), Vector3(0, 0.062, 0)], 0.0015, RomeCampKit.DARKWOOD, _ship)
	box(Vector3(0.034, 0.03, 0.0015), Vector3(0, 0.043, 0.002), "#8d7c5e r1", _ship)
	_voices[true] = Voice.add_to(self, Vector3(-0.5, 1.5, 0.6))
	_voices[false] = Voice.add_to(self, Vector3(0.7, 1.5, -0.4))
	_station = station("Argue over the map", START, Vector3(1.5, 0.3, 1.0), Vector3(0, 0.9, 0), Vector3(0, 1.62, 0.62), Vector3(0, TOP, -0.03))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_stop)
	set_process(false)
	remember()
	_lay_out(marched)


func _on_map(at: Vector2) -> Vector3:
	return Vector3((at.x - 0.5) * SIZE.x, TOP + 0.002, (at.y - 0.5) * SIZE.y)


func _lay_out(there: bool) -> void:
	for i: int in _legions.size():
		_legions[i].position = _on_map((PHILIPPI + Vector2(0.03, 0.03) if there else SARDIS + Vector2(-0.055, 0.03)) + Vector2(0.034 * (i % 2), 0.036 * (i / 2)))
		_legions[i].rotation.y = 0.15 * sin(i * 3.1)
	_ship.position = _on_map(NEAPOLIS + Vector2(0.02, 0.02) if there else ABYDOS)
	_ship.rotation = Vector3(0, PI - 0.55, 0)


func _begin() -> void:
	_run += 1
	stage = "ask"
	aground = 0
	_lay_out(false)
	_station.say_hint(START)
	Captions.offer(self, ["Lie still, and let them come to us.", "March to Philippi, and meet them there."])


func _stop() -> void:
	_run += 1
	set_process(false)
	Captions.hush(self)
	for voice: Voice in _voices.values():
		if voice.is_speaking():
			voice.quiet()
	_station.hint = START
	_set_tide(0.0)
	_lay_out(marched)
	went_on.emit()


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if stage == "ask" and picked in [0, 1]:
		_argue(picked == 0)
	elif RomeCampKit.fire(event):
		if stage == "tide":
			_put_to_sea()
		else:
			went_on.emit()


func _process(delta: float) -> void:
	if stage == "tide":
		_clock += delta
		_set_tide(0.5 - 0.5 * cos(_clock * TAU / PERIOD))
	_ship.position.y = TOP + 0.002 + tide * 0.008 + sin(_clock * 2.0) * 0.001


func _set_tide(to: float) -> void:
	tide = to
	_water.set_shader_parameter(&"tide", to)


func _argue(stay: bool) -> void:
	var mine := _run
	stage = "talk"
	Captions.offer(self, [])
	_station.say_hint("[Space]  Go on      [Esc]  Leave the map")
	var said: Array = [["better", false], ["reasons", true]] if stay else [["ripe", true], ["better", false], ["reasons", true]]
	for one: Array in said:
		await _speak(one[0], one[1])
		if mine != _run:
			return
	_clock = 0.0
	stage = "tide"
	set_process(true)
	_voices[true].speak(TENT + "tide")
	_station.say_hint(SAIL)


func _speak(id: String, brutus: bool) -> void:
	var mine := _run
	var voice := _voices[brutus]
	var skipped := [false]
	var skip := func() -> void: skipped[0] = true
	went_on.connect(skip)
	voice.speak(TENT + id)
	while mine == _run and voice.is_speaking() and not skipped[0]:
		await get_tree().process_frame
	went_on.disconnect(skip)
	if mine == _run and voice.is_speaking():
		voice.quiet()


func _put_to_sea() -> void:
	var mine := _run
	var good := tide > FLOOD - 0.12 * aground # The sea gets kinder.
	stage = "sailing"
	sound("rome_camp_drop", _ship.position, -10.0)
	var from := _on_map(ABYDOS)
	var bend := _on_map(Vector2(0.47, 0.32))
	var to := _on_map(NEAPOLIS + Vector2(0.02, 0.02))
	var part_way := 1.0 if good else 0.3
	var sail := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	sail.tween_method(func(done: float) -> void:
		var at := from.lerp(bend, done).lerp(bend.lerp(to, done), done)
		_ship.position = Vector3(at.x, _ship.position.y, at.z), 0.0, part_way, 3.4 if good else 1.5)
	if good:
		sail.parallel().tween_method(_set_tide, tide, 1.0, 1.0)
	else:
		sail.parallel().tween_method(_set_tide, tide, 0.12, 1.4)
		sail.tween_property(_ship, ^"rotation:x", 0.55, 0.4)
	await sail.finished
	if mine != _run:
		return
	if not good:
		aground += 1
		_voices[true].speak(TENT + "omitted")
		await get_tree().create_timer(1.6, false).timeout
		if mine != _run:
			return
		_ship.rotation.x = 0.0
		_ship.position = from
		_clock = PERIOD * 0.05
		stage = "tide"
		_station.say_hint(SAIL)
		return
	for i: int in _legions.size(): # They go by road, and have the harder time of it.
		var there := _on_map(PHILIPPI + Vector2(0.03, 0.03) + Vector2(0.034 * (i % 2), 0.036 * (i / 2)))
		var march := create_tween().set_trans(Tween.TRANS_SINE)
		march.tween_interval(i * 0.12)
		march.tween_property(_legions[i], ^"position", _on_map(ABYDOS + Vector2(0.03 * (i % 2), 0.03 * (i / 2))), 0.9)
		march.tween_property(_legions[i], ^"position", there, 1.0)
	sound("rome_camp_drum", Vector3(0, 1, 0), -10.0)
	marched = true
	stage = "done"
	await _speak("go_on", false)
	if mine != _run:
		return
	var rome := Rome.of(self)
	if rome != null:
		rome.memory["marched"] = true
		rome.tell(&"marched")
	Captions.say(self, "The army will march to Philippi." if aground == 0 else "The army will march to Philippi. The ship ran aground on the way.")
	_station.say_hint("[Esc]  Leave the map")


func capture() -> Dictionary:
	return {"marched": marched}


func restore(state: Dictionary) -> void:
	marched = bool(state.get("marched", false))
	_lay_out(marched)
