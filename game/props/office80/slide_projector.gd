extends Prop
## A carousel projector on a cart, showing "Welcome to Vesper Mutual". A tape on
## the cassette deck reads each slide and beeps to change it.
##
## The lens is at LENS, facing +Z. Put a screen 3.5 m from the lens, facing back:
## the picture then just fills it. `aim_report` says how well they line up.

const LENS := Vector3(-0.12, 0.9, 0.2)
const THROW := 3.5 # Meters from lens to screen at which the picture fits it.
const PICTURE := Vector2(1.71, 1.14)
const REACH := 9.0
const SWING := 14.0 # Degrees the lens can turn toward its screen.
const SCREENS := &"office80_projector_screen"
const DROP_SECONDS := 0.42

## Start by itself when the player comes this near, or 0 for never.
@export var greets_within := 0.0

var on := false
var slide := -1
var focus := 0.0
var paused := false

var _screen: Node3D
var _level := 0.0
var _shutter := 0.0
var _settle := 0.0
var _heat := 0.0
var _changing := false
var _view: SubViewport
var _page: Office80Slide
var _tray: Node3D
var _spools: Array[Node3D] = []
var _nose: Node3D
var _glow: OmniLight3D
var _beam: ShaderMaterial
var _drop: Tween
var _motes: ShaderMaterial
var _beam_parts: Array[GeometryInstance3D] = []
var _size := PICTURE
var _fan: AudioStreamPlayer3D
var _voice: Voice
var _power: Interactable
var _remote: PropStation
var _lamp_button: Node3D
var _turn := 0 # Counts slide changes, so that a late callback can tell it is late.


func _ready() -> void:
	_make_parts()
	_fan = loop("loop_office80_projector_fan", LENS, -13.0, 12.0)
	_voice = Voice.add_to(self, Vector3(0.17, 0.4, 0.1), -2.0)
	_voice.said.connect(_on_said)
	_view = SubViewport.new()
	_view.size = Office80Slide.PIXELS
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_view)
	add_child(_view)
	_power = handle("Turn on the projector", Vector3(0.3, 0.17, 0.3), Vector3(-0.12, 0.92, -0.03), func(_p: Player) -> void: switch(not on))
	_remote = station("Pick up the remote", "", Vector3(0.14, 0.06, 0.12), Vector3(0.2, 0.86, 0.17), Vector3(0.05, 1.42, -0.55), Vector3(0, 1.4, 3.5))
	_remote.field_of_view = 44.0
	_remote.began.connect(_begin)
	_remote.finished.connect(func() -> void: paused = false)
	_remote.pressed.connect(_on_pressed)
	set_process(false)
	if greets_within > 0.0:
		var near := Area3D.new()
		near.collision_layer = 0
		near.collision_mask = 2 | 1
		Blocks.add_shape(near, "Shape", Vector3(greets_within * 2, 2.4, greets_within * 2), Vector3(0, 1.2, 0))
		add_child(near)
		near.body_entered.connect(func(body: Node3D) -> void:
			if body is Player and not on:
				near.set_deferred(&"monitoring", false)
				switch(true))


