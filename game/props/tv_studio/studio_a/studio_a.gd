class_name StudioA
## The small things people carry around the news studio, and what they share.

const CHROMA := Color("#18b03a")
const TEA := "res://art/models/tea_set_01/tea_set_01.gltf"
## Things close in front of the news cameras draw on this layer only, so the
## cameras can shoot through them. The player sees every layer.
const UNSEEN_LAYER := 1 << 10
const SHOOTS_THROUGH: Array[StringName] = [&"cam1", &"cam2"]

static var _green: ShaderMaterial


static func make(thing: String) -> Held:
	var held: Held
	match thing:
		"clicker":
			held = Held.new(&"tv_clicker", "Map clicker", Vector3(0.05, 0.03, 0.12))
			held.verb = "Next map"
			_part(held, Blocks.rounded_mesh(Vector3(0.045, 0.022, 0.115), 0.009, "#14213d r0.35"), Vector3(0, 0.011, 0))
			_part(held, Blocks.cylinder_mesh(Vector3(0.022, 0.006, 0.022), "#d06a28 r0.3"), Vector3(0, 0.024, -0.025))
			_part(held, Blocks.box_mesh(Vector3(0.03, 0.002, 0.012), "#d9cfb8 r0.6"), Vector3(0, 0.0225, 0.025))
			held.pose = Transform3D(Basis.from_euler(Vector3(0.45, 0.15, 0)), Vector3(0.2, -0.24, -0.45))
			held.on_use = func(player: Player) -> void: _next_map(player)
		"umbrella":
			held = _umbrella()
		"pointer":
			held = Held.new(&"tv_pointer", "Pointer", Vector3(0.03, 0.03, 0.8))
			held.verb = "Tap"
			_part(held, _rod(0.008, 0.2), Vector3(0, 0.015, 0.28)).rotation.x = PI / 2.0
			_part(held, Blocks.cylinder_mesh(Vector3(0.009, 0.55, 0.009), "#d9cfb8 r0.3"), Vector3(0, 0.015, -0.09)).rotation.x = PI / 2.0
			_part(held, Shapes.sphere(Vector3.ONE * 0.026, Blocks.material("#d06a28 r0.25")), Vector3(0, 0.015, -0.37))
			held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.35, 0)), Vector3(0.24, -0.22, -0.5))
			held.on_use = func(player: Player) -> void:
				var tween := held.create_tween()
				tween.tween_property(held, ^"rotation:x", 0.1, 0.08)
				tween.tween_property(held, ^"rotation:x", 0.35, 0.18)
				Sounds.play(player.camera, "tv_mic_tap", Vector3(0, -0.2, -0.8), -14.0, 2.0)
		"sun", "cloud":
			held = _paddle(thing)
		"clapper":
			held = _clapper()
		"headset":
			held = _headset()
		"water":
			held = Held.new(&"glass", "Glass of water", Vector3(0.07, 0.11, 0.07))
			held.verb = "Drink"
			_part(held, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.034, 0.11), Vector2(0.032, 0.11), Vector2(0.026, 0.008), Vector2(0, 0.008)]), Blocks.material("#e6f0f2 r0.05 a0.3")), Vector3.ZERO)
			var water := _part(held, Blocks.cylinder_mesh(Vector3(0.056, 1, 0.056), "#cfe4ea r0.05 a0.4"), Vector3.ZERO)
			held.data = {"sips": 3, "water": 1.0}
			_fill(water, 3)
			held.on_use = func(player: Player) -> void: _drink(held, player, func(left: int) -> void: _fill(water, left))
		"sandbag":
			held = Held.new(&"tv_sandbag", "Sandbag", Vector3(0.4, 0.14, 0.24))
			held.mass = 6.0
			held.add_child(sandbag())
			held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.2, 0)), Vector3(0.05, -0.48, -0.6))
		_:
			held = Held.new(StringName(thing), thing.capitalize())
			push_error("Studio A has no " + thing)
	return held


## A cup from the tea set, with tea to `level` of 0 to 1.
static func cup(tea: float) -> Held:
	var held := Held.new(&"teacup", "Cup of tea" if tea > 0.0 else "Teacup", Vector3(0.11, 0.07, 0.13))
	held.add_child(tea_part(["tea_set_01_cup_small_01"]))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, -0.7, 0)), Vector3(0.18, -0.25, -0.42))
	var surface := _part(held, Blocks.cylinder_mesh(Vector3(0.084, 0.002, 0.084), "#7a3c14 r0.08"), Vector3.ZERO)
	surface.name = "Tea"
	var sips := ceili(tea * 4.0)
	held.data = {"sips": sips}
	var show := func(left: int) -> void:
		surface.visible = left > 0
		surface.position.y = 0.022 + left * 0.0095
		surface.scale = Vector3(0.78 + left * 0.055, 1, 0.78 + left * 0.055)
	show.call(sips)
	if sips > 0:
		held.verb = "Drink"
		held.on_use = func(player: Player) -> void: _drink(held, player, show)
	return held


