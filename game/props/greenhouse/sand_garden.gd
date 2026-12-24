extends Prop
## A tray of sand with three stones, two rakes and a stick. What is drawn in the
## sand stays, and now and then there is something in it the player did not draw.

## Meters of sand, and dots of its height picture.
const SAND := Vector2(2.04, 1.12)
const DOTS := Vector2i(768, 422)
const DOTS_PER_METER := 376.47
const MIDDLE := Vector3(0, 0.415, 0.05)
const EYE := Vector3(0, 2.06, 0.45)
const FLAT := 128
## Most the picture may take up in the save.
const MOST_BYTES := 42000
const START := "res://game/props/greenhouse/sand_start.png"
## Across, then along the tray, then the radii of the stone and its height.
const STONES: Array[Array] = [
	[Vector2(-0.46, -0.1), Vector2(0.17, 0.13), 0.15],
	[Vector2(0.45, 0.16), Vector2(0.115, 0.095), 0.085],
	[Vector2(0.67, -0.24), Vector2(0.07, 0.062), 0.05],
]
## Name, half its width in meters and how many teeth.
const TOOLS: Array[Array] = [["Wide rake", 0.128, 8], ["Narrow rake", 0.05, 4], ["Stick", 0.011, 1]]
const TOE := 3
const REST: Array[Vector3] = [Vector3(-0.86, 0.455, -0.6), Vector3(0.08, 0.455, -0.6), Vector3(0.36, 0.4365, -0.662)]
## How far each leans over to lie flat, in degrees.
const LEANS: Array[float] = [31.0, 31.0, 58.0]
const SMOOTH_SECONDS := 1.6

var tool := 0
var smoothing := false

var _heights := PackedByteArray()
var _texture: ImageTexture
var _material: ShaderMaterial
var _station: PropStation
var _tools: Array[Node3D] = []
## Height across each tool, and how much of the old sand it moves, by half dots.
var _shapes: Array[PackedFloat32Array] = []
var _weights: Array[PackedFloat32Array] = []
var _scrape: AudioStreamPlayer3D
var _at := Vector2(0, 0.45)
var _goal := Vector2(0, 0.45)
var _angle := 0.0
var _lift := 1.0
var _fresh := true
var _loud := 0.0
## The button that started the station must be let go before it draws.
var _armed := false
var _changed := false
var _packed := ""
var _visit := 0


func _ready() -> void:
	remember()
	for row: Array in TOOLS:
		_cut(row[1], row[2])
	_cut(0.0045, 1)
	_heights = (load(START) as Texture2D).get_image().get_data() if ResourceLoader.exists(START) else _flat()
	_material = ShaderMaterial.new()
	_material.shader = load("res://game/props/greenhouse/sand.gdshader") as Shader
	_material.set_shader_parameter(&"size", SAND)
	_texture = ImageTexture.create_from_image(_image())
	_material.set_shader_parameter(&"heights", _texture)
	var plane := PlaneMesh.new()
	plane.size = SAND
	plane.material = _material
	part(plane, MIDDLE)
	for i: int in STONES.size():
		var spot: Vector2 = STONES[i][0]
		var radii: Vector2 = STONES[i][1]
		var tall: float = STONES[i][2]
		var mesh := StudyKit.stone(Vector3(radii.x, tall, radii.y) * 1.02, 31 + i * 7, Color("5d615f"), Color("4a622c"), 0.36 - 0.1 * i)
		part(mesh, MIDDLE + Vector3(spot.x, 0, spot.y))
		Blocks.add_shape(self, "Stone%d" % i, Vector3(radii.x * 1.5, tall, radii.y * 1.5), MIDDLE + Vector3(spot.x, tall / 2.0, spot.y))
	for i: int in TOOLS.size():
		_tools.append(_make_tool(i))
	_put_back()
	_station = station("Rake the sand", "[Mouse]  Hold to draw     [A] [D]  Change rake     [Q]  Smooth the sand",
			Vector3(2.1, 0.34, 1.3), Vector3(0, 0.44, 0), EYE, MIDDLE)
	_station.field_of_view = 50.0
	_station.wants_mouse = true
	_station.began.connect(_take_up)
	_station.finished.connect(_put_down)
	_station.pressed.connect(_on_pressed)
	_scrape = loop("loop_greenhouse_rake", MIDDLE, -60.0)
	set_process(false)
	FloorManager.when_complete(_while_away) # After the saved sand is back.


func capture() -> Dictionary:
	if _changed or _packed.is_empty():
		_packed = Marshalls.raw_to_base64(_pack())
		_changed = false
	return {"sand": _packed, "visit": _visit, "tool": tool}


