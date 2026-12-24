class_name HospitalLabCabbage
extends Prop
## Red cabbage water over a burner. Lemon turns it pink, washing soda turns it green,
## and the two together foam and cancel out. Seven tubes want a color each.
## The origin is on the bench top.

const NAMES: Array[String] = ["red", "pink", "violet", "blue", "teal", "green", "yellow"]
const COLORS: Array[Color] = [Color("d0142c"), Color("d8488c"), Color("7a3aa8"), Color("2c50c0"), Color("148a94"), Color("38a03c"), Color("d8c428")]
## Lemon, cabbage water and soda. The middle one starts a flask.
const BOTTLES: Array[Vector3] = [Vector3(-0.29, 0, 0.1), Vector3(-0.42, 0, 0.02), Vector3(-0.2, 0, 0.17)]
const FLASK := Vector3(0, 0.178, 0)
const SIZE := 1.25 # Of the flask, against the usual.
const RACK := Vector3(0.34, 0, 0.04)
const FULL := 9
const TUNE: Array[float] = [1.0, 1.122, 1.26, 1.335, 1.498, 1.682, 1.888]

## From -3, sharp with lemon, to 3, slippery with soda.
var balance := 0
## Splashes in the flask. 0 is empty.
var filled := 0
var burning := false
var rack: Array[bool] = [false, false, false, false, false, false, false]
var finished := false

var _station: PropStation
var _look: ShaderMaterial
var _bottles: Array[Node3D] = []
var _tubes: Array[MeshInstance3D] = []
var _flame: Node3D
var _flame_look: ShaderMaterial
var _heat := 0.0
var _foam := 0.0
var _color := COLORS[2]
var _level := 0.0
var _busy := false
var _roar: AudioStreamPlayer3D
var _bubbling: AudioStreamPlayer3D
var _steam: MeshInstance3D
var _steam_look: ShaderMaterial
var _flask: Node3D
var _boiled := 0.0


func _ready() -> void:
	remember()
	_make_burner()
	_make_bottles()
	_make_rack()
	_station = station("Mix cabbage water", "", Vector3(1.0, 0.3, 0.3), Vector3(-0.02, 0.15, 0.1), Vector3(-0.03, 0.4, 0.74), Vector3(-0.03, 0.155, 0))
	_station.field_of_view = 47.0
	_station.began.connect(_say_hint)
	_station.pressed.connect(_on_pressed)
	Hospital.listen_to(_flask, "loop_hospital_lab_boil", "Small, busy, and pleased with itself.")
	set_process(false)
	_show(true)


func capture() -> Dictionary:
	return {"balance": balance, "filled": filled, "burning": burning, "rack": rack, "finished": finished}


func restore(state: Dictionary) -> void:
	balance = clampi(int(state.get("balance", 0)), -3, 3)
	filled = clampi(int(state.get("filled", 0)), 0, FULL)
	var saved: Array = state.get("rack", [])
	for i: int in mini(saved.size(), rack.size()):
		rack[i] = bool(saved[i])
	finished = bool(state.get("finished", false))
	_light(bool(state.get("burning", false)), true)
	_show(true)


## Which of the seven colors is in the flask.
func shade() -> int:
	return balance + 3


## Pours a little of a bottle: 0 lemon, 1 cabbage water, 2 soda.
func pour(which: int) -> void:
	if _busy:
		return
	if filled == 0 and which != 1:
		Captions.say(self, "Cabbage water first. It does the talking.", 3.0)
		return
	if filled >= FULL:
		Captions.say(self, "Full. Fill a tube, boil some off, or pour it away.", 3.0)
		return
	_busy = true
	var bottle := _bottles[which]
	var home := BOTTLES[which]
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(bottle, "position", FLASK + Vector3(-0.115, 0.2, 0), 0.3)
	tween.parallel().tween_property(bottle, "rotation:z", -1.45, 0.34)
	await tween.finished
	sound("greenhouse_tea_pour", FLASK, -12.0, 1.3)
	filled += 3 if which == 1 and filled == 0 else 1
	filled = mini(filled, FULL)
	if which == 1:
		balance -= signi(balance)
	else:
		var was := balance
		balance = clampi(balance + (-1 if which == 0 else 1), -3, 3)
		if (was < 0 and which == 2) or (was > 0 and which == 0):
			_foam = 1.0
			sound("fizz", FLASK, -10.0, 1.1)
	set_process(true)
	await get_tree().create_timer(0.35, false).timeout
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(bottle, "position", home, 0.28)
	back.parallel().tween_property(bottle, "rotation:z", 0.0, 0.26)
	await back.finished
	_busy = false


