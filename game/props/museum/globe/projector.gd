class_name MuseumStars
extends Prop
## The star projector and its console: the sky over New York, for any hour and
## day. A and D move the hour, W and S the day, Q draws the figures and E runs
## the show.

const LATITUDE := 40.76
const LONGITUDE := -73.98
const ZONE := -5.0 # Hours from Greenwich.
const DATA := "res://game/props/museum/globe/stars.json"
const MIDDLE := Vector3(0, 1.55, 0)
const STEPS := 6 # Pieces in each line, so it bends with the walls.
const FIRST_DAY := 1767225600 # January 1, 2026, in seconds.
const SHOW: Array[String] = ["museum_globe/show_1", "museum_globe/show_2", "museum_globe/show_3", "museum_globe/show_4", "museum_globe/show_5"]
const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

## The room in floor coordinates: west, north, east, south, and its height.
@export var room: Array = [-20.0, -15.0, -4.0, -5.0, 3.8]

var on := false
var figures := false
## Days since the start of the year, with the hour as a fraction, by the clock.
var moment := 0.0
## Which line of the show is being spoken, or -1.
var scene := -1

var _station: PropStation
var _stars: ShaderMaterial
var _lines: ShaderMaterial
var _stars_node: MultiMeshInstance3D
var _lines_node: MeshInstance3D
var _head: Node3D
var _bulb: StandardMaterial3D
var _voice: Voice
var _motor: AudioStreamPlayer3D
var _switch: Interactable
var _strength := 0.0
var _figure_strength := 0.0
var _look := Vector2.ZERO
var _travel: Tween
var _said_at := -1.0


func _ready() -> void:
	remember()
	var now := Time.get_datetime_dict_from_system()
	moment = clampf((Time.get_unix_time_from_system() - Time.get_unix_time_from_datetime_dict(
			{"year": now.year, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0})) / 86400.0, 0.0, 364.0)
	moment = floorf(moment) + 21.0 / 24.0
	_make_head()
	_make_sky()
	_voice = Voice.add_to(self, MIDDLE)
	_voice.earshot = 18.0
	_voice.said.connect(_on_said)
	_motor = loop("loop_museum_projector", MIDDLE, -16.0, 9.0)
	_station = station("Use the star projector", "[A] [D]  Hour     [W] [S]  Day     [Q]  Figures     [E]  Start the show     Mouse  Look around",
			Vector3(0.75, 0.35, 0.45), Vector3(0, 1.0, 1.15), Vector3(0, 1.62, 1.75), Vector3(0, 3.0, -2.5))
	_station.field_of_view = 82.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_look = Vector2(0, 0.62)
		switch(true))
	_switch = handle("Turn on the stars", Vector3(0.16, 0.2, 0.3), Vector3(0.48, 0.98, 1.15), func(_player: Player) -> void:
		sound("museum_relay", Vector3(0.45, 1.0, 1.15))
		if on:
			end_show()
		switch(not on))
	_turn_sky()


func _process(delta: float) -> void:
	var push := _station.stick()
	if push != Vector2.ZERO and scene < 0:
		moment = wrapf(moment + push.x * delta * 2.5 / 24.0 - push.y * delta * 24.0, 0.0, 365.0)
		if push.y != 0.0 and push.x == 0.0:
			moment = floorf(moment) + fposmod(moment, 1.0)
		Captions.say(self, words_for(moment), 1.5)
	if on:
		_turn_sky()
	_motor.volume_db = -30.0 if push == Vector2.ZERO and scene < 0 else -18.0
	if _station.in_use():
		var eye := to_global(Vector3(0, 1.62, 1.75))
		_station.aim(Transform3D(Basis.from_euler(Vector3(_look.y, global_rotation.y + _look.x, 0)), eye))
	_strength = move_toward(_strength, 1.0 if on else 0.0, delta / 2.0)
	_figure_strength = move_toward(_figure_strength, 1.0 if figures else 0.0, delta / 1.2)
	_stars.set_shader_parameter("strength", _strength * 2.4)
	_lines.set_shader_parameter("strength", _strength * _figure_strength)
	_stars_node.visible = _strength > 0.0
	_lines_node.visible = _strength * _figure_strength > 0.0
	_bulb.emission_energy_multiplier = 3.0 * _strength
	if not on and _strength <= 0.0 and not _station.in_use():
		set_process(false)


func switch(to_on: bool) -> void:
	if on == to_on:
		return
	on = to_on
	set_process(true)
	_switch.prompt = "Turn off the stars" if on else "Turn on the stars"
	get_tree().call_group(&"museum_house_lights", &"dim", 0.12 if on else 1.0, 3.0)
	if on:
		_motor.play()
	else:
		_motor.stop()


