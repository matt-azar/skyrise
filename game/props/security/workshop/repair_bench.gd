class_name SecurityRepairBench
extends Prop
## The bench where the building's cameras are mended: open the case, fit the
## right tube, wipe the lens, turn focus and iris until the test card is sharp,
## shut the case and sign it off. There is always another one.

enum Part { CASE, TUBE, LENS, FOCUS, IRIS, SIGN }

const TUBES: Array[String] = ["A", "B", "C", "?"]
const BURNT := 4 # What a camera comes in with.
const NONE := -1
const CAM := Vector3(-0.22, 0.965, -0.02)
const RACK := Vector3(-0.66, 0.945, 0.24)
const GLASS := Vector3(0.5, 1.15, 0.066)
const POINTS: Array[Vector3] = [Vector3(-0.2, 1.2, 0.03), Vector3(-0.66, 1.14, 0.24), Vector3(-0.44, 1.12, 0.0),
		Vector3(0.4, 1.06, 0.22), Vector3(0.6, 1.06, 0.22), Vector3(0.86, 1.09, 0.2)]
const FOCUS_NEAR := 0.04
const IRIS_NEAR := 0.07
const TURN := 0.32 # Of a dial's whole range, each second.
const COLORS: Array[String] = ["#8f9c92 r0.45", "#b9b198 r0.45", "#4f6b60 r0.45", "#6d7478 r0.45"]
const TUBE_COLORS: Array[String] = ["#e0a040 r0.4", "#5f9c84 r0.4", "#a5503a r0.4", "#d8d2bc r0.4", "#1a1614 r0.7"]

var number := 0 # Of the camera on the bench, counting from 0.
var job: Dictionary = {}
var is_open := false
var fitted := BURNT
var dirt := 1.0
var focus := 0.5
var iris := 0.5
var chosen := Part.CASE
var pick := 0 # In the rack.

var _station: PropStation
var _lid: Node3D
var _lid_paint: StandardMaterial3D
var _socket: Node3D
var _spares: Array[Node3D] = []
var _dials: Array[Node3D] = []
var _cloth: Node3D
var _cloth_home: Vector3
var _pointer: Node3D
var _stamp: Node3D
var _glass_paint: StandardMaterial3D
var _picture := ShaderMaterial.new()
var _ticket: BackRoomArt
var _swing: Tween
var _wiped := 0.0
var _notch := 0


func _ready() -> void:
	remember()
	_make_camera()
	_make_tools()
	_station = station("Mend a camera", "", Vector3(1.9, 0.5, 0.62), Vector3(-0.02, 1.16, 0.06), Vector3(0.0, 1.56, 1.02), Vector3(-0.02, 1.09, 0.0))
	_station.field_of_view = 56.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_pointer.show()
		_choose(chosen)
		set_process(true))
	_station.finished.connect(func() -> void:
		_pointer.hide()
		_cloth.position = _cloth_home
		set_process(false))
	set_process(false)
	_next(0)


func _make_camera() -> void:
	var inside := pivot(CAM)
	box(Vector3(0.33, 0.008, 0.13), Vector3(0, 0.006, 0), "#8c8f8a r0.4 m0.6", inside)
	box(Vector3(0.3, 0.1, 0.006), Vector3(0, 0.06, -0.052), "#2f5a44 r0.6", inside)
	for i: int in 6: # Parts on the board.
		cylinder(0.008, 0.024, Vector3(-0.12 + i * 0.046, 0.022, -0.036), ["#c98a3a r0.4", "#2d3a4a r0.4", "#a5503a r0.4"][i % 3], inside)
	rounded(Vector3(0.05, 0.05, 0.05), 0.006, Vector3(0.12, 0.035, 0.02), "#a8702c r0.5", inside)
	_socket = pivot(Vector3(-0.02, 0.066, 0.012), inside)
	_socket.rotation.z = PI / 2.0
	var barrel := lathe([Vector2(0.03, 0), Vector2(0.034, 0.002), Vector2(0.034, 0.03), Vector2(0.041, 0.034), Vector2(0.041, 0.068), Vector2(0.034, 0.074), Vector2(0.03, 0.066)],
			Vector3(-0.165, 0.07, 0), "#15191a r0.35", inside)
	barrel.rotation.z = PI / 2.0
	_glass_paint = Blocks.paint("#234253 r0.05 m0.4").duplicate() as StandardMaterial3D
	var lens := cylinder(0.031, 0.006, Vector3(-0.228, 0.07, 0), "#234253 r0.05 m0.4", inside)
	(lens.mesh as CylinderMesh).material = _glass_paint
	lens.rotation.z = PI / 2.0
	# The case is hinged along its back lower edge.
	_lid_paint = Blocks.paint(COLORS[0]).duplicate() as StandardMaterial3D
	_lid = pivot(Vector3(0, 0.01, -0.066), inside)
	for wall: Array in [[Vector3(0.34, 0.006, 0.136), Vector3(0, 0.136, 0.066)], [Vector3(0.34, 0.134, 0.006), Vector3(0, 0.069, 0.131)],
			[Vector3(0.34, 0.134, 0.004), Vector3(0, 0.069, 0.0)], [Vector3(0.006, 0.134, 0.13), Vector3(0.167, 0.069, 0.066)],
			[Vector3(0.006, 0.026, 0.13), Vector3(-0.167, 0.123, 0.066)]]:
		(box(wall[0], wall[1], COLORS[0], _lid).mesh as BoxMesh).material = _lid_paint
	for i: int in 5:
		box(Vector3(0.16, 0.004, 0.002), Vector3(0.04, 0.045 + i * 0.013, 0.135), "#1c2422 r0.6", _lid)


