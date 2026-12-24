class_name HospitalLabHeart
extends Prop
## The cardiogram: a leather chair and a pen machine of 1951. The trace is drawn as
## it happens. Fidgeting shakes it, breathing lifts it, and the machine takes
## liberties while nobody looks, or while somebody sits very still.
## The origin is under the chair, and the sitter faces +Z.

const RATE := 120.0 # Samples each second.
const RING := 2048
const SPEED := 0.045 # Meters of paper each second.
const RUN := 17.0
const PAPER := 0.1 # Meters across.
const EYE := Vector3(-0.02, 1.2, 0.02)
const MACHINE := Vector3(0.68, 0.8, 0.34)
const PEN_X := 0.13
const KEPT := 420 # Samples of a strip that is saved.
const ON_WALL := 3
const NOTHING := -9.0
## Each beat, as [where in the beat, how high, how wide].
const BEAT: Array[Vector3] = [Vector3(0.16, 0.1, 0.028), Vector3(0.262, -0.1, 0.012), Vector3(0.3, 0.98, 0.014), Vector3(0.336, -0.22, 0.014), Vector3(0.53, 0.24, 0.05)]
## The roofs of a city, each 0.13 seconds wide.
const ROOFS: Array[float] = [0.12, 0.3, 0.3, 0.22, 0.45, 0.45, 0.18, 0.36, 0.52, 0.52, 0.27, 0.27, 0.6, 0.16, 0.4, 0.33, 0.33, 0.5, 0.24, 0.14, 0.42, 0.42, 0.3, 0.55, 0.2]
const ROOF_SECONDS := 0.13
## Somebody walking along the line: [seconds, height].
const CAT: Array[Vector2] = [Vector2(0, 0), Vector2(0.12, 0.3), Vector2(0.2, 0.74), Vector2(0.3, 0.82), Vector2(0.32, 0.74), Vector2(0.28, 0.7), Vector2(0.4, 0.4), Vector2(0.6, 0.37), Vector2(0.95, 0.36), Vector2(1.1, 0.45), Vector2(1.14, 0.78), Vector2(1.22, 0.64), Vector2(1.34, 0.64), Vector2(1.42, 0.79), Vector2(1.47, 0.52), Vector2(1.55, 0.44), Vector2(1.5, 0.36), Vector2(1.62, 0.3), Vector2(1.66, 0.0)]

enum Step { READY, RUNNING, DONE }

var step := Step.READY
var seconds := 0.0
var fidget := 0.0
var breath := 0.0
var still := 0.0
var saw_city := false
var saw_cat := false
var fidgeted := 0.0
var look := Vector2.ZERO
## The strips on the wall, newest first, each {"trace": [...], "at": "4:12"}.
var strips: Array = []

var _station: PropStation
var _machine: Node3D
var _pen: Node3D
var _strip: ShaderMaterial
var _strip_node: MeshInstance3D
var _samples := PackedFloat32Array()
var _image: Image
var _texture: ImageTexture
var _head := 0
var _phase := 0.0
var _city := 0.0
var _cat := -1.0
var _roofs := 0.0
var _value := 0.0
var _noise := FastNoiseLite.new()
var _cuffs: Array[Node3D] = []
var _reel: Node3D
var _scratch: AudioStreamPlayer3D
var _eye_lamp: MeshInstance3D
var _wall: Array[MeshInstance3D] = []
var _wall_words: Array[Label3D] = []
var _notice: Node3D
var _long := 0.7


func _ready() -> void:
	remember()
	_noise.frequency = 0.05
	_make_machine()
	_make_cuffs()
	_make_wall()
	_station = station("Sit down for a cardiogram", "", Vector3(0.62, 1.0, 0.7), Vector3(0, 0.62, 0), EYE, MACHINE + Vector3(0.0, 0.05, -0.02))
	_station.field_of_view = 42.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	Hospital.listen_to(_machine, "loop_hospital_lab_heart", "It is keeping time with somebody.")
	set_process(false)
	_clear()
	_show_wall()


func capture() -> Dictionary:
	return {"strips": strips}


