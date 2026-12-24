class_name LullBoothConsole
extends Prop
## The mixing desk: a knob for each part of the band, a meter, a microphone that is heard on
## the stage, and headphones that hear what the stage does. What the knobs do goes on the
## record while one is being cut.

signal changed(part: StringName, volume_db: float)

const GROUP := &"lull_booth_console"
const TILT := deg_to_rad(20.0)
const PANEL := Vector3(0, 0.842, -0.005)
const GAP := 0.178
const FLAT := 7.0 # Where a knob leaves the part as loud as it is.
const NAMES: Dictionary[StringName, String] = {&"piano": "PIANO", &"bass": "BASS", &"drums": "DRUMS", &"guitar": "GUITAR", &"trumpet": "TRUMPET", &"tenor": "TENOR", &"clarinet": "CLARINET", &"trombone": "TROMBONE"}
## How far each part pushes the needle.
const WEIGHT: Dictionary[StringName, float] = {&"piano": 0.8, &"bass": 0.9, &"drums": 1.1, &"guitar": 0.5, &"trumpet": 1.2, &"tenor": 1.0, &"clarinet": 0.8, &"trombone": 1.0}
const ASKS: Array[String] = ["“From the top, please.”", "“That’s the one. Thank you, everybody.”", "“Is everyone there?”", "“Could the drums be a little quieter?”"]
const HOT := 0.8
const CORD := 2.4 # How far the headphones reach.

var values: Array[float] = []
var chosen := 0
var listening := false
## Seconds the needle has spent in the red since the last cut began.
var hot := 0.0
var needle := 0.0

var _band: LullBand
var _knobs: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _was_lit: Array[bool] = []
var _dial: Node3D
var _face: MeshInstance3D
var _station: PropStation
var _set: Interactable
var _phones: Node3D
var _ears: AudioListener3D
var _asking := false
var _pulse := 0.0
var _clicks := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	for part_: StringName in LullBand.PARTS:
		values.append(FLAT)
	_build_panel()
	_build_meter()
	_build_phones()
	_station = station("Sit in the engineer’s chair", "", Vector3(1.5, 0.12, 0.34), PANEL + Vector3(0, 0.03, 0), Vector3(0, 1.42, 0.62), Vector3(0, 0.96, -0.24))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_describe)
	_station.finished.connect(_stop_asking)
	handle("Talk to the stage", Vector3(0.14, 0.34, 0.2), Vector3(-0.85, 0.93, 0.13), func(player: Player) -> void:
		_station.use(player)
		_ask())
	for i: int in 4:
		LullBoothDrawer.add(self, str(i + 1), Vector3(-0.72 if i < 2 else 0.72, 0.5 if i % 2 == 0 else 0.2, 0.192), Vector3(0.37, 0.28, 0.4), "#222b47 r0.72 m0.15",
				["cables", "sandwich", "papers", "spools"][i], ["Cable. Every studio is mostly cable.", "Half a sandwich, still fresh. The note says “Hatch’s.” The handwriting is not Hatch’s.", "Timings, to the second, of eleven takes of one tune.", "Wire, for the machine under the window."][i])
	_turn_all()
	FloorManager.when_complete(_connect)


static func near(node: Node) -> LullBoothConsole:
	return node.get_tree().get_first_node_in_group(GROUP) as LullBoothConsole


## The volume a knob's place stands for.
static func decibels(value: float) -> float:
	if value <= 0.05:
		return -80.0
	return (value - FLAT) * (2.0 if value > FLAT else 4.0)


## Every knob as it stands: [[second, part, volume in decibels], ...].
func mix_at(second: float) -> Array:
	var made := []
	for i: int in LullBand.PARTS.size():
		if not is_equal_approx(values[i], FLAT):
			made.append([second, String(LullBand.PARTS[i]), decibels(values[i])])
	return made