## Some of the tea set's parts, moved to the middle.
static func tea_part(only: Array[String]) -> Node3D:
	var set_of_all := (load(TEA) as PackedScene).instantiate() as Node3D
	var middle := (set_of_all.get_node(only[0]) as Node3D).position
	for part: Node in set_of_all.get_children():
		if part.name in only:
			(part as Node3D).position -= Vector3(middle.x, 0, middle.z)
			(part as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		else:
			set_of_all.remove_child(part)
			part.free()
	return set_of_all


## The green that the weather camera swaps for a map. It takes no light, so it is
## the same green everywhere. A hint of shade shows its folds to the eye.
static func green() -> ShaderMaterial:
	if _green == null:
		_green = ShaderMaterial.new()
		_green.shader = Shader.new()
		_green.shader.code = "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 tint : source_color;
varying vec3 way;
void vertex() { way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	float shade = 0.86 + 0.14 * abs(way.x) - 0.08 * abs(way.y);
	ALBEDO = tint * shade;
}"
		_green.set_shader_parameter(&"tint", CHROMA)
	return _green


static func sandbag() -> Node3D:
	var root := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var bag := _part(root, Shapes.sphere(Vector3(0.22, 0.13, 0.25), Blocks.material("#c9652a r0.95"), 14), Vector3(side * 0.095, 0.062, 0))
		bag.rotation.z = side * -0.12
	_part(root, Blocks.rounded_mesh(Vector3(0.07, 0.03, 0.2), 0.012, "#a85220 r0.95"), Vector3(0, 0.09, 0))
	_part(root, Shapes.tube(PackedVector3Array([Vector3(-0.07, 0.11, 0), Vector3(-0.05, 0.16, 0), Vector3(0.05, 0.16, 0), Vector3(0.07, 0.11, 0)]), 0.009, Blocks.material("#121316 r0.9")), Vector3.ZERO)
	return root


## Hides something from the cameras that stand right behind it, once those know
## about it: see `shoot_through`.
static func hide_from_news_cameras(root: Node3D) -> void:
	for node: Node in root.find_children("*", "VisualInstance3D", true, false):
		if not node is Light3D:
			(node as VisualInstance3D).layers = UNSEEN_LAYER


## Cameras may be made at any time, so this is asked again now and then.
static func shoot_through(net: TvNet) -> void:
	for id: StringName in SHOOTS_THROUGH:
		var camera := net.camera(id)
		if camera != null:
			camera.cull_mask &= ~UNSEEN_LAYER


static func _umbrella() -> Held:
	var held := Held.new(&"tv_umbrella", "Green umbrella", Vector3(0.12, 0.1, 0.9))
	held.verb = "Open"
	held.data = {"open": false}
	var body := Node3D.new()
	held.add_child(body)
	var shaft := Shapes.tube(PackedVector3Array([Vector3(0, 0.07, 0), Vector3(0, 0.95, 0)]), 0.006, Blocks.material("#b08a45 r0.3 m1"))
	_part(body, shaft, Vector3.ZERO)
	var hook := PackedVector3Array()
	for i: int in 9:
		var angle := PI * i / 8.0
		hook.append(Vector3(0.035 - cos(angle) * 0.035, 0.035 - sin(angle) * 0.035, 0))
	hook.insert(0, Vector3(0, 0.12, 0))
	_part(body, Shapes.tube(hook, 0.011, green()), Vector3.ZERO)
	var shut := _part(body, Shapes.lathe(PackedVector2Array([Vector2(0.012, 0.3), Vector2(0.034, 0.36), Vector2(0.022, 0.86), Vector2(0.006, 0.92)]), green()), Vector3.ZERO)
	var canopy := Node3D.new()
	body.add_child(canopy)
	var outline := PackedVector2Array()
	for i: int in 9:
		var part := i / 8.0
		outline.append(Vector2(0.58 * sin(part * 1.35) / sin(1.35), 0.93 - 0.24 * (1.0 - cos(part * 1.35)) / (1.0 - cos(1.35))))
	outline.reverse()
	_part(canopy, Shapes.lathe(outline, green(), 8), Vector3.ZERO)
	for i: int in 8:
		var angle := TAU * i / 8.0
		var way := Vector3(sin(angle), 0, cos(angle))
		_part(canopy, Shapes.tube(PackedVector3Array([Vector3.UP * 0.62, Vector3.UP * 0.83 + way * 0.32]), 0.003, Blocks.material("#8a8f94 r0.4 m1"), 5), Vector3.ZERO)
	canopy.hide()
	# Lying down when shut, held up when open.
	var arrange := func(open: bool) -> void:
		shut.visible = not open
		canopy.visible = open
		body.transform = Transform3D(Basis.IDENTITY, Vector3.ZERO) if open else Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.04, 0.45))
		held.size = Vector3(0.5, 0.9, 0.5) if open else Vector3(0.12, 0.1, 0.9)
		held.pose = Transform3D(Basis.from_euler(Vector3(-0.22, 0, -0.06)), Vector3(0.2, -0.52, -0.55)) if open \
				else Transform3D(Basis.from_euler(Vector3(0.7, 0.25, 0)), Vector3(0.24, -0.28, -0.55))
	arrange.call(false)
	held.on_use = func(player: Player) -> void:
		held.data.open = not held.data.open
		held.verb = "Close" if held.data.open else "Open"
		arrange.call(held.data.open)
		held.transform = held.pose
		Sounds.play(player.camera, "tv_umbrella", Vector3(0, 0, -0.5), -6.0, 1.0 if held.data.open else 1.25)
		Hands.of(player).describe()
	return held


