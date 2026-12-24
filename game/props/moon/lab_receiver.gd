class_name MoonLabReceiver
extends Prop
## The picture receiver for Prospector 4. It asks the old probe for a picture, draws it on the tube line by
## line and prints it. The view is drawn once, by a camera where the probe's own is.

const SHOT := Vector2i(400, 300)
const LINE_SECONDS := 7.0
const HILL := &"chairs"

## How many pictures have been asked for.
var count := 0
var is_busy := false

var _tube: ShaderMaterial
var _handle: Interactable
var _paper: Node3D
var _lamp: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _shot: Texture2D
var _words := ""
var _seen := 0


func _ready() -> void:
	_tube = ShaderMaterial.new()
	_tube.shader = preload("lab_print.gdshader")
	_tube.set_shader_parameter(&"on_tube", true)
	var glass := QuadMesh.new()
	glass.size = Vector2(0.56, 0.42)
	glass.material = _tube
	part(glass, Vector3(-0.24, 1.19, 0.093))
	for y: float in [-1.0, 1.0]:
		rounded(Vector3(0.64, 0.04, 0.03), 0.012, Vector3(-0.24, 1.19 + y * 0.23, 0.1), "#b4b9bb r0.38 m0.75")
	for x: float in [-1.0, 1.0]:
		rounded(Vector3(0.04, 0.5, 0.03), 0.012, Vector3(-0.24 + x * 0.3, 1.19, 0.1), "#b4b9bb r0.38 m0.75")
	words("PROSPECTOR 4", 0.034, Vector3(0.4, 1.4, 0.092), Color("2a2d2e"), "sign")
	words("PICTURE RECEIVER", 0.02, Vector3(0.4, 1.36, 0.092), Color("2a2d2e"), "sign")
	words("BUILT TO LAST 90 DAYS", 0.013, Vector3(0.4, 1.33, 0.092), Color("a8371f"), "typed")
	for i: int in 3:
		cylinder(0.02, 0.025, Vector3(0.3 + i * 0.1, 1.24, 0.1), "#2a2d2e r0.5").rotation.x = PI / 2.0
		box(Vector3(0.004, 0.018, 0.004), Vector3(0.3 + i * 0.1, 1.247, 0.114), "#f4efe2 r0.5").rotation.z = [0.5, -0.9, 0.2][i]
	_lamp = ball(0.014, Vector3(0.3, 1.13, 0.095), "#4a1410 r0.4")
	cylinder(0.034, 0.03, Vector3(0.42, 1.13, 0.1), "#d2571e r0.5").rotation.x = PI / 2.0
	words("ASK", 0.018, Vector3(0.5, 1.13, 0.092), Color("2a2d2e"), "sign")
	_handle = handle("Ask the probe for a picture", Vector3(1.3, 0.6, 0.1), Vector3(0, 1.2, 0.09), func(_player: Player) -> void: ask())
	_hiss = loop("loop_moon_lab_picture", Vector3(-0.2, 1.2, 0.1), -16.0, 9.0)
	remember()


## Asks for a picture, waits for it and prints it.
func ask() -> void:
	if is_busy:
		return
	is_busy = true
	_handle.prompt = "Receiving"
	sound("switch", Vector3(0.42, 1.13, 0.1), -6.0)
	Captions.say(self, "Asking. It takes the old thing a moment.")
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("ff4a2a")
	glow.emission_enabled = true
	glow.emission = Color("ff4a2a")
	glow.emission_energy_multiplier = 2.0
	_lamp.material_override = glow
	_tube.set_shader_parameter(&"lines", 0.0)
	await get_tree().create_timer(1.2, false).timeout
	await _look()
	if not is_inside_tree():
		return
	var base := MoonBase.of(self)
	_tube.set_shader_parameter(&"photo", _shot)
	_tube.set_shader_parameter(&"dust", 0.0 if base != null and base.memory.has(MoonLabProbe.CLEAN) else 1.0)
	_tube.set_shader_parameter(&"seed", float(count))
	_hiss.play()
	var tween := create_tween()
	tween.tween_method(func(done: float) -> void: _tube.set_shader_parameter(&"lines", done), 0.0, 1.0, LINE_SECONDS)
	tween.tween_callback(func() -> void:
		_hiss.stop()
		sound("moon_lab_print", Vector3(0.4, 1.0, 0.12), -6.0)
		_print()
		MoonBase.enter(self, "probe"))
	tween.tween_interval(1.6)
	tween.tween_callback(func() -> void:
		count += 1
		is_busy = false
		_lamp.material_override = null
		_handle.prompt = "Ask for another picture")


## For pictures: one that has already come in.
func jump() -> void:
	await _look()
	_tube.set_shader_parameter(&"photo", _shot)
	_tube.set_shader_parameter(&"dust", 0.0)
	_tube.set_shader_parameter(&"lines", 0.8)
	_print()