## Turns one knob, as W and S do.
func turn_knob(which: int, to: float) -> void:
	to = clampf(to, 0.0, 10.0)
	if is_equal_approx(values[which], to):
		return
	values[which] = to
	_knobs[which].rotation.y = _angle(to)
	var part_ := LullBand.PARTS[which]
	if _band != null:
		_band.set_level(part_, decibels(to))
	changed.emit(part_, decibels(to))


func flatten() -> void:
	for i: int in values.size():
		turn_knob(i, FLAT)


func capture() -> Variant:
	return {"values": values, "chosen": chosen}


func restore(state: Variant) -> void:
	var saved: Array = (state as Dictionary).get("values", [])
	for i: int in mini(saved.size(), values.size()):
		values[i] = clampf(float(saved[i]), 0.0, 10.0)
	chosen = clampi(int((state as Dictionary).get("chosen", 0)), 0, values.size() - 1)
	_turn_all()


func _connect() -> void:
	_band = LullBand.of(self)
	if _band == null:
		return
	_band.beat.connect(func(number: int) -> void: _pulse = 1.0 if number % 2 == 0 else 0.86)
	for i: int in values.size():
		if not is_equal_approx(values[i], FLAT):
			_band.set_level(LullBand.PARTS[i], decibels(values[i]))


func _angle(value: float) -> float:
	return deg_to_rad(lerpf(140.0, -140.0, value / 10.0))


func _turn_all() -> void:
	for i: int in values.size():
		_knobs[i].rotation.y = _angle(values[i])


func _build_panel() -> void:
	var panel := pivot(PANEL)
	panel.rotation.x = TILT
	var face := StandardMaterial3D.new()
	face.albedo_texture = load("res://art/textures/jazz_booth/panel.png")
	face.roughness = 0.6
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.48, 0.37)
	sheet.orientation = PlaneMesh.FACE_Y
	sheet.material = face
	part(sheet, Vector3(0, 0.0005, 0), panel)
	for i: int in LullBand.PARTS.size():
		var at := Vector3((i - 3.5) * GAP, 0, 0.03)
		var knob := pivot(at, panel)
		lathe([Vector2(0.056, 0), Vector2(0.056, 0.006), Vector2(0.046, 0.01), Vector2(0.041, 0.034), Vector2(0.037, 0.038), Vector2(0, 0.039)], Vector3.ZERO, "#17130f r0.24", knob)
		for j: int in 10: # Grips round the edge.
			var turn := TAU * j / 10.0
			box(Vector3(0.008, 0.022, 0.006), Vector3(sin(turn) * 0.044, 0.02, cos(turn) * 0.044), "#17130f r0.24", knob).rotation.y = turn
		box(Vector3(0.0045, 0.002, 0.036), Vector3(0, 0.0395, -0.02), "#efe6cc r0.5", knob)
		box(Vector3(0.0045, 0.004, 0.012), Vector3(0, 0.0075, -0.05), "#efe6cc r0.5", knob)
		_merge(knob)
		_knobs.append(knob)
		var bulb := ball(0.0085, at + Vector3(0, 0.005, -0.118), "#3a2417 r0.3", panel)
		_lamps.append(bulb)
		_was_lit.append(false)


## A knob is a dozen small parts, and there are eight of them.
func _merge(node: Node3D) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for child: Node in node.get_children():
		var still := child as MeshInstance3D
		var material := still.mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := Shapes.arrays_of(still.mesh)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null:
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		tools[material].append_from(LooseMesh.of(arrays), 0, still.transform)
		node.remove_child(still)
		still.free()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	part(merged, Vector3.ZERO, node)