## Fills the tube of the flask's color.
func fill_tube() -> void:
	if filled == 0 or _busy:
		return
	var which := shade()
	if rack[which]:
		Captions.say(self, "There is a %s one already." % NAMES[which], 2.5)
		return
	rack[which] = true
	filled -= 1
	sound("hospital_lab_glass", RACK, -8.0, TUNE[which])
	set_process(true)
	var body := _tubes[which]
	body.show()
	var look := body.material_override as ShaderMaterial
	create_tween().tween_method(func(level: float) -> void: look.set_shader_parameter(&"level", level), 0.0, 0.066, 0.5)
	if not rack.has(false):
		_finish()


func pour_away() -> void:
	if _busy:
		return
	if filled == 0:
		if not rack.has(false):
			for i: int in rack.size():
				rack[i] = false
			sound("clink", RACK, -10.0, 1.2)
			_show(true)
		return
	filled = 0
	balance = 0
	sound("glug", FLASK, -10.0, 1.3)
	set_process(true)


## All seven stand in a row, and ring in order.
func _finish() -> void:
	await get_tree().create_timer(0.7, false).timeout
	for i: int in 7:
		sound("hospital_lab_glass", RACK, -6.0, TUNE[i])
		var look := _tubes[i].material_override as ShaderMaterial
		create_tween().tween_method(func(glow: float) -> void: look.set_shader_parameter(&"glow", glow), 1.3, 0.3, 1.6)
		await get_tree().create_timer(0.17, false).timeout
	var hospital := Hospital.of(self)
	if hospital != null and not finished:
		hospital.remark("Got every color there is out of one cabbage.")
		hospital.page("hospital_lab/rainbow")
	finished = true


func _light(now: bool, quiet := false) -> void:
	if now == burning and not quiet:
		return
	burning = now
	_flame.visible = burning
	if burning:
		_roar.play()
	else:
		_roar.stop()
	if not quiet:
		sound("greenhouse_match" if burning else "greenhouse_blow_out", Vector3.ZERO, -10.0)
	set_process(true)


func _on_pressed(event: InputEvent) -> void:
	var pick := Captions.picked(event)
	if pick == 0:
		pour(1)
	elif pick == 1:
		pour(0)
	elif pick == 2:
		pour(2)
	elif event.is_action_pressed(&"interact"):
		fill_tube()
	elif event.is_action_pressed(&"fire"):
		_light(not burning)
	elif event.is_action_pressed(&"extra"):
		pour_away()


func _say_hint() -> void:
	_station.say_hint("[1] Cabbage water    [2] Lemon    [3] Washing soda    [Space] Burner    [E] Fill a tube    [Q] Pour away")


func _process(delta: float) -> void:
	_heat = move_toward(_heat, 1.0 if burning and filled > 0 else 0.0, delta * (0.22 if burning else 0.4))
	_foam = move_toward(_foam, 0.0, delta * 0.35)
	if _heat >= 1.0 and _station.in_use(): # It boils away slowly.
		_boiled += delta
		if _boiled > 9.0 and filled > 2:
			_boiled = 0.0
			filled -= 1
	_show(false, delta)
	var steady := _heat <= 0.0 and _foam <= 0.0 and absf(_level - _goal()) < 0.0002 and _color.is_equal_approx(COLORS[shade()])
	if steady and not burning:
		set_process(false)


func _goal() -> float:
	return 0.0 if filled == 0 else 0.012 + 0.0068 * filled * SIZE


