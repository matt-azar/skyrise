class_name MobyShipWater
extends Prop
## The basin's water, the ice in it, and the snow over it. Now and then something long and white
## goes by underneath, where there is hardly a foot of depth. It sets out only while nobody looks.

const SIZE := Vector2(40.0, 10.6)
const FLAKES := 1500
## Which of the three floes, where, and how far turned.
const FLOES: Array[Vector4] = [
	Vector4(2, -18.4, 11.8, 0.4), Vector4(1, -17.9, 6.1, 2.0), Vector4(3, -19.2, 9.0, 1.0), Vector4(2, 17.4, 7.0, 3.0), Vector4(1, 18.6, 10.9, 0.0),
	Vector4(3, 16.4, 12.9, 4.0), Vector4(3, 19.1, 5.6, 2.2), Vector4(1, 16.9, 13.9, 5.0), Vector4(3, -18.3, 13.8, 0.9), Vector4(3, 15.7, 5.4, 1.9),
]
## Where it comes from and goes to, at the bow and at the stern.
const PASSAGES: Array[Array] = [
	[Vector2(17.4, 21.0), Vector2(17.0, -1.0)], [Vector2(-18.6, 0.0), Vector2(-18.9, 20.0)],
]
## Her side at the waterline, from the stern to the stem: along the plan, and out from z 9.4. The water
## ends just inside her planks, so none of it shows in the hold. As side() in moby_ship_meshes.py has it.
const HULL: Array[Vector2] = [
	Vector2(-15.64, 0.0), Vector2(-15.64, 2.41), Vector2(-15.25, 2.86), Vector2(-14.8, 3.32), Vector2(-14.3, 3.71), Vector2(-13.75, 3.96), Vector2(-13.0, 4.11), Vector2(8.0, 4.11),
	Vector2(9.01, 4.09), Vector2(9.98, 3.95), Vector2(10.92, 3.67), Vector2(11.65, 3.34), Vector2(12.29, 2.94), Vector2(12.83, 2.51), Vector2(13.28, 2.04), Vector2(13.64, 1.53),
	Vector2(13.87, 1.09), Vector2(14.0, 0.69), Vector2(14.08, 0.31), Vector2(14.09, 0.0),
]
const INSIDE := 0.07 # How far in from there the water ends
const KEEL := 9.4
const LOOK_EVERY := 40.0
const ODDS := 0.04
const PASS_SECONDS := 17.0

var passing := false

var _paint: ShaderMaterial


func _ready() -> void:
	add_to_group(&"moby_ship_water")
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/moby/ship_water.gdshader")
	_paint.set_shader_parameter(&"ripples", load("res://art/textures/moby_ship/ripples.jpg"))
	_paint.set_shader_parameter(&"sky", load("res://art/textures/moby_ship/sky.jpg"))
	part(_make_sheet(), Vector3(0, -1.2, KEEL - position.z)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ice := ShaderMaterial.new()
	ice.shader = preload("res://game/props/moby/ship_floe.gdshader")
	ice.set_shader_parameter(&"snow", load("res://art/textures/moby_snow/color.jpg"))
	for floe: Vector4 in FLOES:
		var cake := part(MobyShipGear.mesh("Floe%d" % int(floe.x)), Vector3(floe.y, -1.2, floe.z - position.z))
		cake.rotation.y = floe.w
		cake.material_override = ice
	_add_snow()
	var watch := Timer.new()
	watch.wait_time = LOOK_EVERY
	watch.autostart = true
	watch.timeout.connect(_maybe)
	add_child(watch)
	FloorManager.when_complete(light_lamps)


## The basin with her shape cut out of it: two halves that meet beyond her bow and stern, and
## leave her side between them.
func _make_sheet() -> ArrayMesh:
	const ACROSS := 6
	var along: Array[Vector2] = []
	for i: int in 9:
		along.append(Vector2(lerpf(-SIZE.x / 2.0, HULL[0].x, i / 8.0), 0))
	for i: int in range(1, HULL.size()):
		var steps := ceili((HULL[i].x - HULL[i - 1].x) / 0.7)
		for k: int in range(1, maxi(steps, 1) + 1):
			var at := HULL[i - 1].lerp(HULL[i], float(k) / maxi(steps, 1))
			along.append(Vector2(at.x, maxf(at.y - INSIDE, 0.0)))
	for i: int in range(1, 11):
		along.append(Vector2(lerpf(HULL[-1].x, SIZE.x / 2.0, i / 10.0), 0))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var edge := side * SIZE.y / 2.0 + 9.7 - KEEL
		var first := along.size() * (ACROSS + 1) * (0 if side < 0.0 else 1)
		for at: Vector2 in along:
			for k: int in ACROSS + 1:
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(at.x, 0, lerpf(at.y * side, edge, float(k) / ACROSS)))
		for i: int in along.size() - 1:
			for k: int in ACROSS:
				var a := first + i * (ACROSS + 1) + k
				var corners: Array[int] = [a, a + ACROSS + 1, a + ACROSS + 2, a, a + ACROSS + 2, a + 1]
				if side < 0.0:
					corners.reverse()
				for corner: int in corners:
					tool.add_index(corner)
	tool.set_material(_paint)
	return tool.commit()