func _make_tools() -> void:
	for i: int in TUBES.size():
		var stand := pivot(RACK + Vector3((i - 1.5) * 0.082, 0, 0))
		stand.add_child(_make_tube(i))
		_spares.append(stand)
		words(TUBES[i], 0.026, RACK + Vector3((i - 1.5) * 0.082, -0.012, 0.0385), Color("1c2422"), "sign").visibility_range_end = 4.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.4, 0.25)
	_picture.shader = load("res://game/props/security/workshop/card.gdshader") as Shader
	_picture.set_shader_parameter(&"card", load("res://art/textures/security/workshop_card.png"))
	quad.material = _picture
	part(quad, GLASS)
	for i: int in 2:
		var dial := pivot(Vector3(0.4 + i * 0.2, 0.99, 0.22))
		cylinder(0.042, 0.03, Vector3(0, 0.015, 0), "#1a1c1b r0.35", dial)
		box(Vector3(0.006, 0.004, 0.036), Vector3(0, 0.031, -0.02), "#e8e0c6 r0.4", dial)
		_dials.append(dial)
		for step: int in 11:
			var angle := lerpf(-2.4, 2.4, step / 10.0)
			box(Vector3(0.003, 0.002, 0.01), Vector3(0.4 + i * 0.2 + sin(angle) * 0.055, 0.9905, 0.22 - cos(angle) * 0.055), "#e8e0c6 r0.5").rotation.y = -angle
		var label := words(["FOCUS", "IRIS"][i], 0.02, Vector3(0.4 + i * 0.2, 0.9915, 0.29), Color("e8e0c6"), "sign")
		label.rotation.x = -PI / 2.0
		label.visibility_range_end = 4.0
	_cloth_home = Vector3(-0.3, 0.927, 0.27)
	_cloth = pivot(_cloth_home)
	rounded(Vector3(0.13, 0.012, 0.1), 0.005, Vector3.ZERO, "#d9c79a r0.95", _cloth).rotation.y = 0.3
	_stamp = pivot(Vector3(0.86, 0.945, 0.2))
	lathe([Vector2(0.026, 0), Vector2(0.026, 0.02), Vector2(0.01, 0.034), Vector2(0.01, 0.06), Vector2(0.018, 0.075), Vector2(0.012, 0.094), Vector2(0, 0.096)], Vector3.ZERO, "#6b3a22 r0.35", _stamp)
	_ticket = BackRoomArt.add(self, Vector2i(560, 360), Vector2(0.28, 0.18), Vector3(0.0, 0.947, 0.27), _paint_ticket, 0.25)
	_ticket.picture().rotation.x = -PI / 2.0 + 0.35
	_pointer = pivot(POINTS[0])
	var arrow := part(Shapes.prism(PackedVector2Array([Vector2(-0.022, 0.034), Vector2(0.022, 0.034), Vector2(0, 0)]), 0.008, Blocks.material("#ffb84a r0.4 g1.6")), Vector3.ZERO, _pointer)
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pointer.hide()


## A camera tube standing on its base.
func _make_tube(kind: int) -> Node3D:
	var made := Node3D.new()
	lathe([Vector2(0.02, 0), Vector2(0.02, 0.028), Vector2(0, 0.028)], Vector3.ZERO, "#1a1614 r0.45", made)
	cylinder(0.0205, 0.012, Vector3(0, 0.034, 0), TUBE_COLORS[kind], made)
	cylinder(0.018, 0.09, Vector3(0, 0.084, 0), "#241a14 r0.3 a0.92" if kind == BURNT else "#c8dcd8 r0.05 a0.38", made)
	cylinder(0.009, 0.07, Vector3(0, 0.076, 0), "#8b8d88 r0.35 m0.8", made)
	Blocks.light_from_probes(made)
	return made


