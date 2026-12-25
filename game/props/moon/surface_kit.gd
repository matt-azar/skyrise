class_name MoonSurfaceKit
## What the things on the Moon's surface share: paint, dust, prints in the dust, and noticing the player.

const ART := "res://art/textures/moon/"
const OWN := "res://art/textures/moon_surface/"

static var _looks: Dictionary[String, ShaderMaterial] = {}


## The one material for things made with MoonSurfaceShape. `dark` is for those that stand
## where no sunlight comes, and `dusty` is how high dust clings above `foot`.
static func paint(dark := false, dusty := 0.0, foot := 0.0) -> ShaderMaterial:
	var key := "%s %.2f %.2f" % [dark, dusty, foot]
	if not _looks.has(key):
		var made := ShaderMaterial.new()
		made.shader = load("res://game/props/moon/surface_paint.gdshader")
		made.set_shader_parameter(&"bounce", 0.0 if dark else 1.0)
		made.set_shader_parameter(&"dusty", dusty)
		made.set_shader_parameter(&"foot", foot)
		made.set_shader_parameter(&"detail", load(ART + "detail.png"))
		_looks[key] = made
	return _looks[key]


## One of the other shaders that begin with surface_, sharing the land's maps.
static func look(shader: String, values := {}) -> ShaderMaterial:
	var key := shader + str(values)
	if not _looks.has(key):
		var made := ShaderMaterial.new()
		made.shader = load("res://game/props/moon/surface_%s.gdshader" % shader)
		made.set_shader_parameter(&"near_map", load(ART + "near.png"))
		made.set_shader_parameter(&"detail", load(ART + "detail.png"))
		made.set_shader_parameter(&"middle", MoonBase.middle)
		for id: StringName in values:
			made.set_shader_parameter(id, values[id])
		_looks[key] = made
	return _looks[key]


## Tells everything painted how much daylight there is, for the light the ground throws back.
static func set_day(amount: float, night_light := 0.0) -> void:
	for key: String in _looks:
		_looks[key].set_shader_parameter(&"day", amount)
		_looks[key].set_shader_parameter(&"earthlit", night_light)


static func forget() -> void:
	_looks.clear()


static func show_mesh(prop: Prop, mesh: Mesh, at := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var node := prop.part(mesh, at, parent if parent != null else prop)
	node.visibility_range_end = 0.0
	return node


## Something solid with the form of a mesh, for what doesn't move.
static func solid(prop: Prop, mesh: Mesh, at := Transform3D.IDENTITY) -> void:
	var shape := CollisionShape3D.new()
	var form := ConcavePolygonShape3D.new()
	form.backface_collision = true
	var arrays := Shapes.arrays_of(mesh)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if arrays[Mesh.ARRAY_INDEX] == null:
		form.set_faces(points)
	else:
		var faces := PackedVector3Array()
		for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			faces.append(points[i])
		form.set_faces(faces)
	shape.shape = form
	shape.transform = at
	prop.add_child(shape)


## Runs `action` once the player comes within `reach`, looking twice a second.
static func arrive(prop: Prop, reach: float, action: Callable, at := Vector3.ZERO) -> void:
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var who := prop.get_tree().get_first_node_in_group(&"player") as Player
		if who != null and who.global_position.distance_to(prop.to_global(at)) < reach:
			timer.queue_free()
			action.call())
	prop.add_child(timer)


## How high the ground is at x and z beside a prop, from the prop's origin.
static func ground(prop: Node3D, x: float, z: float) -> float:
	return MoonGround.height(prop.to_global(Vector3(x, 0, z))) - prop.global_position.y


## Words painted on something. They are lit like the rest, unlike Prop.words.
static func lettering(prop: Prop, text: String, height: float, at: Vector3, color: Color, font := "sign", parent: Node3D = null) -> Label3D:
	var label := prop.words(text, height, at, color, font, parent if parent != null else prop)
	label.shaded = true
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	return label


## A sound heard over the suit's radio, where there is no air to carry any.
static func over_radio(prop: Prop, id: String, volume_db := 0.0) -> AudioStreamPlayer:
	var speaker := AudioStreamPlayer.new()
	speaker.stream = Sounds.stream(id)
	speaker.volume_db = volume_db
	prop.add_child(speaker)
	return speaker