func restore(state: Dictionary) -> void:
	strips = (state.get("strips", []) as Array).duplicate(true)
	_show_wall()


func start() -> void:
	if step != Step.READY:
		return
	_clear()
	step = Step.RUNNING
	sound("switch", MACHINE, -10.0)
	_scratch.play()
	_say_hint()


## Tears the strip off, puts it on the wall and writes the chart.
func tear() -> void:
	if step != Step.DONE:
		return
	sound("copier_feed", MACHINE, -18.0, 1.6)
	sound("greenhouse_snip", MACHINE, -10.0, 0.8)
	var trace: Array = []
	var from := maxi(_head - int(shown()), 0)
	for i: int in KEPT:
		var value := _samples[posmod(from + int(i * shown() / KEPT), RING)]
		# The tallest of its neighbors, or thin peaks would be lost.
		for near: int in int(shown() / KEPT):
			var other := _samples[posmod(from + int(i * shown() / KEPT) + near, RING)]
			if absf(other) > absf(value) and other > NOTHING + 1.0:
				value = other
		trace.append(roundi(value * 100.0))
	var hospital := Hospital.of(self)
	strips.push_front({"trace": trace, "at": hospital.clock_time() if hospital != null else "4:00"})
	strips.resize(mini(strips.size(), ON_WALL))
	if hospital != null:
		hospital.record("heart", findings())
	Captions.say(self, findings() + ".", 5.0)
	step = Step.READY
	_clear()
	_show_wall()
	_say_hint()


## What the chart says about this strip.
func findings() -> String:
	if saw_city and saw_cat:
		return "Regular. A skyline, and one cat crossing it"
	if saw_city:
		return "Regular. Held still, it is a skyline"
	if saw_cat:
		return "Regular, apart from one cat"
	if fidgeted > 4.0:
		return "Regular, underneath the fidgeting"
	return "Regular, and in no hurry"


## How many samples fit on the strip.
func shown() -> float:
	return _long / SPEED * RATE


## Lets some time pass while the paper runs.
func advance(delta: float) -> void:
	var away := look.length() > 0.42
	fidget = move_toward(fidget, 0.0, delta * 0.8)
	fidgeted += fidget * delta
	still = 0.0 if fidget > 0.08 or breath > 0.05 or away else still + delta
	if away and _cat < 0.0 and fidget < 0.5 and not saw_cat:
		_cat = 0.0
	_city = move_toward(_city, 1.0 if still > 4.0 else 0.0, delta * 1.6)
	saw_city = saw_city or _city > 0.95
	var count := int(seconds * RATE)
	seconds += delta
	for i: int in int(seconds * RATE) - count:
		_put(_next_value(1.0 / RATE))
	if seconds >= RUN:
		step = Step.DONE
		_scratch.stop()
		sound("click", MACHINE, -10.0, 0.8)
		_say_hint()


func _next_value(delta: float) -> float:
	var rate := 64.0 + 16.0 * breath + 26.0 * minf(fidget, 1.0)
	var was := _phase
	_phase += delta * rate / 60.0
	var here := fposmod(_phase, 1.0)
	if fposmod(was, 1.0) < 0.3 and here >= 0.3:
		sound("hospital_lab_beat", MACHINE, -16.0)
	var beat := 0.0
	for wave: Vector3 in BEAT:
		beat += wave.y * exp(-pow((here - wave.x) / wave.z, 2.0) / 2.0)
	var value := beat
	if _city > 0.0:
		_roofs += delta
		var roof := ROOFS[int(_roofs / ROOF_SECONDS) % ROOFS.size()]
		var mast := 0.95 if absf(here - 0.3) < 0.006 else (0.7 if absf(here - 0.3) < 0.035 else 0.0)
		value = lerpf(value, maxf(roof, mast), _city)
	if _cat >= 0.0:
		_cat += delta
		saw_cat = true
		value = _cat_at(_cat)
		if _cat > CAT[-1].x:
			_cat = -1.0
	value += 0.2 * breath + 0.5 * fidget * _noise.get_noise_1d(seconds * 900.0 + _phase * 400.0) + 0.02 * _noise.get_noise_1d(_phase * 90.0)
	return clampf(value * 0.62 - 0.22, -0.46, 0.46)