## Tells the water which lamps burn, so that it can mirror them.
func light_lamps() -> void:
	var burning := PackedVector4Array()
	for node: Node in get_tree().get_nodes_in_group(MobyShipLamp.GROUP):
		var lit := node as MobyShipLamp
		if lit.on and burning.size() < 8 and lit.get_parent() == get_parent():
			var at := lit.flame_at()
			burning.append(Vector4(at.x, at.y - _base(), at.z, 1.0))
	while burning.size() < 8:
		burning.append(Vector4.ZERO)
	_paint.set_shader_parameter(&"lamps", burning)


## The water goes by while somebody steers.
func make_way(speed: float) -> void:
	_paint.set_shader_parameter(&"way", speed)


func _base() -> float:
	return global_position.y


func _maybe() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if passing or player == null or randf() > ODDS:
		return
	var up := player.global_position.y - _base()
	if up > -1.0 and up < 9.0:
		pass_by(randi() % PASSAGES.size())


## Sends it past, if nobody is looking at where it starts. Returns whether it went.
func pass_by(which: int) -> bool:
	var from: Vector2 = PASSAGES[which][0]
	var to: Vector2 = PASSAGES[which][1]
	var ship := Pequod.of(self)
	var here := Vector3(from.x, _base() - 1.2, clampf(from.y, 5.0, 14.4))
	if passing or ship != null and ship.is_watched(here):
		return false
	passing = true
	var heading := (to - from).angle()
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var at := from.lerp(to, t)
		_paint.set_shader_parameter(&"pale", Vector4(at.x + sin(t * 5.0) * 0.3, at.y, heading, sin(t * PI) ** 0.5 * 0.85)), 0.0, 1.0, PASS_SECONDS)
	tween.tween_callback(func() -> void:
		passing = false
		_paint.set_shader_parameter(&"pale", Vector4.ZERO))
	return true


func _add_snow() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/moby/ship_snow.gdshader")
	var flake := QuadMesh.new()
	flake.size = Vector2.ONE
	flake.material = paint
	var flakes := MultiMesh.new()
	flakes.transform_format = MultiMesh.TRANSFORM_3D
	flakes.mesh = flake
	flakes.instance_count = FLAKES
	for i: int in FLAKES:
		flakes.set_instance_transform(i, Transform3D.IDENTITY)
	var fall := MultiMeshInstance3D.new()
	fall.name = "Snow"
	fall.multimesh = flakes
	fall.position.z = -position.z
	fall.custom_aabb = AABB(Vector3(-24, -5, 4), Vector3(48, 16, 20))
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fall)