func _build_meter() -> void:
	var glow := StandardMaterial3D.new()
	glow.albedo_texture = load("res://art/textures/jazz_booth/meter.png")
	glow.emission_enabled = true
	glow.emission_texture = glow.albedo_texture
	glow.emission_energy_multiplier = 0.75
	glow.roughness = 0.4
	var quad := QuadMesh.new()
	quad.size = Vector2(0.38, 0.19)
	quad.material = glow
	_face = part(quad, Vector3(0, 1.03, -0.1985))
	_dial = pivot(Vector3(0, 0.952, -0.196))
	box(Vector3(0.0028, 0.142, 0.0012), Vector3(0, 0.071, 0), "#1c1410 r0.5", _dial)
	lathe([Vector2(0.02, 0), Vector2(0.018, 0.005), Vector2(0, 0.006)], Vector3(0, 0.95, -0.198), "#17130f r0.24").rotation.x = PI / 2.0
	_swing(0.0)


func _build_phones() -> void:
	_phones = pivot(Vector3(0.86, 0.77, -0.02))
	var band: Array[Vector3] = []
	for i: int in 13:
		var turn := PI * i / 12.0
		band.append(Vector3(cos(turn) * 0.078, sin(turn) * 0.088, 0.0))
	for z: float in [-0.012, 0.012]:
		tube(band, 0.0028, "#c9c8c4 r0.25 m1", _phones).position.z = z
	for side: float in [-1.0, 1.0]:
		var cup := lathe([Vector2(0.034, 0), Vector2(0.036, 0.008), Vector2(0.028, 0.022), Vector2(0, 0.024)], Vector3(side * 0.082, 0, 0), "#17130f r0.24", _phones)
		cup.rotation.z = -side * PI / 2.0
		var pad := lathe([Vector2(0.036, 0), Vector2(0.038, 0.008), Vector2(0.02, 0.012), Vector2(0, 0.008)], Vector3(side * 0.082, 0, 0), "#8a4330 r0.7", _phones)
		pad.rotation.z = side * PI / 2.0
	tube([Vector3(0.09, -0.02, 0), Vector3(0.09, -0.034, 0.06), Vector3(0.04, -0.034, 0.15), Vector3(-0.03, -0.034, 0.17)], 0.003, "#1a1714 r0.8", _phones)
	_set = handle("", Vector3(0.2, 0.17, 0.12), Vector3(0.86, 0.82, -0.02), func(player: Player) -> void: wear(not listening, player))
	wear(false)


## Puts the headphones on or off. With them on, the ears are at the stage's microphone.
func wear(now: bool, player: Player = null) -> void:
	if now == listening and player == null and not _set.prompt.is_empty():
		return
	listening = now
	_phones.visible = not now
	_set.prompt = "Hang up the headphones" if now else "Put on the headphones"
	if player == null:
		return
	sound("jazz_booth_phones", _phones.position, -10.0)
	if now:
		if _ears == null:
			_ears = AudioListener3D.new()
			_ears.position = Vector3(0, 1.9, -3.4)
			add_child(_ears)
		_ears.make_current()
		Captions.say(self, "The stage, as if you stood on it." if _band != null and _band.playing else "The stage. Eight chairs being quiet, each in its own way.")
	else:
		_ears.clear_current()


func _on_pressed(event: InputEvent) -> void:
	if _asking:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < ASKS.size():
			_say(picked)
		elif event.is_action_pressed(&"extra"):
			_stop_asking()
		return
	if event.is_action_pressed(&"right"):
		_choose(chosen + 1)
	elif event.is_action_pressed(&"left"):
		_choose(chosen - 1)
	elif event.is_action_pressed(&"extra"):
		_ask()
	elif event.is_action_pressed(&"fire"):
		sound("jazz_booth_knob", PANEL, -10.0)
		turn_knob(chosen, FLAT if values[chosen] < 0.5 else 0.0)
		_describe()
	elif Captions.picked(event) >= 0 and Captions.picked(event) < values.size():
		_choose(Captions.picked(event))


func _choose(which: int) -> void:
	chosen = posmod(which, values.size())
	sound("click", PANEL, -22.0, 1.4)
	_describe()