func _cat_at(at: float) -> float:
	var best := 0.0
	for i: int in CAT.size() - 1:
		if at >= minf(CAT[i].x, CAT[i + 1].x) and at < maxf(CAT[i].x, CAT[i + 1].x):
			best = maxf(best, lerpf(CAT[i].y, CAT[i + 1].y, inverse_lerp(CAT[i].x, CAT[i + 1].x, at)))
	return best


func _put(value: float) -> void:
	_value = value
	_head += 1
	_samples[_head % RING] = value


func _clear() -> void:
	step = Step.READY
	seconds = 0.0
	fidgeted = 0.0
	still = 0.0
	saw_city = false
	saw_cat = false
	_city = 0.0
	_cat = -1.0
	_samples.resize(RING)
	_samples.fill(NOTHING)
	_head = 0
	_value = 0.0
	_show_strip()


func _begin() -> void:
	look = Vector2.ZERO
	set_process(true)
	sound("hospital_lab_cuff", Vector3(0, 0.7, 0.2), -8.0)
	for side: int in 2:
		var to := 0.0
		create_tween().set_trans(Tween.TRANS_BACK).tween_property(_cuffs[side], "rotation:z", to, 0.5)
	(_eye_lamp.mesh.surface_get_material(0) as StandardMaterial3D).emission_energy_multiplier = 2.4
	_say_hint()


func _end() -> void:
	set_process(false)
	_scratch.stop()
	if step != Step.READY:
		_clear()
	for side: int in 2:
		create_tween().tween_property(_cuffs[side], "rotation:z", (0.9 if side == 0 else -0.9), 0.4)
	(_eye_lamp.mesh.surface_get_material(0) as StandardMaterial3D).emission_energy_multiplier = 0.15
	_say_hint()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var moved := (event as InputEventMouseMotion).screen_relative * Settings.mouse_sensitivity
		look = (look + Vector2(moved.x, moved.y) * 0.0012).limit_length(0.95)
		fidget = minf(fidget + moved.length() * 0.004, 1.4)
	elif event.is_action_pressed(&"interact"):
		if step == Step.READY:
			start()
		elif step == Step.DONE:
			tear()
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right") or event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		fidget = minf(fidget + 0.8, 1.4)
		if step == Step.RUNNING:
			sound("creak", Vector3(0, 0.5, 0), -20.0, 1.3)


func _process(delta: float) -> void:
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if stick.length() > 0.05:
		look = (look + stick * delta).limit_length(0.95)
		fidget = minf(fidget + delta, 1.4)
	var home := Transform3D(Basis.looking_at(MACHINE + Vector3(0, 0.05, -0.02) - EYE), EYE + Vector3(0, 0.012 * breath, 0))
	home.basis = Basis(Vector3.UP, -look.x) * home.basis * Basis(Vector3.RIGHT, -look.y)
	_station.aim(global_transform * home)
	var holding := _station.is_held() and not Input.is_action_pressed(&"interact")
	breath = move_toward(breath, 1.0 if holding else 0.0, delta * 0.9)
	if step == Step.RUNNING:
		advance(delta)
		_show_strip()


func _show_strip() -> void:
	_image.set_data(RING, 1, false, Image.FORMAT_RF, _samples.to_byte_array())
	_texture.update(_image)
	_strip.set_shader_parameter(&"head", float(_head))
	_strip.set_shader_parameter(&"ran", _head / RATE * SPEED)
	_pen.position.z = -_value * PAPER
	_reel.rotation.z = _head / RATE * SPEED / 0.02


func _say_hint() -> void:
	match step:
		Step.READY:
			_station.say_hint("[E]  Start the paper      [Esc]  Take the cuffs off")
		Step.RUNNING:
			_station.say_hint("[Space]  Breathe in      [Mouse]  Look around      Or keep quite still")
		Step.DONE:
			_station.say_hint("[E]  Tear off the strip")