func _show(instant: bool, delta := 0.0) -> void:
	var part := 1.0 if instant else 1.0 - exp(-3.0 * delta)
	_level = lerpf(_level, _goal(), part)
	_color = COLORS[shade()] if instant else Color(move_toward(_color.r, COLORS[shade()].r, delta * 0.7), move_toward(_color.g, COLORS[shade()].g, delta * 0.7), move_toward(_color.b, COLORS[shade()].b, delta * 0.7))
	_look.set_shader_parameter(&"level", _level if _level > 0.004 else -1.0)
	_look.set_shader_parameter(&"color", _color)
	var boil := smoothstep(0.35, 1.0, _heat)
	_look.set_shader_parameter(&"boil", boil)
	_look.set_shader_parameter(&"foam", _foam * 0.032)
	_steam.visible = boil > 0.02
	_steam_look.set_shader_parameter(&"amount", boil)
	if boil > 0.05 and not _bubbling.playing and is_inside_tree():
		_bubbling.play()
	elif boil <= 0.05 and _bubbling.playing:
		_bubbling.stop()
	if instant:
		for i: int in _tubes.size():
			_tubes[i].visible = rack[i]
			(_tubes[i].material_override as ShaderMaterial).set_shader_parameter(&"level", 0.066)


func _make_burner() -> void:
	var parts: Array[Array] = [
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.043, 0), Vector2(0.044, 0.006), Vector2(0.03, 0.014), Vector2(0.012, 0.02), Vector2(0.012, 0.03), Vector2(0, 0.03)]), Blocks.material(HospitalLab.BLACK)), Vector3.ZERO],
		[Blocks.cylinder_mesh(Vector3(0.018, 0.082, 0.018), HospitalLab.BRASS), Vector3(0, 0.066, 0)],
		[Blocks.cylinder_mesh(Vector3(0.026, 0.02, 0.026), HospitalLab.BRASS), Vector3(0, 0.044, 0)],
		[Blocks.cylinder_mesh(Vector3(0.022, 0.005, 0.022), HospitalLab.BRASS), Vector3(0, 0.106, 0)],
		[Shapes.tube(PackedVector3Array([Vector3(-0.012, 0.022, 0), Vector3(-0.07, 0.02, -0.01), Vector3(-0.12, 0.009, -0.05), Vector3(-0.13, 0.009, -0.12), Vector3(-0.08, 0.009, -0.19), Vector3(-0.07, 0.04, -0.225), Vector3(-0.07, 0.07, -0.235)]), 0.0075, Blocks.material(HospitalLab.RUBBER), 8), Vector3.ZERO],
		# The gas tap at the back of the bench
		[Blocks.cylinder_mesh(Vector3(0.05, 0.01, 0.05), HospitalLab.BRASS), Vector3(-0.07, 0.005, -0.25)],
		[Blocks.cylinder_mesh(Vector3(0.018, 0.1, 0.018), HospitalLab.BRASS), Vector3(-0.07, 0.055, -0.25)],
		[Blocks.rounded_mesh(Vector3(0.05, 0.01, 0.01), 0.004, HospitalLab.BRASS), Vector3(-0.07, 0.112, -0.25)],
		# The tripod's ring and its wire gauze
		[Blocks.box_mesh(Vector3(0.13, 0.0022, 0.13), "#6a665e r0.7 m0.5"), Vector3(0, 0.1765, 0)],
		[Blocks.cylinder_mesh(Vector3(0.07, 0.0008, 0.07), "#d8d2c2 r0.95"), Vector3(0, 0.178, 0)],
	]
	var ring := PackedVector3Array()
	for i: int in 25:
		ring.append(Vector3(cos(TAU * i / 24.0) * 0.058, 0.171, sin(TAU * i / 24.0) * 0.058))
	parts.append([Shapes.tube(ring, 0.004, Blocks.material(HospitalLab.BLACK), 6), Vector3.ZERO])
	for i: int in 3:
		var way := Vector3(cos(TAU * i / 3.0 + 0.5), 0, sin(TAU * i / 3.0 + 0.5))
		parts.append([Shapes.tube(PackedVector3Array([way * 0.058 + Vector3(0, 0.171, 0), way * 0.082 + Vector3(0, 0.003, 0)]), 0.0038, Blocks.material(HospitalLab.BLACK), 6), Vector3.ZERO])
	part(HospitalLab.joined(parts), Vector3.ZERO)
	_flask = pivot(FLASK)
	var body := HospitalLab.liquid(HospitalLab.CONE, SIZE, COLORS[2], -1.0)
	_flask.add_child(body)
	_look = body.material_override as ShaderMaterial
	part(HospitalLab.glass(HospitalLab.CONE, SIZE, "glass", 28), Vector3.ZERO, _flask)
	_flame = pivot(Vector3(0, 0.108, 0))
	_flame_look = HospitalLab.shader("flame")
	var flame := part(null, Vector3(0, 0.034, 0), _flame)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.074)
	flame.mesh = quad
	flame.material_override = _flame_look
	_flame.hide()
	_steam_look = HospitalLab.shader("steam")
	_steam = part(null, FLASK + Vector3(0, 0.27, 0))
	var cloud := QuadMesh.new()
	cloud.size = Vector2(0.16, 0.24)
	_steam.mesh = cloud
	_steam.material_override = _steam_look
	_steam.hide()
	_roar = loop("loop_hotel_gas", Vector3(0, 0.1, 0), -22.0, 5.0)
	_bubbling = loop("loop_hospital_lab_boil", FLASK, -14.0, 7.0)