func _make_parts() -> void:
	_tray = pivot(Vector3(-0.12, 0.955, -0.03))
	lathe([Vector2(0.05, 0), Vector2(0.128, 0), Vector2(0.132, 0.004), Vector2(0.132, 0.012), Vector2(0.126, 0.016), Vector2(0.05, 0.016)], Vector3.ZERO, "#1a1816 r0.4", _tray)
	lathe([Vector2(0.05, 0.016), Vector2(0.058, 0.016), Vector2(0.058, 0.052), Vector2(0.05, 0.056), Vector2(0, 0.056)], Vector3.ZERO, "#1a1816 r0.4", _tray)
	var mounts := MultiMesh.new()
	mounts.transform_format = MultiMesh.TRANSFORM_3D
	mounts.mesh = Blocks.box_mesh(Vector3(0.0018, 0.05, 0.05), "#ece6d4 r0.8")
	mounts.instance_count = 60
	for i: int in 60:
		var turn := Basis(Vector3.UP, TAU * i / 80.0)
		mounts.set_instance_transform(i, Transform3D(turn, turn * Vector3(0, 0.031, 0.093)))
	var ring := MultiMeshInstance3D.new()
	ring.multimesh = mounts
	ring.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_tray.add_child(ring)
	lathe([Vector2(0.126, 0.014), Vector2(0.131, 0.014), Vector2(0.131, 0.036), Vector2(0.126, 0.036)], Vector3.ZERO, "#5a4a3c r0.2 a0.45", _tray)
	_star_on(_tray, Vector3(0, 0.0565, 0))
	_nose = pivot(LENS - Vector3(0, 0, 0.09))
	var barrel := lathe([Vector2(0.026, 0), Vector2(0.03, 0.004), Vector2(0.03, 0.05), Vector2(0.035, 0.054), Vector2(0.035, 0.082), Vector2(0.031, 0.09), Vector2(0.026, 0.086), Vector2(0.024, 0.07), Vector2(0, 0.07)], Vector3.ZERO, "#14120f r0.35", _nose)
	barrel.rotation.x = PI / 2
	var glass := part(Shapes.sphere(Vector3(0.05, 0.05, 0.012), Blocks.material("#6a86a0 r0.05 m1")), Vector3(0, 0, 0.074), _nose)
	glass.name = "Glass"
	_glow = lamp(LENS + Vector3(0, 0.02, 0.06), Color("ffdca8"), 0.0, 1.4)
	for i: int in 2:
		var spool := pivot(Vector3(0.147 + i * 0.046, 0.8925, -0.085))
		_spools.append(spool)
		for tooth: int in 3:
			box(Vector3(0.0035, 0.002, 0.016), Vector3.ZERO, "#1a1816 r0.5", spool).rotation.y = TAU * tooth / 6
	words("LUMASCAN 80", 0.013, Vector3(-0.17, 0.866, 0.1065), Color("ece6d4"), "round").visibility_range_end = 4.0
	var label := words("WELCOME TO V.M.\nTAPE 1 OF 1", 0.009, Vector3(0.17, 0.8915, -0.055), Color("3a2c22"), "typed")
	label.rotation.x = -PI / 2
	label.visibility_range_end = 3.0
	words("ORIENTATION\n1 - 18", 0.013, Vector3(-0.14, 0.356, 0.1385), Color("2a2622"), "typed").visibility_range_end = 4.0
	_lamp_button = pivot(Vector3(-0.03, 0.88, 0.113))
	rounded(Vector3(0.026, 0.018, 0.012), 0.003, Vector3.ZERO, "#b5562a r0.4", _lamp_button)
	# The remote, and the wire that keeps it from being lost.
	rounded(Vector3(0.045, 0.022, 0.1), 0.007, Vector3(0.2, 0.842, 0.175), "#1a1816 r0.4")
	for i: int in 3:
		rounded(Vector3(0.024, 0.006, 0.018), 0.002, Vector3(0.2, 0.8545, 0.145 + i * 0.027), ["#3f8a5c r0.4", "#b5562a r0.4", "#cfc4a8 r0.4"][i])
	tube([Vector3(0.2, 0.84, 0.125), Vector3(0.17, 0.832, 0.11), Vector3(0.08, 0.832, 0.14), Vector3(0.035, 0.832, 0.1), Vector3(0.02, 0.85, 0.03)], 0.0025, "#1a1816 r0.5")


func _star_on(parent: Node3D, at: Vector3) -> void:
	var points := PackedVector2Array()
	for i: int in 8:
		points.append(Vector2(0, 0.034 if i % 2 == 0 else 0.009).rotated(TAU * i / 8))
	var star := part(Shapes.prism(points, 0.001, Blocks.material("#c79a34 r0.5")), at, parent)
	star.rotation.x = -PI / 2


# Aiming

func screen() -> Node3D:
	var best: Node3D = null
	var nearest := REACH
	for found: Node in get_tree().get_nodes_in_group(SCREENS):
		var away := to_local((found as Node3D).call(&"middle")) - LENS
		if away.z > 0.3 and away.length() < nearest and absf(rad_to_deg(atan2(away.x, away.z))) < 40.0:
			nearest = away.length()
			best = found as Node3D
	return best


## For whoever places the two: meters to the screen, how many degrees it is off
## to the side, how wide the picture is, and whether that will do.
func aim_report() -> Dictionary:
	var found := screen()
	if found == null:
		return {"screen": false, "good": false}
	var away := to_local(found.call(&"middle") as Vector3) - LENS
	var side := rad_to_deg(atan2(away.x, away.z))
	var faces := (global_position - found.global_position).normalized().dot(found.global_basis.z)
	return {"screen": true, "distance": away.length(), "degrees": side, "width": PICTURE.x * away.length() / THROW,
			"good": absf(side) <= SWING and absf(away.length() - THROW) < 0.8 and faces > 0.9}