func _make_machine() -> void:
	var cart := pivot(Vector3(MACHINE.x, 0, MACHINE.z))
	cart.rotation.y = atan2(EYE.x - MACHINE.x, EYE.z - MACHINE.z)
	_machine = pivot(Vector3(0, MACHINE.y, 0), cart)
	var still_parts: Array[Array] = [
		# The cart
		[Blocks.rounded_mesh(Vector3(0.66, 0.02, 0.42), 0.008, HospitalLab.ENAMEL), Vector3(0, 0.79, 0)],
		[Blocks.rounded_mesh(Vector3(0.62, 0.014, 0.38), 0.006, HospitalLab.ENAMEL), Vector3(0, 0.26, 0)],
		# The machine, with a sloping front for its dials
		[Blocks.rounded_mesh(Vector3(0.56, 0.1, 0.24), 0.02, HospitalLab.ENAMEL), Vector3(0, 0.852, -0.05)],
		[Blocks.rounded_mesh(Vector3(0.56, 0.055, 0.1), 0.014, HospitalLab.ENAMEL), Vector3(0, 0.829, 0.1)],
		[Blocks.rounded_mesh(Vector3(0.43, 0.004, 0.128), 0.0015, HospitalLab.STEEL), Vector3(-0.065, 0.9035, -0.05)],
		[Blocks.rounded_mesh(Vector3(0.02, 0.016, 0.13), 0.006, HospitalLab.STEEL), Vector3(-0.282, 0.899, -0.05)],
		[Blocks.rounded_mesh(Vector3(0.09, 0.05, 0.2), 0.016, HospitalLab.COBALT), Vector3(0.222, 0.924, -0.05)],
	]
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.18, 0.18]:
			still_parts.append([Blocks.cylinder_mesh(Vector3(0.02, 0.76, 0.02), HospitalLab.STEEL), Vector3(x, 0.42, z)])
			still_parts.append([Shapes.sphere(Vector3(0.026, 0.06, 0.06), Blocks.material(HospitalLab.BLACK), 12), Vector3(x, 0.03, z)])
	for i: int in 3:
		still_parts.append([Blocks.cylinder_mesh(Vector3(0.03, 0.016, 0.03), HospitalLab.BLACK), HospitalLab.turned(Vector3(-0.2 + i * 0.075, 0.83, 0.156), Vector3(90, 0, 0))])
		still_parts.append([Blocks.box_mesh(Vector3(0.003, 0.012, 0.002), HospitalLab.ENAMEL), HospitalLab.turned(Vector3(-0.2 + i * 0.075 + 0.004, 0.835, 0.165), Vector3(0, 0, -30.0 * i))])
	still_parts.append([Blocks.cylinder_mesh(Vector3(0.056, 0.008, 0.056), HospitalLab.STEEL), HospitalLab.turned(Vector3(0.18, 0.831, 0.152), Vector3(90, 0, 0))])
	still_parts.append([Blocks.cylinder_mesh(Vector3(0.048, 0.008, 0.048), "#f4ecd4 r0.5 g0.25"), HospitalLab.turned(Vector3(0.18, 0.831, 0.1535), Vector3(90, 0, 0))])
	still_parts.append([Blocks.box_mesh(Vector3(0.002, 0.02, 0.001), "#8a1f18"), HospitalLab.turned(Vector3(0.176, 0.835, 0.159), Vector3(0, 0, 25))])
	part(HospitalLab.joined(still_parts), Vector3.ZERO, cart)
	words("CARDIOGRAPH NO. 3", 0.013, Vector3(0.03, 0.831, 0.1512), Color("17307f"), "sign", cart).pixel_size = 0.00017
	_eye_lamp = ball(0.008, Vector3(0.105, 0.835, 0.152), "#ffb050 r0.3 g0.151", cart)
	_eye_lamp.mesh = _eye_lamp.mesh.duplicate() as Mesh
	_eye_lamp.mesh.surface_set_material(0, _eye_lamp.mesh.surface_get_material(0).duplicate() as Material)
	# The paper leaves the pen, crosses the plate and falls over the end into a wire basket.
	var path := PackedVector3Array()
	path.append(Vector3(PEN_X + 0.05, 0.1078, -0.05))
	path.append(Vector3(PEN_X, 0.1078, -0.05))
	for i: int in 9:
		path.append(Vector3(lerpf(PEN_X, -0.28, (i + 1) / 9.0), 0.1078, -0.05))
	for i: int in 6:
		var turn := (i + 1) / 6.0 * PI / 2.0
		path.append(Vector3(-0.28 - 0.02 * sin(turn), 0.0878 + 0.02 * cos(turn), -0.05))
	for i: int in 10:
		path.append(Vector3(-0.3 - 0.05 * sin(i / 9.0 * PI) - 0.02 * i / 9.0, 0.0878 - 0.028 * (i + 1), -0.05))
	path.remove_at(0)
	_long = 0.0
	for i: int in range(1, path.size()):
		_long += path[i].distance_to(path[i - 1])
	_strip = HospitalLab.shader("strip")
	_image = Image.create(RING, 1, false, Image.FORMAT_RF)
	_texture = ImageTexture.create_from_image(_image)
	_strip.set_shader_parameter(&"samples", _texture)
	_strip.set_shader_parameter(&"count", float(RING))
	_strip.set_shader_parameter(&"shown", shown())
	_strip.set_shader_parameter(&"long", _long)
	_strip.set_shader_parameter(&"wide", PAPER)
	_strip_node = part(HospitalLab.ribbon(path, Vector3(0, 0, PAPER), _strip), Vector3.ZERO, _machine)
	# The roll it comes from, the pen and its arm.
	_reel = pivot(Vector3(PEN_X + 0.045, 0.118, -0.05), _machine)
	var roll := cylinder(0.018, PAPER * 0.98, Vector3.ZERO, HospitalLab.PAPER, _reel)
	roll.rotation.x = PI / 2.0
	_pen = pivot(Vector3(PEN_X, 0.1078, 0), _machine)
	var arm := pivot(Vector3(0, 0, -0.05), _pen)
	part(HospitalLab.joined([
		[Shapes.tube(PackedVector3Array([Vector3(0.09, 0.022, 0), Vector3(0.02, 0.018, 0), Vector3(0.002, 0.012, 0), Vector3(0, 0.0005, 0)]), 0.0014, Blocks.material(HospitalLab.BRASS), 6), Vector3.ZERO],
		[Blocks.cylinder_mesh(Vector3(0.007, 0.01, 0.007), "#1a2a80 r0.3"), Vector3(0.004, 0.014, 0)],
	]), Vector3.ZERO, arm)
	_scratch = loop("loop_hospital_lab_pen", Vector3(PEN_X, 0.1, 0), -14.0, 8.0, _machine)
	# A wire basket for the paper.
	var wires: Array[Array] = []
	for ring: int in 3:
		wires.append([Shapes.tube(PackedVector3Array([Vector3(-0.4, 0.29 + ring * 0.07, -0.13), Vector3(-0.31, 0.29 + ring * 0.07, -0.13), Vector3(-0.31, 0.29 + ring * 0.07, 0.03), Vector3(-0.4, 0.29 + ring * 0.07, 0.03), Vector3(-0.4, 0.29 + ring * 0.07, -0.13)]), 0.002, Blocks.material(HospitalLab.STEEL), 5), Vector3(0.06, 0.02, 0)])
	part(HospitalLab.joined(wires), Vector3.ZERO, cart)