## Every camera in the building can end up here. The same number always gives the same one.
static func make_job(count: int) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("security repair %d" % count)
	var places := Cctv.known().filter(func(camera: Dictionary) -> bool:
		return not String(camera.name).begins_with("S ") and not String(camera.name).begins_with("Up "))
	var words_for: Array = Building.read_json("res://data/security/workshop.json").jobs
	var about: Dictionary = words_for[count % words_for.size()]
	var title := "SPARE"
	if not places.is_empty():
		var camera: Dictionary = places[dice.randi() % places.size()]
		title = "%s  %s" % [Building.stop_at(int(camera.level)).get("label", "?"), String(camera.name).to_upper()]
	return {
		"title": title, "needs": dice.randi() % 3, "fault": about.fault, "remark": about.remark,
		"focus": dice.randf_range(0.18, 0.82), "iris": dice.randf_range(0.3, 0.75), "color": COLORS[dice.randi() % COLORS.size()],
		"start": [fposmod(dice.randf_range(0.0, 1.0), 1.0), dice.randf_range(0.0, 1.0)],
	}


func _next(count: int) -> void:
	number = count
	job = make_job(count)
	is_open = false
	fitted = BURNT
	dirt = 1.0
	focus = float(job.start[0])
	if absf(focus - float(job.focus)) < 0.2: # Never comes in sharp.
		focus = 0.98 if float(job.focus) < 0.5 else 0.02
	iris = float(job.start[1])
	_show(true)


func _show(instant := false) -> void:
	_lid_paint.albedo_color = Color(String(job.color).get_slice(" ", 0))
	for old: Node in _socket.get_children():
		_socket.remove_child(old)
		old.queue_free()
	if fitted != NONE:
		var shown := _make_tube(fitted)
		shown.position.y = -0.055
		_socket.add_child(shown)
	for i: int in _spares.size():
		_spares[i].visible = i != fitted
	var turn := deg_to_rad(-104.0) if is_open else 0.0
	if _swing != null:
		_swing.kill()
	if instant:
		_lid.rotation.x = turn
	else:
		_swing = create_tween()
		_swing.tween_property(_lid, "rotation:x", turn, 0.4).set_trans(Tween.TRANS_SINE)
	_ticket.repaint()
	_show_picture()


func _show_picture() -> void:
	_dials[0].rotation.y = lerpf(2.4, -2.4, focus)
	_dials[1].rotation.y = lerpf(2.4, -2.4, iris)
	_glass_paint.albedo_color = Color("234253").lerp(Color("6e5a3c"), dirt)
	_glass_paint.roughness = lerpf(0.05, 0.8, dirt)
	var dead := fitted == NONE or fitted == BURNT
	var right := fitted == int(job.needs)
	_picture.set_shader_parameter(&"snow", 1.0 if dead else (0.0 if right or fitted == 3 else 0.35))
	_picture.set_shader_parameter(&"roll", 0.0 if dead or right or fitted == 3 else 1.0)
	_picture.set_shader_parameter(&"odd", 1.0 if fitted == 3 else 0.0)
	_picture.set_shader_parameter(&"blur", clampf((absf(focus - float(job.focus)) - 0.012) * 2.2, 0.0, 1.0))
	_picture.set_shader_parameter(&"light", exp((iris - float(job.iris)) * 5.0))
	_picture.set_shader_parameter(&"dirt", dirt)


## What is still wrong with it, or nothing.
func complaint() -> String:
	if fitted == NONE:
		return "There is no tube in it. It is a very small house."
	if fitted == BURNT:
		return "That tube burned out years ago. Open the case and fit another."
	if fitted == 3:
		return "A very good picture. Of somewhere else. Try the tube on the ticket."
	if fitted != int(job.needs):
		return "The picture rolls. The ticket asks for tube %s." % TUBES[int(job.needs)]
	if dirt > 0.05:
		return "Somebody left a thumb on the lens. Wipe it."
	if absf(focus - float(job.focus)) > FOCUS_NEAR:
		return "The card is still soft. Turn the focus."
	if absf(iris - float(job.iris)) > IRIS_NEAR:
		return "Too %s. Turn the iris." % ("dark" if iris < float(job.iris) else "bright")
	if is_open:
		return "It works. Shut the case before it notices."
	return ""


func sign_off() -> bool:
	var wrong := complaint()
	if not wrong.is_empty():
		Captions.say(self, wrong)
		sound("security_workshop_click", POINTS[Part.SIGN], -6.0, 0.7)
		return false
	sound("security_workshop_stamp", POINTS[Part.SIGN], -3.0)
	var press := create_tween()
	press.tween_property(_stamp, "position:y", 1.0, 0.1)
	press.tween_property(_stamp, "position:y", 0.945, 0.07)
	var shelf := get_tree().get_first_node_in_group(SecurityRepairShelf.GROUP) as SecurityRepairShelf
	if shelf != null:
		shelf.add(job.title, job.color, job.remark)
	Captions.say(self, "Signed off. %s" % job.remark)
	fact("security/camera_mended")
	_next(number + 1)
	_choose(Part.CASE)
	return true