## A picture on a stick, for holding up in front of a map.
static func _paddle(kind: String) -> Held:
	var held := Held.new(StringName("tv_" + kind), "Sun on a stick" if kind == "sun" else "Cloud on a stick", Vector3(0.3, 0.03, 0.5))
	var body := Node3D.new()
	body.rotation.x = -PI / 2.0
	body.position = Vector3(0, 0.015, 0.2)
	held.add_child(body)
	_part(body, Shapes.tube(PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0, 0.28, 0)]), 0.008, Blocks.material("#a5794c r0.6")), Vector3(0, 0, -0.012))
	if kind == "sun": # Half of one. It is always on its way down.
		var half := PackedVector2Array()
		for i: int in 17:
			half.append(Vector2(cos(PI * i / 16.0), sin(PI * i / 16.0)) * 0.14)
		_part(body, Shapes.prism(half, 0.012, Blocks.material("#d06a28 r0.4")), Vector3(0, 0.27, 0))
		for i: int in 5:
			var angle := PI * (i + 0.5) / 5.0
			var ray := _part(body, Blocks.box_mesh(Vector3(0.05, 0.02, 0.01), "#c79a3a r0.4"), Vector3(cos(angle) * 0.185, 0.27 + sin(angle) * 0.185, 0))
			ray.rotation.z = angle
		_part(body, Blocks.box_mesh(Vector3(0.36, 0.016, 0.014), "#d9cfb8 r0.5"), Vector3(0, 0.262, 0))
	else:
		for puff: Array in [[-0.09, 0.3, 0.07], [0.0, 0.35, 0.095], [0.09, 0.31, 0.075]]:
			_part(body, Blocks.cylinder_mesh(Vector3(puff[2] * 2, 0.012, puff[2] * 2), "#d9cfb8 r0.7"), Vector3(puff[0], puff[1], 0)).rotation.x = PI / 2.0
		_part(body, Blocks.rounded_mesh(Vector3(0.3, 0.08, 0.012), 0.005, "#d9cfb8 r0.7"), Vector3(0, 0.27, 0))
	held.pose = Transform3D(Basis.from_euler(Vector3(1.4, 0, 0.1)), Vector3(0.24, -0.3, -0.62))
	return held