func start_show() -> void:
	if scene >= 0:
		return
	switch(true)
	figures = false
	get_tree().call_group(&"museum_house_lights", &"dim", 0.0, 4.0)
	_play_scene(0)


func end_show() -> void:
	if scene < 0:
		return
	scene = -1
	if _travel != null:
		_travel.kill()
	_voice.quiet()
	figures = false
	get_tree().call_group(&"museum_house_lights", &"dim", 0.12, 4.0)


static func words_for(when: float) -> String:
	var date := Time.get_datetime_dict_from_unix_time(FIRST_DAY + int(floorf(when)) * 86400)
	var minutes := int(fposmod(when, 1.0) * 96.0) * 15
	var hour := floori(minutes / 60.0)
	return "%s %d, %d:%02d %s" % [MONTHS[date.month - 1], date.day, (hour + 11) % 12 + 1, minutes % 60, "AM" if hour < 12 else "PM"]


## Turns directions among the stars into east (x), up (y) and south (z).
static func sky_at(when: float) -> Basis:
	var days := FIRST_DAY / 86400.0 + 2440587.5 + when - ZONE / 24.0 - 2451545.0
	var overhead := deg_to_rad(fposmod(280.46062 + 360.98564737 * days + LONGITUDE, 360.0))
	var tilt := deg_to_rad(LATITUDE)
	return Basis(
			Vector3(-sin(overhead), cos(tilt) * cos(overhead), sin(tilt) * cos(overhead)),
			Vector3(cos(overhead), cos(tilt) * sin(overhead), sin(tilt) * sin(overhead)),
			Vector3(0, sin(tilt), -cos(tilt)))


## Where a star is among the others, from its right ascension and declination.
static func direction(right: float, up: float) -> Vector3:
	return Vector3(cos(deg_to_rad(up)) * cos(deg_to_rad(right)), cos(deg_to_rad(up)) * sin(deg_to_rad(right)), sin(deg_to_rad(up)))


func capture() -> Dictionary:
	return {"on": on, "figures": figures, "moment": moment}


func restore(state: Dictionary) -> void:
	figures = state.get("figures", false)
	moment = state.get("moment", moment)
	if state.get("on", false):
		FloorManager.when_complete(switch.bind(true))


func _turn_sky() -> void:
	var sky := sky_at(moment)
	_stars.set_shader_parameter("sky", sky)
	_lines.set_shader_parameter("sky", sky)
	# The machine itself turns about the pole, as the sky does.
	_head.basis = Basis(Vector3.RIGHT, -deg_to_rad(90.0 - LATITUDE)) * Basis(Vector3.UP, fposmod(moment * 366.25 / 365.25, 1.0) * TAU)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_look = Vector2(wrapf(_look.x - motion.x, -PI, PI), clampf(_look.y - motion.y, -0.6, 1.5))
	elif event.is_action_pressed(&"extra"):
		figures = not figures
		sound("museum_relay", Vector3(0, 1.0, 1.1), -8.0)
	elif event.is_action_pressed(&"interact"):
		sound("museum_relay", Vector3(0, 1.0, 1.1), -6.0, 0.9)
		if scene >= 0:
			end_show()
			_station.say_hint("[E]  Start the show")
		else:
			start_show()
			_station.say_hint("[E]  End the show")


func _play_scene(index: int) -> void:
	scene = index
	_voice.speak(SHOW[index])
	var night := floorf(moment)
	match index:
		0:
			_travel_to(night + 18.5 / 24.0, 6.0)
		1:
			_travel_to(night + 23.9 / 24.0, 14.0)
		2:
			figures = true
			_travel_to(night + 1.0 + 4.0 / 24.0, 14.0)
		3:
			figures = false
			_travel_to(night + 182.0 + 22.0 / 24.0, 14.0)
		4:
			_travel_to(night + 21.0 / 24.0, 14.0)


func _travel_to(when: float, seconds: float) -> void:
	if _travel != null:
		_travel.kill()
	_travel = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_travel.tween_property(self, "moment", when, seconds)


func _on_said(line: String) -> void:
	if scene < 0 or line != SHOW[scene]:
		return
	if scene + 1 < SHOW.size():
		_play_scene(scene + 1)
	else:
		moment = wrapf(moment, 0.0, 365.0)
		end_show()