## A folding chair of aluminum tube with a webbed seat, 0.45 high at the front. It faces +Z.
static func folding_chair(shape: MoonSurfaceShape, webbing: String, other: String) -> void:
	const TUBE := "#b9bec0 r0.3 m0.6"
	for side: float in [-0.27, 0.27]:
		shape.tube([Vector3(side, 0.012, 0.24), Vector3(side, 0.43, -0.2), Vector3(side, 0.46, -0.22), Vector3(side * 0.96, 0.92, -0.36)], 0.013, TUBE)
		shape.tube([Vector3(side * 1.08, 0.012, -0.27), Vector3(side * 1.08, 0.42, 0.22), Vector3(side * 1.08, 0.455, 0.25)], 0.013, TUBE)
		shape.tube([Vector3(side, 0.62, -0.27), Vector3(side * 1.06, 0.64, 0.2), Vector3(side * 1.08, 0.44, 0.245)], 0.011, TUBE)
		shape.rounded(Vector3(0.05, 0.022, 0.3), 0.01, Vector3(side * 1.05, 0.655, 0.03), "#e9ebe5 r0.6")
	for bar: Vector3 in [Vector3(0, 0.45, 0.25), Vector3(0, 0.44, -0.21), Vector3(0, 0.92, -0.36), Vector3(0, 0.03, 0.225), Vector3(0, 0.03, -0.255)]:
		shape.tube([Vector3(-0.28, bar.y, bar.z), Vector3(0.28, bar.y, bar.z)], 0.012, TUBE)
	for i: int in 6:
		var x := -0.22 + 0.088 * i
		var paint := webbing if i % 2 == 0 else other
		shape.box(Vector3(0.066, 0.008, 0.47), Vector3(x, 0.448, 0.02), paint)
		shape.box(Vector3(0.066, 0.44, 0.008), Vector3(x, 0.7, -0.285), paint, Vector3(-17, 0, 0))
	for i: int in 4:
		shape.box(Vector3(0.53, 0.008, 0.066), Vector3(0, 0.452, -0.13 + 0.1 * i), webbing if i % 2 == 1 else other)
		shape.box(Vector3(0.53, 0.066, 0.008), Vector3(0, 0.56 + 0.095 * i, -0.236 - 0.029 * i), webbing if i % 2 == 0 else other, Vector3(-17, 0, 0))


## Somewhere to sit, facing `yaw` from the prop's front.
static func seat(prop: Prop, at: Vector3, yaw := 0.0) -> Seat:
	var made := Seat.new()
	made.position = at
	made.rotation.y = yaw
	prop.add_child(made)
	return made


## Takes the player along points of the world, such as up a ladder. Whatever happens, they can walk again after.
static func carry(prop: Prop, who: Player, points: Array[Vector3], speed: float) -> void:
	if who.frozen:
		return
	who.frozen = true
	var let_go := func() -> void:
		if is_instance_valid(who):
			who.frozen = false
	prop.tree_exiting.connect(let_go, CONNECT_ONE_SHOT)
	var tween := prop.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var from := who.global_position
	for to: Vector3 in points:
		var start := from
		tween.tween_method(func(part: float) -> void:
			if is_instance_valid(who):
				who.place(start.lerp(to, part)), 0.0, 1.0, maxf(start.distance_to(to) / speed, 0.05))
		from = to
	tween.finished.connect(func() -> void:
		let_go.call()
		if prop.tree_exiting.is_connected(let_go):
			prop.tree_exiting.disconnect(let_go))


## A stake with a rope along the ground through `points`, from a prop's origin, as one line.
static func rope(shape: MoonSurfaceShape, points: Array[Vector3], paint := "#e8e2d0 r0.9") -> void:
	var line: Array[Vector3] = []
	for i: int in points.size():
		var top := points[i] + Vector3.UP * 0.75
		shape.tube([points[i] - Vector3.UP * 0.2, top], 0.022, "#d2571e r0.5")
		shape.lathe([Vector2(0.035, 0), Vector2(0.035, 0.03), Vector2(0, 0.045)], top, "#b9bec0 r0.35 m0.6", Vector3.ZERO, 10)
		if i > 0: # It hangs a little, though not much here.
			line.append(points[i - 1].lerp(points[i], 0.5) + Vector3.UP * 0.62)
		line.append(top - Vector3.UP * 0.04)
	shape.tube(line, 0.013, paint)