func _make_cuffs() -> void:
	for side: int in 2:
		var way := 1.0 if side == 0 else -1.0
		var cuff := pivot(Vector3(way * 0.295, 0.668, 0.16))
		_cuffs.append(cuff)
		var strap: Array[Vector3] = []
		for i: int in 9:
			var turn := PI * i / 8.0
			strap.append(Vector3(cos(turn) * 0.044, sin(turn) * 0.05, 0))
		var pieces: Array[Array] = []
		for shift: float in [-0.018, -0.006, 0.006, 0.018]:
			pieces.append([Shapes.tube(PackedVector3Array(strap), 0.007, Blocks.material("#5a2a1c r0.6"), 6), Vector3(0, 0, shift)])
		pieces.append([Blocks.rounded_mesh(Vector3(0.034, 0.006, 0.05), 0.002, HospitalLab.STEEL), Vector3(0, 0.058, 0)])
		pieces.append([Blocks.cylinder_mesh(Vector3(0.012, 0.014, 0.012), HospitalLab.BRASS), Vector3(0, 0.066, 0)])
		part(HospitalLab.joined(pieces), Vector3.ZERO, cuff)
		cuff.rotation.z = way * 0.9
		var to := MACHINE + Vector3(-0.1 - side * 0.02, 0.0, -0.18 + side * 0.03)
		var start := cuff.position + Vector3(0, 0.05, 0)
		var wire: Array[Vector3] = []
		for i: int in 13:
			var along := i / 12.0
			wire.append(start.lerp(to, along) + Vector3(0, -0.22 * sin(along * PI) * (1.0 if side == 0 else 1.7), (0.25 if side == 1 else 0.0) * sin(along * PI)))
		tube(wire, 0.004, HospitalLab.BLACK)