func restore(state: Dictionary) -> void:
	tool = clampi(int(state.get("tool", 0)), 0, TOOLS.size() - 1)
	_visit = int(state.get("visit", 0))
	_packed = String(state.get("sand", ""))
	var image := Image.new()
	if _packed.is_empty() or image.load_webp_from_buffer(Marshalls.base64_to_raw(_packed)) != OK:
		return
	if image.get_size() != DOTS:
		image.resize(DOTS.x, DOTS.y, Image.INTERPOLATE_CUBIC)
	image.convert(Image.FORMAT_L8)
	_heights = image.get_data()
	_show()


## The height of the sand at a place from its middle, from -1 to 1.
func height_at(place: Vector2) -> float:
	var dot := Vector2i((place / SAND + Vector2.ONE * 0.5) * Vector2(DOTS)).clamp(Vector2i.ZERO, DOTS - Vector2i.ONE)
	return (_heights[dot.y * DOTS.x + dot.x] - FLAT) / 127.0


## Draws along a path with one of the tools.
func draw_path(path: PackedVector2Array, with := tool) -> void:
	_fresh = true
	for i: int in path.size() - 1:
		_drag(path[i], path[i + 1], with)
	_show()


func change_tool(step: int) -> void:
	_lay(tool)
	tool = posmod(tool + step, TOOLS.size())
	_fresh = true
	sound("greenhouse_lens", MIDDLE, -24.0, 0.6)
	_station.say_hint("%s     [Mouse]  Hold to draw     [A] [D]  Change rake     [Q]  Smooth the sand" % TOOLS[tool][0])


func smooth() -> void:
	if smoothing:
		return
	smoothing = true
	sound("greenhouse_sand_smooth", MIDDLE, -10.0)
	var tween := create_tween()
	tween.tween_method(func(part: float) -> void: _material.set_shader_parameter(&"smoothed", part), 0.0, 1.0, SMOOTH_SECONDS)
	tween.tween_callback(func() -> void:
		smoothing = false
		_heights = _flat()
		_show()
		_material.set_shader_parameter(&"smoothed", 0.0))


func _take_up() -> void:
	StudyKit.hide_arrow()
	_armed = false
	_scrape.play()
	_loud = 0.0
	_lift = 1.0
	_fresh = true
	set_process(true)


func _put_down() -> void:
	_scrape.stop()
	_put_back()
	set_process(false)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouse:
		var ray := StudyKit.pointer(self, (event as InputEventMouse).position)
		if ray[1].y < -0.01:
			var hit := ray[0] + ray[1] * ((MIDDLE.y - ray[0].y) / ray[1].y) - MIDDLE
			_goal = Vector2(hit.x, hit.z)
	elif event is InputEventKey and (event as InputEventKey).physical_keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		pass # Arrows move the rake, in _process.
	elif event.is_action_pressed(&"right"):
		change_tool(1)
	elif event.is_action_pressed(&"left"):
		change_tool(-1)
	elif event.is_action_pressed(&"extra"):
		smooth()