func _aim() -> void:
	_screen = screen()
	for old: GeometryInstance3D in _beam_parts:
		old.queue_free()
	_beam_parts.clear()
	if _screen == null:
		return
	var target := to_local(_screen.call(&"middle") as Vector3)
	var away := target - LENS
	_nose.rotation = Vector3(-atan2(away.y, Vector2(away.x, away.z).length()), clampf(atan2(away.x, away.z), -deg_to_rad(SWING), deg_to_rad(SWING)), 0)
	_size = PICTURE * away.length() / THROW
	var side := global_basis.inverse() * _screen.global_basis.x * minf(_size.x, 1.8) / 2.0
	var up := global_basis.inverse() * _screen.global_basis.y * minf(_size.y, 1.27) / 2.0
	var corners: Array[Vector3] = [target - side - up, target + side - up, target - side + up, target + side + up]
	_beam = ShaderMaterial.new()
	_beam.shader = load("res://game/props/office80/beam.gdshader")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_beam)
	for layer: float in [0.12, 0.24, 0.36, 0.48, 0.6, 0.7, 0.8, 0.88, 0.95, 1.0]:
		var rim: Array[Vector3] = []
		for i: int in [0, 1, 3, 2]:
			rim.append(target.lerp(corners[i], layer))
		for i: int in 4:
			const STEPS := 6
			for step: int in STEPS:
				var near := pow(float(step) / STEPS, 1.6)
				var far := pow(float(step + 1) / STEPS, 1.6)
				var a := rim[i]
				var b := rim[(i + 1) % 4]
				for corner: Array in [[a, near], [b, near], [b, far], [a, near], [b, far], [a, far]]:
					tool.set_uv(Vector2(0, corner[1]))
					tool.add_vertex(LENS.lerp(corner[0], corner[1]))
	var cone := MeshInstance3D.new()
	cone.mesh = tool.commit()
	add_child(cone)
	_motes = _beam.duplicate() as ShaderMaterial
	_motes.set_shader_parameter(&"dust", true)
	_motes.set_shader_parameter(&"lens", LENS)
	for i: int in 4:
		_motes.set_shader_parameter(["corner_a", "corner_b", "corner_c", "corner_d"][i], corners[i])
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.0055
	speck.material = _motes
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = speck
	many.instance_count = 260
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	var cloud := MultiMeshInstance3D.new()
	cloud.multimesh = many
	cloud.custom_aabb = AABB(LENS, Vector3.ZERO).expand(corners[0]).expand(corners[1]).expand(corners[2]).expand(corners[3])
	add_child(cloud)
	_beam_parts = [cone, cloud]
	for made: GeometryInstance3D in _beam_parts:
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		made.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


# The show

func switch(to: bool) -> void:
	if on == to:
		return
	on = to
	_turn += 1
	sound("office80_projector_switch", LENS, -5.0, 1.0 if on else 0.85)
	_lamp_button.rotation.x = 0.35 if on else 0.0
	_power.prompt = "Turn off the projector" if on else "Turn on the projector"
	if on:
		_aim()
		_fan.play()
		set_process(true)
		slide = -1
		_shutter = 0.0
		paused = false
		_heat = 0.0
		fact("office80_slides")
		var turn := _turn
		get_tree().create_timer(1.3, false).timeout.connect(func() -> void:
			if turn == _turn and on:
				step(1))
	else:
		_voice.quiet()
		if _drop != null:
			_drop.kill()
		_changing = false


## Moves the tray one slot. The show ends after the last slide.
func step(by: int, beep := false) -> void:
	if not on or _changing:
		return
	var next := slide + by
	if next < 0 or slide >= Office80Slide.slides().size() and by > 0:
		return
	_voice.quiet()
	_changing = true
	_turn += 1
	var turn := _turn
	var last := Office80Slide.slides().size()
	if beep:
		sound("office80_slide_beep", Vector3(0.17, 0.4, 0.1), -15.0)
	var tween := create_tween()
	_drop = tween
	if beep:
		tween.tween_interval(0.45)
	tween.tween_callback(func() -> void: sound("office80_slide_change", Vector3(-0.12, 0.92, 0.0), -4.0))
	tween.tween_property(self, "_shutter", 0.0, 0.07)
	tween.tween_callback(func() -> void:
		slide = mini(next, last)
		_draw_slide())
	var tray := create_tween()
	tray.tween_interval(0.6 if beep else 0.15)
	tray.tween_property(_tray, "rotation:y", _tray.rotation.y - by * TAU / 80.0, 0.16).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(DROP_SECONDS)
	tween.tween_callback(func() -> void:
		_settle = 1.0
		_heat = 0.0)
	tween.tween_property(self, "_shutter", 1.0, 0.06)
	tween.tween_callback(func() -> void:
		_changing = false
		if turn == _turn:
			_speak())