static func _clapper() -> Held:
	var held := Held.new(&"tv_clapper", "Clapperboard", Vector3(0.28, 0.24, 0.03))
	held.verb = "Clap"
	held.data = {"take": 45}
	_part(held, Blocks.rounded_mesh(Vector3(0.27, 0.18, 0.012), 0.003, "#121316 r0.6"), Vector3(0, 0.09, 0))
	var top := Node3D.new()
	top.position = Vector3(-0.13, 0.205, 0)
	top.rotation.z = 0.42
	held.add_child(top)
	for stick: Array in [[held, Vector3(0, 0.192, 0)], [top, Vector3(0.13, 0.012, 0)]]:
		_part(stick[0], Blocks.box_mesh(Vector3(0.27, 0.022, 0.014), "#d9cfb8 r0.6"), stick[1])
		for i: int in 5:
			var slash := _part(stick[0], Shapes.prism(PackedVector2Array([Vector2(-0.018, -0.011), Vector2(0.008, -0.011), Vector2(0.018, 0.011), Vector2(-0.008, 0.011)]), 0.0152, Blocks.material("#121316 r0.6")), stick[1] + Vector3(-0.108 + i * 0.054, 0, 0))
			slash.name = "Slash%d" % i
	for line: Array in [["EVENING EDITION", 0.024, 0.152, "#d06a28"], ["STUDIO A   CAM 2", 0.016, 0.122, "#d9cfb8"], ["TAKE 45", 0.044, 0.075, "#d9cfb8"], ["5:59", 0.022, 0.028, "#c79a3a"]]:
		var label := _label(held, line[0], line[1], Vector3(0, line[2], 0.0068), Color(line[3]))
		if line[1] == 0.044:
			label.name = "Take"
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.15, -0.12, 0)), Vector3(0.1, -0.34, -0.5))
	held.on_use = func(player: Player) -> void:
		var tween := held.create_tween()
		tween.tween_property(top, ^"rotation:z", 0.0, 0.07).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(func() -> void:
			Sounds.play(player.camera, "tv_clapper", Vector3(0, -0.2, -0.5), 0.0)
			held.data.take += 1
			(held.get_node(^"Take") as Label3D).text = "TAKE %d" % held.data.take)
		tween.tween_interval(0.35)
		tween.tween_property(top, ^"rotation:z", 0.42, 0.25)
		Facts.announce(&"device_used", "tv_clapper")
	return held


static func _headset() -> Held:
	var held := Held.new(&"tv_headset", "Headset", Vector3(0.18, 0.1, 0.2))
	held.verb = "Listen"
	held.data = {"heard": 0}
	var band := PackedVector3Array()
	for i: int in 13:
		var angle := PI * i / 12.0
		band.append(Vector3(cos(angle) * 0.078, 0.03, -sin(angle) * 0.1))
	_part(held, Shapes.tube(band, 0.006, Blocks.material("#121316 r0.5")), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_part(held, Blocks.rounded_mesh(Vector3(0.028, 0.06, 0.072), 0.012, "#121316 r0.9"), Vector3(side * 0.066, 0.03, 0.012))
		_part(held, Blocks.rounded_mesh(Vector3(0.016, 0.05, 0.06), 0.007, "#c9652a r0.4"), Vector3(side * 0.086, 0.03, 0.012))
	_part(held, Shapes.tube(PackedVector3Array([Vector3(-0.09, 0.03, 0.03), Vector3(-0.08, 0.022, 0.09), Vector3(-0.03, 0.018, 0.12)]), 0.0035, Blocks.material("#8a8f94 r0.4 m1")), Vector3.ZERO)
	_part(held, Shapes.sphere(Vector3(0.026, 0.018, 0.02), Blocks.material("#121316 r0.95")), Vector3(-0.025, 0.018, 0.121))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.7, 0.3, 0)), Vector3(0.18, -0.26, -0.45))
	held.on_use = func(_player: Player) -> void:
		var voice := held.get_node_or_null(^"Voice") as Voice
		if voice == null:
			voice = Voice.add_to(held, Vector3.ZERO, -4.0)
		if not voice.is_speaking():
			voice.speak("tv_studio_a/headset_%d" % (int(held.data.heard) % 4 + 1))
			held.data.heard += 1
	return held


static func _next_map(player: Player) -> void:
	Sounds.play(player.camera, "click", Vector3(0.2, -0.2, -0.4), -12.0, 1.3)
	var map: WeatherMap = null
	for node: Node in player.get_tree().get_nodes_in_group(WeatherMap.WALLS): # The player is not on the floor's branch.
		map = TvNet.of(node).art(&"weather") as WeatherMap
	if map == null:
		return
	map.turn(1)
	Captions.say(player, map.heading(), 2.0)


static func _drink(held: Held, player: Player, show: Callable) -> void:
	if held.data.sips <= 0:
		return
	held.data.sips -= 1
	Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -14.0, 1.3)
	show.call(held.data.sips)
	if held.data.sips == 0:
		held.title = "Teacup" if held.id == &"teacup" else "Empty glass"
		held.verb = ""
		held.on_use = Callable()
	Hands.of(player).describe()


static func _fill(water: MeshInstance3D, left: int) -> void:
	water.visible = left > 0
	water.scale.y = 0.027 * left + 0.001
	water.position.y = 0.009 + water.scale.y / 2.0


static func _rod(radius: float, length: float) -> Mesh:
	return Blocks.cylinder_mesh(Vector3(radius * 2, length, radius * 2), "#5a3a24 r0.5")


static func _part(root: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)
	return node


static func _label(root: Node3D, text: String, height: float, at: Vector3, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font("bold")
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = color
	label.position = at
	root.add_child(label)
	return label