func _process(delta: float) -> void:
	var arrows := Vector2(
			float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	arrows += Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	_goal += arrows.limit_length() * delta * 0.45
	var clicked := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_armed = _armed or not clicked
	var held := (_station.is_held() or (clicked and _armed)) and not smoothing
	_lift = move_toward(_lift, 0.0 if held else 1.0, delta * 7.0)
	var before := _at
	var wanted := _keep_clear(_goal, TOOLS[tool][1])
	_at = _keep_clear(_at.lerp(wanted, 1.0 - exp(-(16.0 if held else 24.0) * delta)), TOOLS[tool][1])
	var speed := before.distance_to(_at) / maxf(delta, 0.001)
	if held and _lift < 0.5:
		if before != _at:
			_drag(before, _at, tool)
			_show()
	else:
		_fresh = true
		_angle = lerp_angle(_angle, _nearest_turn(0.0), 1.0 - exp(-5.0 * delta))
	_loud = lerpf(_loud, clampf(speed * 1.4, 0.0, 1.0) if held else 0.0, 1.0 - exp(-14.0 * delta))
	_scrape.volume_db = linear_to_db(maxf(_loud, 0.0001)) - [6.0, 9.0, 14.0][tool]
	_scrape.pitch_scale = [0.85, 1.05, 1.35][tool] + 0.25 * _loud
	var hand := _tools[tool]
	var goal := MIDDLE + Vector3(_at.x, 0.002 + 0.045 * _lift, _at.y)
	hand.position = hand.position.lerp(goal, 1.0 - exp(-40.0 * delta)) if hand.position.distance_to(goal) < 0.4 else goal
	hand.basis = Basis(Vector3.UP, -_angle)


## Keeps the whole width of a tool in the tray and off the stones, so pushing
## against a stone and going round it draws a ring.
func _keep_clear(place: Vector2, half_wide: float) -> Vector2:
	for stone: Array in STONES:
		var from := place - (stone[0] as Vector2)
		var room: Vector2 = stone[1] + Vector2.ONE * (half_wide + 0.008)
		var part := (from / room).length()
		if part < 1.0:
			from = from / part if part > 0.001 else Vector2(0, room.y)
			place = stone[0] + from
	# Along an edge a rake may go right up to it, with its own width across.
	var side := Vector2.from_angle(_angle).abs() * half_wide
	var most := SAND / 2.0 - side.max(Vector2.ONE * 0.012)
	return place.clamp(-most, most)


## The turn nearest to the present one that lies along the same line.
func _nearest_turn(wanted: float) -> float:
	return _angle + wrapf(wanted - _angle, -PI / 2.0, PI / 2.0)


## Pulls a tool from one place to another, turning it across its way.
func _drag(from: Vector2, to: Vector2, with: int) -> void:
	var way := to - from
	var far := way.length()
	if far < 0.00001:
		return
	var wanted := way.angle() + PI / 2.0
	if _fresh:
		if far < 0.0015: # Too short to tell which way it goes.
			_at = from
			return
		_angle = _nearest_turn(wanted)
		_fresh = false
	var steps := maxi(ceili(far * DOTS_PER_METER / 2.5), 1)
	var hold := 1.0 - exp(-far / steps / 0.03)
	for i: int in steps:
		_angle = lerpf(_angle, _nearest_turn(wanted), hold)
		_press(from + way * (float(i + 1) / steps), _angle, with, 2.2)


## Prints one line across: `along` is half its thickness in dots.
func _press(place: Vector2, angle: float, with: int, along: float) -> void:
	var center := (place / SAND + Vector2.ONE * 0.5) * Vector2(DOTS) - Vector2.ONE * 0.5
	var side := Vector2.from_angle(angle)
	var shape := _shapes[with]
	var weight := _weights[with]
	var half_wide := (shape.size() - 1) / 4.0
	var steep := absf(side.y) > absf(side.x)
	var run := side.y if steep else side.x
	var rise := (side.x if steep else side.y) / run
	var middle := center.y if steep else center.x
	var other := center.x if steep else center.y
	var limit := DOTS.y if steep else DOTS.x
	var other_limit := DOTS.x if steep else DOTS.y
	var reach := half_wide * absf(run)
	var thick := along / absf(run)
	for i: int in range(maxi(ceili(middle - reach), 0), mini(floori(middle + reach), limit - 1) + 1):
		var line := other + (i - middle) * rise
		for j: int in range(maxi(ceili(line - thick), 0), mini(floori(line + thick), other_limit - 1) + 1):
			var across := (i - middle) * run + (j - other) * (side.x if steep else side.y)
			var slot := roundi((across + half_wide) * 2.0)
			if slot < 0 or slot >= shape.size():
				continue
			var dot := i * DOTS.x + j if steep else j * DOTS.x + i
			_heights[dot] = int(lerpf(_heights[dot], shape[slot], weight[slot]))


## Works out the grooves a tool leaves.
func _cut(half_wide: float, teeth: int) -> void:
	var shape := PackedFloat32Array()
	var weight := PackedFloat32Array()
	var margin := 0.006 # Sand pushed up along both sides.
	var slots := ceili((half_wide + margin) * DOTS_PER_METER * 4.0) | 1
	for i: int in slots:
		var across := absf(float(i) / (slots - 1) - 0.5) * 2.0 * (half_wide + margin)
		var offset := (float(i) / (slots - 1) - 0.5) * 2.0 * (half_wide + margin)
		var height := 0.0
		if teeth > 1:
			var wave := cos((offset / (half_wide * 2.0) + 0.5) * teeth * TAU)
			height = 0.88 * (signf(wave) * pow(absf(wave), 0.85) if across < half_wide else 1.0 - (across - half_wide) / margin)
		else:
			height = -0.95 * cos(minf(across / half_wide, 1.0) * PI / 2.0) if across < half_wide else 0.55 * sin(PI * (across - half_wide) / margin)
		shape.append(FLAT + 120.0 * height)
		weight.append(1.0 - smoothstep(half_wide, half_wide + margin, across))
	_shapes.append(shape)
	_weights.append(weight)


## On some visits the sand has a line or a trail nobody owns up to.
func _while_away() -> void:
	if not is_inside_tree():
		return
	var visits := Garden.of(self).visits
	if _visit > 0 and visits > _visit:
		var chance := RandomNumberGenerator.new()
		chance.seed = visits * 977
		if chance.randf() < 0.6:
			if chance.randf() < 0.6:
				_walk_across(chance)
			else:
				_one_more_line(chance)
	_visit = maxi(_visit, visits)


## Small three-toed prints that set out from the edge and stop halfway.
func _walk_across(chance: RandomNumberGenerator) -> void:
	var place := Vector2(-0.95 if chance.randf() < 0.5 else 0.95, chance.randf_range(-0.1, 0.4))
	var heading := 0.0 if place.x < 0.0 else PI
	for i: int in chance.randi_range(11, 17):
		heading += chance.randf_range(-0.2, 0.2)
		for stone: Array in STONES: # Around the stones.
			var from := place - (stone[0] as Vector2)
			if from.length() < (stone[1] as Vector2).x + 0.13:
				heading = lerp_angle(heading, from.angle(), 0.4)
		place += Vector2.from_angle(heading) * 0.052
		var foot := place + Vector2.from_angle(heading + PI / 2.0) * (0.013 if i % 2 == 0 else -0.013)
		for toe: float in [-0.55, 0.0, 0.55, PI]:
			var long := 0.012 if toe == PI else 0.024
			draw_path([foot, foot + Vector2.from_angle(heading + toe) * long], TOE)


## One slow curve past a stone, by a steady hand.
func _one_more_line(chance: RandomNumberGenerator) -> void:
	var stone: Array = STONES[chance.randi_range(0, 2)]
	var start := chance.randf() * TAU
	var path := PackedVector2Array()
	for i: int in 40:
		var turn := start + i * 0.11
		path.append((stone[0] as Vector2) + Vector2.from_angle(turn) * ((stone[1] as Vector2) + Vector2.ONE * (0.03 + i * 0.0035)))
	draw_path(path, 2)


func _image() -> Image:
	return Image.create_from_data(DOTS.x, DOTS.y, false, Image.FORMAT_L8, _heights)


func _show() -> void:
	_changed = true
	_texture.update(_image())


func _flat() -> PackedByteArray:
	var made := PackedByteArray()
	made.resize(DOTS.x * DOTS.y)
	made.fill(FLAT)
	return made


## The picture as small as it has to be.
func _pack() -> PackedByteArray:
	var image := _image()
	image.convert(Image.FORMAT_RGB8)
	var made := PackedByteArray()
	for quality: float in [0.8, 0.6, 0.4, 0.2, 0.05]:
		made = image.save_webp_to_buffer(true, quality)
		if made.size() <= MOST_BYTES:
			return made
	image.resize(roundi(DOTS.x / 2.0), roundi(DOTS.y / 2.0), Image.INTERPOLATE_LANCZOS)
	return image.save_webp_to_buffer(true, 0.3)


func _make_tool(i: int) -> Node3D:
	var made := pivot(REST[i])
	var half_wide: float = TOOLS[i][1]
	var teeth: int = TOOLS[i][2]
	const PALE := "#b98d58 r0.5"
	if teeth == 1:
		tube([Vector3(0, 0, 0), Vector3(0.0, 0.16, 0.1), Vector3(0, 0.32, 0.2)], 0.0055, "#c9ad6b r0.45", made)
		for knot: float in [0.35, 0.7]:
			ball(0.0066, Vector3(0, 0.32, 0.2) * knot, "#a98a4a r0.5", made)
		return made
	rounded(Vector3(half_wide * 2.0 + 0.012, 0.02, 0.018), 0.005, Vector3(0, 0.036, 0), PALE, made)
	for tooth: int in teeth:
		var across := (float(tooth) + 0.5) / teeth * 2.0 - 1.0
		lathe([Vector2(0, 0), Vector2(0.002, 0.001), Vector2(0.0045, 0.03)], Vector3(across * half_wide, -0.002, 0), PALE, made)
	tube([Vector3(0, 0.036, 0.004), Vector3(0, 0.075, 0.05), Vector3(0, 0.3, 0.42), Vector3(0, 0.42, 0.62)], 0.0085, PALE, made)
	cylinder(0.0105, 0.016, Vector3(0, 0.05, 0.022), "#b8924a r0.3 m0.9", made).rotation.x = PI / 4.0
	return made


## Lays the tools on the ledge behind the sand.
func _put_back() -> void:
	for i: int in _tools.size():
		_lay(i)


func _lay(i: int) -> void:
	_tools[i].transform = Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, deg_to_rad(LEANS[i])), REST[i])