func _draw_slide() -> void:
	if _page != null:
		_view.remove_child(_page)
		_page.queue_free()
		_page = null
	if slide < Office80Slide.slides().size():
		_page = Office80Slide.new(slide)
		_view.add_child(_page)
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _speak() -> void:
	var slides := Office80Slide.slides()
	if slide >= slides.size():
		# White light, the fan, and then it turns itself off.
		Facts.put("office80.slides_seen")
		var turn := _turn
		get_tree().create_timer(7.0, false).timeout.connect(func() -> void:
			if turn == _turn and on:
				switch(false))
		return
	_voice.speak("office80_film/" + String(slides[slide].voice))


func _on_said(_id: String) -> void:
	var turn := _turn
	get_tree().create_timer(1.1, false).timeout.connect(func() -> void:
		if turn == _turn and on and not paused:
			step(1, true))


func _begin() -> void:
	if not on:
		switch(true)
	var target := to_local(_screen.call(&"middle") as Vector3) if _screen != null else Vector3(0, 1.4, THROW)
	var eye := Vector3(0.1, 1.45, -0.5)
	_remote.view.transform = Transform3D(Basis.looking_at(target - eye), eye - _remote.position)
	_describe()


func _describe() -> void:
	_remote.say_hint("[A]  Back   [D]  Forward   [Q] [E]  Focus   [Space]  " + ("Go on" if paused else "Hold"))


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventKey and event.is_echo():
		return
	if event.is_action_pressed(&"right"):
		step(1)
	elif event.is_action_pressed(&"left"):
		step(-1)
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode in [KEY_Q, KEY_E]:
		focus = clampf(focus + (0.12 if (event as InputEventKey).physical_keycode == KEY_E else -0.12), -1.0, 1.0)
		if absf(focus) < 0.05:
			focus = 0.0
		sound("office80_reader_switch", Vector3(0.2, 0.85, 0.17), -14.0, 1.4)
	elif event.is_action_pressed(&"fire") and _remote.is_held():
		paused = not paused
		sound("office80_reader_switch", Vector3(0.2, 0.85, 0.17), -12.0, 1.2)
		if not paused and not _voice.is_speaking() and not _changing:
			step(1)
		_describe()


func _process(delta: float) -> void:
	_level = move_toward(_level, 1.0 if on else 0.0, delta * (1.4 if on else 3.5))
	# A slide drops, bounces, and as it warms up it bows a little out of focus.
	_settle = move_toward(_settle, 0.0, delta * 3.0)
	_heat += delta
	var pop := 0.18 * smoothstep(3.0, 3.35, _heat) * (1.0 - smoothstep(3.5, 4.3, _heat))
	var blur := absf(focus + pop + _settle * 0.5) * 0.02
	var drop := _settle * _settle * -0.03 * cos(_settle * 9.0)
	var slides := Office80Slide.slides()
	var showing := slide >= 0 and slide < slides.size()
	var tone := Color(1.0, 0.92, 0.8)
	if showing:
		tone = Color(String(slides[slide].sky[1])).lerp(Color(1, 0.86, 0.68), 0.45)
	var light := _level * (0.985 + 0.015 * sin(Time.get_ticks_msec() * 0.05))
	if _screen != null:
		_screen.call(&"throw", _view.get_texture() if showing else null, _size, light, _shutter if slide >= 0 else 1.0, blur, drop, tone)
	if _beam != null:
		var haze := light * (0.1 + 0.9 * (_shutter if slide >= 0 else 1.0))
		for material: ShaderMaterial in [_beam, _motes]:
			material.set_shader_parameter(&"level", haze)
			material.set_shader_parameter(&"tint", tone.lerp(Color(1, 0.93, 0.8), 0.65))
	_glow.light_energy = 0.5 * light
	if _voice.is_speaking():
		for spool: Node3D in _spools:
			spool.rotation.y -= delta * 2.4
	if not on and _level <= 0.0:
		_fan.stop()
		if _screen != null:
			_screen.call(&"dark")
		for old: GeometryInstance3D in _beam_parts:
			old.queue_free()
		_beam_parts.clear()
		_beam = null
		slide = -1
		_draw_slide_away()
		set_process(false)


func _draw_slide_away() -> void:
	if _page != null:
		_page.queue_free()
		_page = null
	create_tween().tween_property(_tray, "rotation:y", 0.0, 1.2)