func _make_wall() -> void:
	var back := pivot(Vector3(0.72, 1.62, -0.63))
	back.rotation.y = 0.0
	var parts: Array[Array] = [
		[Blocks.rounded_mesh(Vector3(0.8, 0.52, 0.018), 0.006, "hospital_birch"), Vector3(0, 0, 0)],
		[Blocks.box_mesh(Vector3(0.75, 0.47, 0.004), "#b48c5c r0.95"), Vector3(0, 0, 0.009)],
	]
	part(HospitalLab.joined(parts), Vector3.ZERO, back)
	words("HEARTS, LATELY", 0.03, Vector3(0, 0.2, 0.0125), Color("17307f"), "sign", back)
	for i: int in ON_WALL:
		var sheet := part(_wall_mesh(), Vector3(0, 0.105 - i * 0.135, 0.013 + 0.001 * i), back)
		sheet.rotation.z = [0.012, -0.018, 0.008][i]
		_wall.append(sheet)
		_wall_words.append(words("", 0.016, Vector3(0.3, -0.036, 0.002), HospitalLab.BLUE_INK, "hand", sheet))
		for end: float in [-0.33, 0.33]:
			ball(0.005, Vector3(end, 0.038, 0.004), "#a02018 r0.3", sheet)
	_notice = pivot(Vector3(0, 0.02, 0.013), back)
	box(Vector3(0.3, 0.1, 0.001), Vector3.ZERO, HospitalLab.PAPER, _notice)
	words("Nobody yet tonight.\nSit. It only listens.", 0.026, Vector3(0, 0, 0.002), HospitalLab.BLUE_INK, "hand", _notice)


func _wall_mesh() -> ArrayMesh:
	return HospitalLab.ribbon(PackedVector3Array([Vector3(0.345, 0, 0), Vector3(-0.345, 0, 0)]), Vector3(0, -0.1, 0), null)


func _show_wall() -> void:
	_notice.visible = strips.is_empty()
	for i: int in ON_WALL:
		_wall[i].visible = i < strips.size()
		if i >= strips.size():
			continue
		var trace: Array = strips[i].get("trace", [])
		var values := PackedFloat32Array()
		for value: Variant in trace:
			values.append(float(value) / 100.0)
		if values.is_empty():
			_wall[i].hide()
			continue
		var picture := Image.create_from_data(values.size(), 1, false, Image.FORMAT_RF, values.to_byte_array())
		var paper := HospitalLab.shader("strip")
		paper.set_shader_parameter(&"samples", ImageTexture.create_from_image(picture))
		paper.set_shader_parameter(&"count", float(values.size()))
		paper.set_shader_parameter(&"head", values.size() - 1.0)
		paper.set_shader_parameter(&"shown", float(values.size()))
		paper.set_shader_parameter(&"long", 0.69)
		paper.set_shader_parameter(&"wide", PAPER)
		_wall[i].material_override = paper
		_wall_words[i].text = String(strips[i].get("at", ""))