func _make_head() -> void:
	var frame := pivot(MIDDLE)
	_head = pivot(Vector3.ZERO, frame)
	_bulb = Blocks.paint("#fff0d0 g3").duplicate() as StandardMaterial3D
	_bulb.emission_energy_multiplier = 0.0
	var tools: Dictionary[String, SurfaceTool] = {}
	var dots := SurfaceTool.new()
	dots.begin(Mesh.PRIMITIVE_TRIANGLES)
	dots.set_material(_bulb)
	var add := func(material: String, mesh: Mesh, at: Transform3D) -> void:
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(Blocks.material(material))
		tools[material].append_from(Shapes.loose(mesh), 0, at)
	var lens := Shapes.sphere(Vector3.ONE * 0.034, null, 8)
	for end: float in [-1.0, 1.0]:
		var at := Vector3(0, 0.33 * end, 0)
		add.call("#14171a r0.35 m0.4", Shapes.sphere(Vector3.ONE * 0.4, null), Transform3D(Basis.IDENTITY, at))
		for i: int in 40: # Evenly over the ball.
			var up := 1.0 - 2.0 * (i + 0.5) / 40.0
			var around := i * 2.39996
			var way := Vector3(sqrt(1.0 - up * up) * cos(around), up, sqrt(1.0 - up * up) * sin(around))
			if way.y * end > -0.8:
				dots.append_from(Shapes.loose(lens), 0, Transform3D(Basis.IDENTITY, at + way * 0.196))
	for i: int in 8:
		var angle := TAU * i / 8.0
		add.call("museum_brass", Shapes.tube(PackedVector3Array([Vector3(cos(angle) * 0.11, -0.2, sin(angle) * 0.11),
				Vector3(cos(angle) * 0.11, 0.2, sin(angle) * 0.11)]), 0.008, null, 6), Transform3D.IDENTITY)
	add.call("museum_brass", Blocks.cylinder_mesh(Vector3(0.3, 0.03, 0.3), "museum_brass"), Transform3D.IDENTITY)
	for material: String in tools:
		part(tools[material].commit(), Vector3.ZERO, _head)
	part(dots.commit(), Vector3.ZERO, _head)


func _make_sky() -> void:
	var data := Building.read_json(DATA)
	var from := Vector3(position.x, 0, position.z) + MIDDLE
	var low := Vector3(room[0], 0, room[1]) - from
	var high := Vector3(room[2], room[4], room[3]) - from
	low.x += 0.15
	low.z += 0.15
	high.x -= 0.1
	high.z -= 0.1
	_stars = _material("stars", low, high)
	_lines = _material("lines", low, high)
	var quad := QuadMesh.new()
	quad.material = _stars
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = (data.stars as Array).size()
	for i: int in many.instance_count:
		var star: Array = data.stars[i]
		var way := direction(star[0], star[1])
		var strength := clampf(pow(10.0, -0.17 * (float(star[2]) - 1.0)), 0.16, 1.7)
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(way.x, way.y, way.z, 0.014 + 0.045 * strength))
		var warm := clampf((float(star[3]) + 0.2) / 1.8, 0.0, 1.0)
		many.set_instance_color(i, Color(0.68, 0.8, 1.0).lerp(Color(1.0, 0.72, 0.45), warm) * (0.3 + 0.7 * minf(strength, 1.0)))
	_stars_node = MultiMeshInstance3D.new()
	_stars_node.name = "Stars"
	_stars_node.multimesh = many
	_hang(_stars_node, low, high)
	var strokes := SurfaceTool.new()
	strokes.begin(Mesh.PRIMITIVE_LINES)
	strokes.set_material(_lines)
	for line: Array in data.lines:
		var start := direction(line[0], line[1])
		var end := direction(line[2], line[3])
		for step: int in STEPS:
			for share: float in [step / float(STEPS), (step + 1) / float(STEPS)]:
				# Stop short of each star, as printed charts do.
				strokes.set_normal(start.slerp(end, lerpf(0.08, 0.92, share)))
				strokes.add_vertex(Vector3.ZERO)
	_lines_node = MeshInstance3D.new()
	_lines_node.name = "Figures"
	_lines_node.mesh = strokes.commit()
	_hang(_lines_node, low, high)


func _material(id: String, low: Vector3, high: Vector3) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/museum/globe/%s.gdshader" % id) as Shader
	made.set_shader_parameter("low", low)
	made.set_shader_parameter("high", high)
	return made


func _hang(node: GeometryInstance3D, low: Vector3, high: Vector3) -> void:
	node.position = MIDDLE
	node.custom_aabb = AABB(low, high - low)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visible = false
	add_child(node)