func fit(kind: int) -> bool:
	if not is_open:
		Captions.say(self, "The case is shut.")
		return false
	fitted = NONE if fitted == kind else kind
	sound("security_workshop_tube", CAM, -5.0, randf_range(0.95, 1.05))
	_show()
	return true


func _choose(which: Part) -> void:
	chosen = which
	_pointer.position = POINTS[which]
	if which == Part.TUBE:
		_pointer.position.x = RACK.x + (pick - 1.5) * 0.082
	var act: String = ["[Space]  %s the case" % ("Shut" if is_open else "Open"),
			"[W] [S]  Tube %s      [Space]  %s" % [TUBES[pick], "Take it out" if fitted == pick else "Fit it"], "Hold [Space]  Wipe the lens",
			"[W] [S]  Focus", "[W] [S]  Iris", "[Space]  Sign it off"][which]
	_station.say_hint("[A] [D]  Next part      " + act)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		_step(1)
	elif event.is_action_pressed(&"left"):
		_step(-1)
	elif chosen == Part.TUBE and (event.is_action_pressed(&"forward") or event.is_action_pressed(&"back")):
		pick = posmod(pick + (1 if event.is_action_pressed(&"forward") else -1), TUBES.size())
		sound("security_workshop_click", RACK, -14.0, 1.3)
		_choose(chosen)
	elif event.is_action_pressed(&"fire"):
		match chosen:
			Part.CASE:
				is_open = not is_open
				sound("security_workshop_latch", CAM, -4.0, 1.0 if is_open else 0.85)
				_show()
			Part.TUBE:
				fit(pick)
			Part.SIGN:
				sign_off()
				return
		_choose(chosen)


func _step(by: int) -> void:
	sound("security_workshop_click", POINTS[chosen], -16.0, 1.5)
	_choose(posmod(chosen + by, Part.size()) as Part)


func _process(delta: float) -> void:
	_pointer.position.y = POINTS[chosen].y + sin(Time.get_ticks_msec() * 0.005) * 0.006
	var turn := -_station.stick().y * TURN * delta
	if chosen == Part.LENS and _station.is_held() and dirt > 0.0:
		dirt = maxf(dirt - delta * 0.55, 0.0)
		var along := Time.get_ticks_msec() * 0.011
		_cloth.position = CAM + Vector3(-0.245, 0.07 + sin(along * 1.7) * 0.02, sin(along) * 0.03)
		_wiped -= delta
		if _wiped <= 0.0:
			_wiped = 0.5
			sound("security_workshop_wipe", CAM, -10.0, randf_range(0.9, 1.15))
		if dirt == 0.0:
			Captions.say(self, "Clean.", 1.2)
		_show_picture()
		return
	_cloth.position = _cloth.position.lerp(_cloth_home, minf(delta * 8.0, 1.0))
	if turn == 0.0 or not chosen in [Part.FOCUS, Part.IRIS]:
		return
	var value := clampf((focus if chosen == Part.FOCUS else iris) + turn, 0.0, 1.0)
	if chosen == Part.FOCUS:
		focus = value
	else:
		iris = value
	if roundi(value * 40.0) != _notch:
		_notch = roundi(value * 40.0)
		sound("security_workshop_click", POINTS[chosen], -22.0, 1.8)
	_show_picture()


func _paint_ticket(canvas: Control) -> void:
	canvas.draw_rect(Rect2(0, 0, 560, 360), Color("e6d9a8"))
	canvas.draw_rect(Rect2(0, 0, 560, 62), Color("8c3526"))
	BackRoomArt.write(canvas, "REPAIR  No. %d" % (number + 1), Vector2(24, 32), 36, Color("f0e6c8"), "sign", false)
	BackRoomArt.write(canvas, String(job.title).left(24), Vector2(24, 100), 42, Color("1c2422"), "typed", false)
	canvas.draw_multiline_string(Lettering.font("hand"), Vector2(24, 172), job.fault, HORIZONTAL_ALIGNMENT_LEFT, 512, 44, 3, Color("25356b"))
	BackRoomArt.write(canvas, "TAKES TUBE  %s" % TUBES[int(job.needs)], Vector2(280, 322), 46, Color("8c3526"), "bold")


func capture() -> Dictionary:
	return {"number": number, "open": is_open, "tube": fitted, "dirt": dirt, "focus": focus, "iris": iris}


func restore(state: Dictionary) -> void:
	_next(int(state.get("number", 0)))
	is_open = bool(state.get("open", false))
	fitted = clampi(int(state.get("tube", BURNT)), NONE, BURNT)
	dirt = float(state.get("dirt", 1.0))
	focus = float(state.get("focus", focus))
	iris = float(state.get("iris", iris))
	_show(true)