func _make_bottles() -> void:
	const LABELS: Array[String] = ["LEMON", "RED\nCABBAGE\nWATER", "WASHING\nSODA"]
	const TINTS: Array[String] = ["#e8dc88 r0.1 a0.85", "#5a2a80 r0.1 a0.92", "#dfe8ec r0.1 a0.85"]
	for i: int in 3:
		var bottle := pivot(BOTTLES[i])
		_bottles.append(bottle)
		var size := 1.45 if i == 1 else 1.05
		part(HospitalLab.joined([
			[HospitalLab.glass(HospitalLab.BOTTLE, size, TINTS[i]), Vector3.ZERO],
			[Blocks.box_mesh(Vector3(0.042, 0.036, 0.001) * size, HospitalLab.PAPER), Vector3(0, 0.044, 0.0302) * size],
			[Blocks.cylinder_mesh(Vector3(0.028, 0.02, 0.028) * size, HospitalLab.CORK), Vector3(0, 0.131, 0) * size],
		]), Vector3.ZERO, bottle)
		var label := words(LABELS[i], 0.0088 if i == 1 else 0.0086, Vector3(0, 0.044, 0.0308) * size, HospitalLab.INK, "typed", bottle)
		label.line_spacing = -8.0


func _make_rack() -> void:
	var parts: Array[Array] = [
		[Blocks.rounded_mesh(Vector3(0.3, 0.012, 0.06), 0.004, "hospital_birch"), RACK + Vector3(0, 0.006, 0)],
		[Blocks.rounded_mesh(Vector3(0.3, 0.008, 0.05), 0.003, "hospital_birch"), RACK + Vector3(0, 0.07, 0)],
	]
	for side: float in [-1.0, 1.0]:
		parts.append([Blocks.rounded_mesh(Vector3(0.01, 0.08, 0.056), 0.004, "hospital_birch"), RACK + Vector3(side * 0.147, 0.04, 0)])
	for i: int in 7:
		var at := RACK + Vector3((i - 3) * 0.039, 0.013, 0)
		var body := HospitalLab.liquid(HospitalLab.TEST_TUBE, 1.2, COLORS[i], 0.066)
		body.position = at
		(body.material_override as ShaderMaterial).set_shader_parameter(&"glow", 0.3)
		add_child(body)
		body.hide()
		_tubes.append(body)
		parts.append([HospitalLab.glass(HospitalLab.TEST_TUBE, 1.2, "glass", 14), at])
		parts.append([Blocks.cylinder_mesh(Vector3(0.012, 0.0008, 0.012), "#%s r0.6" % COLORS[i].to_html(false)), RACK + Vector3((i - 3) * 0.039, 0.0745, 0.019)])
	part(HospitalLab.joined(parts), Vector3.ZERO)