## Draws one frame from where the probe stands. The people in it were not there when the player looked.
func _look() -> void:
	var eye := MoonGround.place("probe") + MoonLabProbe.NECK + Vector3(0, 0.19, 0)
	var base := MoonBase.of(self)
	var people: Array[Vector3] = []
	var at := MoonBase.middle + Vector3(0, 1.5, 0)
	var field := 24.0
	var hill := MoonGround.place(String(HILL))
	var time := "10:0%d PM" % (6 + mini(count, 3))
	if count == 1 or count == 2: # The same picture twice. Count them.
		at = hill + Vector3(-3, 1.6, 0)
		for i: int in 5 + count:
			people.append(hill + Vector3(-9.0 + i * 1.55 + (0.8 if i == 6 else 0.0), 0, 1.5 * sin(i * 2.1) - 2.0))
		field = 8.5
		time = "9:5%d PM" % (1 + count * 2)
	elif base != null and base.memory.has(MoonLabProbe.SEEN):
		var was: Array = base.memory[MoonLabProbe.SEEN]
		var feet := MoonBase.middle + Vector3(was[0], was[1], was[2])
		people.append(feet)
		at = feet + Vector3.UP * 0.9
		field = clampf(rad_to_deg(2.0 * atan(1.7 / maxf(eye.distance_to(feet), 0.8))), 5.0, 75.0)
	_words = "PROSPECTOR 4     JUL 20 1969  %s     SUBJECTS  %d" % [time, people.size()]
	_seen = people.size()
	var window := SubViewport.new()
	window.size = SHOT
	window.render_target_update_mode = SubViewport.UPDATE_ONCE
	window.positional_shadow_atlas_size = 0
	var camera := Camera3D.new()
	camera.fov = field
	camera.near = 0.3
	camera.far = 6500.0
	window.add_child(camera)
	add_child(window)
	camera.look_at_from_position(eye, at)
	camera.make_current()
	var figures: Array[Node3D] = []
	for feet: Vector3 in people:
		var figure := _figure()
		add_child(figure)
		feet.y = maxf(MoonGround.height(feet), feet.y if people.size() == 1 else -INF)
		figure.global_position = feet
		figure.rotation = Vector3.ZERO
		figure.global_rotation = Vector3(0, feet.x * 1.3, 0)
		MoonBase.outdoors(figure, false)
		figure.remove_from_group(MoonBase.OUT_HERE)
		figures.append(figure)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		var picture: Image = window.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
		if picture == null or picture.is_empty():
			picture = Image.create(8, 6, false, Image.FORMAT_RGB8)
			picture.fill(Color(0.35, 0.35, 0.35))
		_shot = ImageTexture.create_from_image(picture)
	for figure: Node3D in figures:
		figure.queue_free()
	window.queue_free()


## Somebody in a suit, as good as a grainy picture needs.
func _figure() -> Node3D:
	var figure := Node3D.new()
	var white := "#dcdedb r0.8"
	ball(0.17, Vector3(0, 1.62, 0), "#e6e8e4 r0.3", figure)
	ball(0.14, Vector3(0, 1.63, 0.07), "#3a2c12 r0.1 m0.6", figure)
	rounded(Vector3(0.46, 0.62, 0.3), 0.1, Vector3(0, 1.17, 0), white, figure)
	rounded(Vector3(0.44, 0.7, 0.24), 0.05, Vector3(0, 1.25, -0.24), white, figure)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.12, 0.92, 0), Vector3(side * 0.15, 0.5, 0.03), Vector3(side * 0.15, 0.1, 0)], 0.1, white, figure)
		rounded(Vector3(0.16, 0.14, 0.32), 0.05, Vector3(side * 0.15, 0.07, 0.04), "#8d8f90 r0.8", figure)
		tube([Vector3(side * 0.24, 1.38, 0), Vector3(side * 0.36, 1.12, 0.06), Vector3(side * 0.3, 0.88, 0.2)], 0.075, white, figure)
	return figure


func _print() -> void:
	if _paper != null and is_instance_valid(_paper):
		_paper.queue_free()
	_paper = pivot(Vector3(0.4, 1.02, 0.1))
	var sheet := _sheet()
	sheet.rotation_degrees = Vector3(-62, 0, 0)
	_paper.add_child(sheet)
	handle("Take the picture", Vector3(0.3, 0.12, 0.26), Vector3(0, -0.02, 0.12), _take, _paper)
	sheet.position = Vector3(0, 0, -0.06)
	create_tween().tween_property(sheet, ^"position", Vector3(0, -0.055, 0.13), 1.5)


func _take(player: Player) -> void:
	var item := Held.new(&"probe_picture", "Picture from Prospector 4", Vector3(0.3, 0.25, 0.02))
	var sheet := _sheet()
	sheet.position.y = 0.125
	item.add_child(sheet)
	item.pose = Transform3D(Basis.from_euler(Vector3(-0.12, -0.06, 0.02)), Vector3(0.08, -0.2, -0.36))
	item.mass = 0.05
	Hands.of(player).take(item)
	sound("page", Vector3(0.4, 1, 0.15), -8.0)
	_paper.queue_free()
	_paper = null


## The picture on its paper, with the line of type under it. It faces +Z.
func _sheet() -> Node3D:
	var sheet := Node3D.new()
	var base := MoonBase.of(self)
	box(Vector3(0.3, 0.25, 0.0012), Vector3.ZERO, "#e8e2d0 r0.9", sheet)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.28, 0.21)
	var look := ShaderMaterial.new()
	look.shader = preload("lab_print.gdshader")
	look.set_shader_parameter(&"photo", _shot)
	look.set_shader_parameter(&"lines", 1.0)
	look.set_shader_parameter(&"dust", 0.0 if base != null and base.memory.has(MoonLabProbe.CLEAN) else 1.0)
	look.set_shader_parameter(&"seed", float(count))
	quad.material = look
	part(quad, Vector3(0, 0.013, 0.0012), sheet)
	words(_words, 0.0082, Vector3(0, -0.109, 0.0014), Color("26241f"), "typed", sheet)
	return sheet


## How many people were in the last picture, for tests.
func subjects() -> int:
	return _seen


func capture() -> Variant:
	return count


func restore(state: Variant) -> void:
	count = int(state)