func _describe() -> void:
	_station.say_hint("%s   [A] [D]  Next knob   [W] [S]  Turn it   [Space]  %s   [Q]  Talk to the stage" % [
			NAMES[LullBand.PARTS[chosen]], "Bring it back" if values[chosen] < 0.5 else "Shut it off"])


# --- Talking to the stage

func _ask() -> void:
	_asking = true
	sound("jazz_booth_talkback", Vector3(-0.85, 1.0, 0.13), -8.0)
	Captions.offer(self, ASKS)
	_station.say_hint("[1] to [4]  Say it   [Q]  Say nothing")


func _stop_asking() -> void:
	if _asking:
		_asking = false
		if is_inside_tree() and not is_queued_for_deletion():
			Captions.offer(self, [])
	if _station.in_use():
		_describe()


func _say(which: int) -> void:
	_stop_asking()
	var busy := _band != null and _band.playing
	match which:
		0:
			if _band != null:
				var lathe_ := LullBoothLathe.near(self)
				_band.count_in(_band.tune if not _band.tune.is_empty() else (lathe_.tune() if lathe_ != null else _band.tunes()[0]))
				Captions.say(self, "(A stick clicks. They were waiting to be asked.)")
		1:
			if busy:
				_band.stop()
			Captions.say(self, "(Eight chairs creak.)" if busy else "(They weren’t playing. They seem pleased all the same.)")
		2:
			if busy:
				Captions.say(self, "(They are, and they are busy.)")
			else:
				sound("jazz_booth_reply_all", Vector3(0, 1.4, -3.4), -4.0)
				Captions.say(self, "(Seven notes come back, one after another. Then, late, a trumpet.)", 5.0)
		3:
			sound("jazz_booth_reply_drums", Vector3(0, 1.4, -3.4), -4.0)
			Captions.say(self, "(A cymbal, very gently, says no.)")
	fact("jazz_booth_talkback")


# --- The needle

func _process(delta: float) -> void:
	if _station.in_use():
		_ride(delta)
	if listening:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player == null or player.global_position.distance_to(global_position) > CORD:
			wear(false, player)
	var on := _band != null and _band.playing
	if not on and needle < 0.002:
		return
	_pulse = move_toward(_pulse, 0.55, delta * 1.5)
	var goal := loudness() * _pulse if on else 0.0
	# A meter rises faster than it falls.
	needle = lerpf(needle, goal, 1.0 - exp(-(22.0 if goal > needle else 7.0) * delta))
	if needle > HOT and on:
		hot += delta
	_swing(needle)
	for i: int in values.size():
		var lit := on and part_level(i) * _pulse > 0.36
		if lit != _was_lit[i]:
			_was_lit[i] = lit
			_lamps[i].set_surface_override_material(0, Blocks.material("#ffb050 r0.3 g2.6" if lit else "#3a2417 r0.3"))


## How loud a part is on the desk, from 0 to about 1.6. Flat is near 0.6.
func part_level(which: int) -> float:
	return db_to_linear(decibels(values[which])) * WEIGHT[LullBand.PARTS[which]] * 0.62


## The whole band, from 0 to 1 across the meter.
func loudness() -> float:
	var power := 0.0
	for i: int in values.size():
		power += pow(part_level(i), 2.0)
	return clampf(sqrt(power) / 2.55, 0.0, 1.0)


func _swing(to: float) -> void:
	_dial.rotation.z = deg_to_rad(lerpf(48.0, -48.0, clampf(to + sin(Time.get_ticks_msec() * 0.021) * 0.012 * minf(to * 4.0, 1.0), 0.0, 1.0)))


func _ride(delta: float) -> void:
	var stick := _station.stick()
	if absf(stick.y) < 0.2 or _asking:
		return
	var before := values[chosen]
	turn_knob(chosen, before - stick.y * delta * 4.5)
	_clicks += absf(values[chosen] - before)
	if _clicks > 0.5:
		_clicks = 0.0
		sound("jazz_booth_knob", PANEL, -20.0, randf_range(0.95, 1.05))
		_describe()
