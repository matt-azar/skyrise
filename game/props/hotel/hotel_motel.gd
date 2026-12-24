class_name HotelMotel
extends HotelOddRoom
## Room 2508: what its window shows, the sun through it, and the blinds.
##
## The parking lot, the road and the land beyond stand at their real distances
## to the east, and elsewhere.gdshaderinc shows them only through the window.
## Positions are the floor's plan coordinates, since the prop stands at [0, 0].

const GAP := Vector4(3.9, 6.5, 0.8, 2.05) # The window: z from, z to, y from, y to.
const SUN := Vector3(0.9, 0.36, 0.29) # Higher than the one outside, so it reaches the bed.
const SLATS := 27
const SHADOW_LAYER := 1 << 10 # Only what is on it blocks the sun.
const TRUCK_SPEED := 23.0
const TRUCK_FROM := 330.0

enum Blinds {CLOSED, OPEN, RAISED}

var blinds := Blinds.CLOSED
var openness := 0.0 # 0 closed, 1 open, 2 raised.
var truck_wait := 9.0

var _things := SurfaceTool.new()
var _slats: MultiMesh
var _slat_material: StandardMaterial3D
var _handle: Interactable
var _sun: SpotLight3D
var _day: OmniLight3D
var _door_shade: MeshInstance3D
var _truck: Node3D
var _truck_way := 0.0
var _truck_sound: AudioStreamPlayer3D
var _birds: AudioStreamPlayer3D
var _tween: Tween
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	settle_in(AABB(Vector3(10.1, 0.0, 2.7), Vector3(5.785, 2.5, 6.8)), "MotelFront/Room2508")
	remember()
	_dice.seed = 610
	_build_land()
	await FloorManager.breathe(self)
	_build_truck()
	await FloorManager.breathe(self)
	_build_sun()
	await FloorManager.breathe(self)
	_build_blinds()
	await FloorManager.breathe(self)
	shade_all(&"east_gap", Vector4(GAP.x, GAP.y, GAP.z + global_position.y, GAP.w + global_position.y))
	shade_all(&"only_gap", true)
	shade_all(&"ground", global_position.y - 0.15)
	_birds = loop("loop_hotel_odd_morning", Vector3(15.8, 1.4, 5.2), -14.0, 12.0)
	_show_blinds(0.0)


func capture() -> Variant:
	return blinds


func restore(state: Variant) -> void:
	blinds = int(state) as Blinds
	_show_blinds(float(blinds))


func _on_wake(now: bool) -> void:
	if now:
		_birds.play()
	else:
		_birds.stop()
		_truck_sound.stop()


# --- Outside


func _build_land() -> void:
	var low := -0.15
	var plane := PlaneMesh.new()
	plane.size = Vector2(3000, 3000)
	stand(plane, shade("hotel_morning", {"kind": 1}), Vector3(1510, low, 0))
	var dome := SphereMesh.new()
	dome.radius = 2500.0
	dome.height = 5000.0
	dome.radial_segments = 24
	dome.rings = 12
	stand(dome, shade("hotel_morning", {"kind": 3}), Vector3(15, 0, 5))
	_things.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sedan(Vector3(22.0, low, 3.0))
	_poles(low)
	_wing(low)
	_far_things(low)
	# The posts of the sign, and its frame.
	var sign_at := Vector3(36.0, low, -3.6)
	for side: float in [-1.0, 1.0]:
		_lay(_cube(Vector3(0.22, 5.2, 0.22)), _at(sign_at + Vector3(side * 1.7, 2.6, 0).rotated(Vector3.UP, -0.75)), Color(0.62, 0.62, 0.6))
	_lay(_cube(Vector3(5.0, 3.76, 0.34)), _at(sign_at + Vector3.UP * 4.1, -0.75), Color(0.85, 0.8, 0.68))
	var board := QuadMesh.new()
	board.size = Vector2(4.8, 3.6)
	stand(board, shade("hotel_morning", {"kind": 4, "picture": load("res://art/textures/hotel_odd/sign.jpg")}),
			sign_at + Vector3(0, 4.1, 0) + Vector3(0, 0, 0.18).rotated(Vector3.UP, -0.75)).rotation.y = -0.75
	# A white chair left out, facing the sun, and a cup on the walk beside it.
	for leg: Vector2 in [Vector2(-0.2, -0.2), Vector2(0.2, -0.2), Vector2(-0.2, 0.2), Vector2(0.2, 0.2)]:
		_lay(_cube(Vector3(0.03, 0.4, 0.03)), _at(Vector3(17.2 + leg.x, low + 0.2, 6.0 + leg.y)), Color(0.9, 0.9, 0.86))
	_lay(_cube(Vector3(0.46, 0.04, 0.46)), _at(Vector3(17.2, low + 0.42, 6.0)), Color(0.88, 0.5, 0.2))
	for i: int in 4:
		_lay(_cube(Vector3(0.03, 0.09, 0.46)), _at(Vector3(16.97 - i * 0.03, low + 0.55 + i * 0.13, 6.0)), Color(0.88, 0.5, 0.2) if i % 2 == 0 else Color(0.9, 0.88, 0.8))
	var still := _things.commit()
	stand(still, shade("hotel_morning", {"kind": 0}))
	stand(still, shade("hotel_morning", {"kind": 2}))


func _at(where: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), where)


func _cube(size: Vector3) -> Mesh:
	var made := BoxMesh.new()
	made.size = size
	return made


func _wheel(radius: float, wide: float) -> Mesh:
	var made := CylinderMesh.new()
	made.top_radius = radius
	made.bottom_radius = radius
	made.height = wide
	made.radial_segments = 14
	made.rings = 0
	return made


## Adds a shape in one color to the mesh being built. A color's alpha below 1
## makes it mirror the sky.
func _lay(mesh: Mesh, where: Transform3D, color: Color, into: SurfaceTool = null) -> void:
	var tool := into if into != null else _things
	var arrays := Shapes.arrays_of(mesh)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var order := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		order = arrays[Mesh.ARRAY_INDEX]
	if order.is_empty():
		order = PackedInt32Array(range(points.size()))
	for i: int in order:
		tool.set_color(color)
		tool.set_normal((where.basis * normals[i]).normalized())
		tool.add_vertex(where * points[i])


## A long sedan from about 1974, nose to the walk.
func _sedan(at: Vector3) -> void:
	var paint := Color(0.42, 0.55, 0.50, 0.86)
	var roof := Color(0.86, 0.82, 0.70, 0.9)
	var glass := Color(0.05, 0.06, 0.07, 0.45)
	var chrome := Color(0.7, 0.7, 0.7, 0.35)
	var tire := Color(0.03, 0.03, 0.03)
	# Drawn from the side: x along the car, nose at -x.
	var body := PackedVector2Array([Vector2(-2.6, 0.32), Vector2(-2.66, 0.62), Vector2(-2.55, 0.86), Vector2(-1.0, 0.95), Vector2(1.55, 0.97), Vector2(2.5, 0.9), Vector2(2.66, 0.7), Vector2(2.6, 0.36)])
	var cabin := PackedVector2Array([Vector2(-1.0, 0.94), Vector2(-0.35, 1.36), Vector2(0.95, 1.38), Vector2(1.6, 0.96)])
	_lay(Shapes.prism(body, 1.92, null), _at(at), paint)
	_lay(Shapes.prism(cabin, 1.6, null), _at(at), glass)
	_lay(Shapes.prism(PackedVector2Array([Vector2(-0.42, 1.33), Vector2(-0.3, 1.41), Vector2(0.92, 1.42), Vector2(1.06, 1.33)]), 1.64, null), _at(at), roof)
	for side: float in [-1.0, 1.0]:
		for post: Array in [[Vector2(-1.02, 0.95), Vector2(-0.36, 1.37)], [Vector2(0.3, 0.95), Vector2(0.3, 1.38)], [Vector2(1.6, 0.97), Vector2(0.95, 1.38)]]:
			var a: Vector2 = post[0]
			var b: Vector2 = post[1]
			_lay(Shapes.tube(PackedVector3Array([Vector3(a.x, a.y, side * 0.8), Vector3(b.x, b.y, side * 0.8)]), 0.035, null, 5), _at(at), roof)
		_lay(_cube(Vector3(5.1, 0.03, 0.02)), _at(at + Vector3(0, 0.66, side * 0.965)), chrome)
		for x: float in [-1.65, 1.6]:
			var turn := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(x, 0.33, side * 0.85))
			_lay(_wheel(0.34, 0.22), turn, tire)
			_lay(_wheel(0.2, 0.24), turn, chrome)
		_lay(_cube(Vector3(0.06, 0.17, 0.46)), _at(at + Vector3(-2.64, 0.68, side * 0.62)), Color(0.9, 0.88, 0.8, 0.5))
		_lay(_cube(Vector3(0.06, 0.12, 0.6)), _at(at + Vector3(2.64, 0.74, side * 0.55)), Color(0.55, 0.05, 0.04, 0.8))
	_lay(_cube(Vector3(0.05, 0.15, 0.7)), _at(at + Vector3(-2.65, 0.68, 0)), Color(0.12, 0.12, 0.12, 0.6))
	for x: float in [-2.72, 2.72]:
		_lay(_cube(Vector3(0.14, 0.13, 1.96)), _at(at + Vector3(x, 0.47, 0)), chrome)
	_lay(_cube(Vector3(0.02, 0.15, 0.32)), _at(at + Vector3(-2.8, 0.47, 0)), Color(0.85, 0.75, 0.35))
	for z: float in [-2.9, 0.0, 2.9, 5.8, 8.7]:
		_lay(_cube(Vector3(0.18, 0.14, 1.9)), _at(Vector3(18.7, at.y + 0.07, 3.0 + z)), Color(0.66, 0.64, 0.58))


## Telephone poles along the road, with their wires.
func _poles(low: float) -> void:
	var wood := Color(0.24, 0.17, 0.11)
	var last := Vector3.INF
	for i: int in range(-9, 13):
		var foot := Vector3(43.6, low, i * 36.0 + 15.0)
		_lay(_wheel(0.15, 9.0), _at(foot + Vector3.UP * 4.5), wood)
		_lay(_cube(Vector3(2.2, 0.12, 0.12)), _at(foot + Vector3.UP * 8.5), wood)
		_lay(_cube(Vector3(1.6, 0.12, 0.12)), _at(foot + Vector3.UP * 7.7), wood)
		if last != Vector3.INF:
			for x: float in [-1.0, -0.4, 0.4, 1.0]:
				var path := PackedVector3Array()
				for step: int in 7:
					var t := step / 6.0
					path.append(last.lerp(foot, t) + Vector3(x, 8.62 - 1.1 * 4.0 * t * (1.0 - t), 0))
				_lay(Shapes.tube(path, 0.014 + absf(i) * 0.004, null, 3), Transform3D.IDENTITY, Color(0.1, 0.09, 0.09))
		last = foot


## The other rooms of the motor court, along the north of the lot.
func _wing(low: float) -> void:
	var wall := Color(0.80, 0.70, 0.54)
	var long := 17.0
	var middle := Vector3(28.6, low, -17.5)
	_lay(_cube(Vector3(long, 2.9, 5.0)), _at(middle + Vector3.UP * 1.45), wall)
	_lay(_cube(Vector3(long + 0.8, 0.22, 7.0)), _at(middle + Vector3(0, 3.0, 0.7)), Color(0.86, 0.84, 0.78))
	_lay(_cube(Vector3(long + 0.8, 0.09, 0.05)), _at(middle + Vector3(0, 3.0, 4.23)), Color(0.85, 0.36, 0.14))
	for i: int in 4:
		var x := middle.x - long / 2.0 + 2.1 + i * 4.25
		_lay(_cube(Vector3(0.95, 2.05, 0.06)), _at(Vector3(x, low + 1.03, middle.z + 2.52)), [Color(0.83, 0.36, 0.14), Color(0.14, 0.44, 0.45), Color(0.86, 0.6, 0.17), Color(0.14, 0.44, 0.45)][i])
		_lay(_cube(Vector3(1.75, 1.1, 0.05)), _at(Vector3(x + 1.75, low + 1.45, middle.z + 2.51)), Color(0.12, 0.13, 0.15, 0.4))
		_lay(_cube(Vector3(1.85, 0.07, 0.09)), _at(Vector3(x + 1.75, low + 0.88, middle.z + 2.52)), Color(0.9, 0.88, 0.8))
		_lay(_cube(Vector3(0.1, 2.9, 0.1)), _at(Vector3(x - 0.9, low + 1.45, middle.z + 4.1)), Color(0.9, 0.88, 0.8))


func _far_things(low: float) -> void:
	# A windmill, a water tower and an elevator for grain, each a long way off.
	var tower := Vector3(118, low, 6)
	for side: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_lay(Shapes.tube(PackedVector3Array([Vector3(side.x * 1.4, 0, side.y * 1.4), Vector3(side.x * 0.2, 11, side.y * 0.2)]), 0.08, null, 4), _at(tower), Color(0.3, 0.28, 0.27))
	for i: int in 12:
		var angle := TAU * i / 12.0
		_lay(_cube(Vector3(0.05, 1.5, 0.42)), Transform3D(Basis(Vector3.RIGHT, angle), tower + Vector3(-0.4, 11.4, 0) + Basis(Vector3.RIGHT, angle) * Vector3.UP * 1.0), Color(0.5, 0.48, 0.46))
	_lay(_cube(Vector3(2.2, 0.9, 0.05)), _at(tower + Vector3(1.6, 11.4, 0)), Color(0.5, 0.2, 0.14))
	var water := Vector3(330, low, 215)
	_lay(Shapes.sphere(Vector3(13, 9, 13), null, 14), _at(water + Vector3.UP * 27), Color(0.75, 0.76, 0.74))
	for i: int in 5:
		_lay(_wheel(0.45, 25), _at(water + Vector3(cos(i * 1.256) * 4.4, 12.5, sin(i * 1.256) * 4.4)), Color(0.5, 0.5, 0.5))
	var grain := Vector3(420, low, -60)
	for i: int in 5:
		_lay(_wheel(4.6, 30), _at(grain + Vector3(0, 15, i * 9.0)), Color(0.74, 0.7, 0.64))
	_lay(_cube(Vector3(8, 9, 14)), _at(grain + Vector3(0, 34, 13)), Color(0.7, 0.66, 0.6))
	# A fence on the far side of the road, and scrub.
	for i: int in 90:
		var z := (i - 45) * 4.0
		_lay(_cube(Vector3(0.09, 1.1, 0.09)), _at(Vector3(59.5, low + 0.55, z), _dice.randf()), Color(0.34, 0.27, 0.2))
	for high: float in [0.5, 0.95]:
		_lay(_cube(Vector3(0.02, 0.02, 360)), _at(Vector3(59.5, low + high, 0)), Color(0.25, 0.22, 0.2))
	for i: int in 170:
		var at := Vector3(_dice.randf_range(61, 260), low, _dice.randf_range(-190, 190))
		var wide := _dice.randf_range(0.5, 1.7)
		_lay(Shapes.sphere(Vector3(wide, wide * 0.7, wide), null, 6), _at(at + Vector3.UP * wide * 0.2, _dice.randf()), Color(0.33, 0.35, 0.2) * _dice.randf_range(0.7, 1.2))


func _build_truck() -> void:
	_truck = pivot(Vector3.ZERO, scenery)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var red := Color(0.55, 0.12, 0.07, 0.88)
	var silver := Color(0.74, 0.74, 0.72, 0.75)
	# Its nose is at +Z.
	_lay(_cube(Vector3(2.5, 2.8, 12.0)), _at(Vector3(0, 2.55, -3.6)), silver, tool)
	_lay(_cube(Vector3(2.54, 0.35, 12.02)), _at(Vector3(0, 2.7, -3.6)), Color(0.85, 0.45, 0.13), tool)
	_lay(_cube(Vector3(2.4, 2.2, 2.0)), _at(Vector3(0, 2.1, 3.9)), red, tool)
	_lay(_cube(Vector3(1.9, 1.2, 1.7)), _at(Vector3(0, 1.5, 5.6)), red, tool)
	_lay(_cube(Vector3(2.42, 0.8, 1.1)), _at(Vector3(0, 2.6, 4.2)), Color(0.06, 0.07, 0.08, 0.5), tool)
	_lay(_cube(Vector3(1.5, 1.0, 0.1)), _at(Vector3(0, 1.45, 6.5)), Color(0.7, 0.7, 0.7, 0.3), tool)
	_lay(_cube(Vector3(2.5, 0.35, 0.2)), _at(Vector3(0, 0.75, 6.6)), Color(0.7, 0.7, 0.7, 0.3), tool)
	_lay(_cube(Vector3(1.0, 0.35, 15.0)), _at(Vector3(0, 0.95, -2.0)), Color(0.08, 0.08, 0.08), tool)
	for side: float in [-1.0, 1.0]:
		for z: float in [5.6, 2.2, 1.1, -7.6, -8.8]:
			_lay(_wheel(0.52, 0.5), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(side * 1.0, 0.52, z)), Color(0.03, 0.03, 0.03), tool)
			_lay(_wheel(0.26, 0.54), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(side * 1.0, 0.52, z)), Color(0.7, 0.7, 0.7, 0.5), tool)
		_lay(_wheel(0.09, 2.8), _at(Vector3(side * 1.1, 2.9, 2.75)), Color(0.7, 0.7, 0.7, 0.3), tool)
	var mesh := tool.commit()
	stand(mesh, shade("hotel_morning", {"kind": 0}), Vector3.ZERO, _truck)
	stand(mesh, shade("hotel_morning", {"kind": 2}), Vector3.ZERO, _truck)
	_truck.hide()
	_truck_sound = loop("loop_hotel_odd_truck", Vector3(16, 1.4, 5.2), -60.0, 40.0)
	_truck_sound.unit_size = 10.0


func send_truck() -> void:
	_truck_way = 1.0 if _dice.randf() < 0.5 else -1.0
	_truck.position = Vector3(48.3 if _truck_way > 0.0 else 52.4, -0.15, -_truck_way * TRUCK_FROM)
	_truck.rotation.y = 0.0 if _truck_way > 0.0 else PI
	_truck.show()
	_truck_sound.play()


func _process(delta: float) -> void:
	if _truck_way == 0.0:
		truck_wait -= delta
		if truck_wait < 0.0:
			send_truck()
	else:
		_truck.position.z += _truck_way * TRUCK_SPEED * delta
		var off := _truck.position.z - 5.0
		var far := Vector2(35.0, off).length()
		_truck_sound.position = Vector3(16.0, 1.4, 5.2 + clampf(off * 0.05, -3.0, 3.0))
		_truck_sound.volume_db = lerpf(-7.0, -52.0, sqrt(clampf((far - 35.0) / 300.0, 0.0, 1.0)))
		_truck_sound.pitch_scale = 1.0 - 0.07 * off * _truck_way / far
		if _truck.position.z * _truck_way > TRUCK_FROM:
			_truck_way = 0.0
			truck_wait = _dice.randf_range(35.0, 80.0)
			_truck.hide()
			_truck_sound.stop()
	if _door_shade != null:
		_door_shade.visible = door == null or not door.is_open


# --- The sun and the blinds


func _build_sun() -> void:
	var middle := Vector3(15.84, (GAP.z + GAP.w) / 2.0, (GAP.x + GAP.y) / 2.0)
	var way := SUN.normalized()
	_sun = SpotLight3D.new()
	_sun.light_color = Color(1.0, 0.77, 0.50)
	_sun.spot_range = 17.0
	_sun.spot_angle = 11.5
	_sun.spot_attenuation = 0.3
	_sun.spot_angle_attenuation = 0.05
	_sun.light_specular = 0.3
	_sun.light_bake_mode = Light3D.BAKE_DISABLED
	_sun.shadow_enabled = true
	_sun.shadow_caster_mask = SHADOW_LAYER
	_sun.shadow_bias = 0.02
	_sun.shadow_normal_bias = 0.5
	_sun.shadow_blur = 0.7
	scenery.add_child(_sun)
	_sun.transform = Transform3D(Basis.looking_at(-way), middle + way * 9.0)
	_day = lamp(Vector3(15.1, 1.75, 5.2), Color(1.0, 0.88, 0.72), 1.0, 5.2, scenery)
	# What the sun cannot pass: the wall around the window, and big furniture.
	for shade_box: Array in [
			[Vector3(0.1, 3.4, 4.0), Vector3(15.86, 1.2, GAP.x - 2.0)], [Vector3(0.1, 3.4, 5.0), Vector3(15.86, 1.2, GAP.y + 2.5)],
			[Vector3(0.1, 1.6, 2.7), Vector3(15.86, GAP.z - 0.8, 5.2)], [Vector3(0.1, 1.4, 2.7), Vector3(15.86, GAP.w + 0.7, 5.2)],
			[Vector3(0.05, 1.3, 0.05), Vector3(15.85, 1.42, 5.2)],
			[Vector3(0.1, 2.6, 1.0), Vector3(10.03, 1.3, 3.0)], [Vector3(0.1, 2.6, 5.4), Vector3(10.03, 1.3, 7.2)], [Vector3(0.1, 0.5, 1.0), Vector3(10.03, 2.36, 4.0)],
			[Vector3(1.4, 0.52, 1.98), Vector3(13.3, 0.27, 3.8)], [Vector3(0.44, 0.58, 0.38), Vector3(14.45, 0.29, 2.98)], [Vector3(0.44, 0.58, 0.38), Vector3(12.1, 0.29, 2.98)]]:
		_blocker(shade_box[0], shade_box[1])
	_door_shade = _blocker(Vector3(0.1, 2.12, 1.0), Vector3(10.03, 1.06, 4.0))


func _blocker(size: Vector3, at: Vector3) -> MeshInstance3D:
	var node := part(_cube(size), at, scenery)
	node.layers = SHADOW_LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	node.ignore_occlusion_culling = true
	return node


func _build_blinds() -> void:
	var slat := BoxMesh.new()
	slat.size = Vector3(0.052, 0.0035, 2.58)
	_slats = MultiMesh.new()
	_slats.transform_format = MultiMesh.TRANSFORM_3D
	_slats.mesh = slat
	_slats.instance_count = SLATS
	_slat_material = StandardMaterial3D.new()
	_slat_material.albedo_color = Color(0.86, 0.80, 0.68)
	_slat_material.roughness = 0.5
	_slat_material.emission_enabled = true
	_slat_material.emission = Color(1.0, 0.74, 0.44)
	var node := MultiMeshInstance3D.new()
	node.multimesh = _slats
	node.material_override = _slat_material
	node.layers = 1 | SHADOW_LAYER
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	rounded(Vector3(0.07, 0.05, 2.62), 0.01, Vector3(15.755, GAP.w + 0.03, 5.2), "#d8ccb0 r0.5")
	for z: float in [4.3, 6.1]:
		cylinder(0.0015, GAP.w - GAP.z, Vector3(15.755, 1.42, z), "#e8e0cc r0.9")
	cylinder(0.004, 0.75, Vector3(15.71, 1.68, 4.02), "#e8e0cc a0.7 r0.2")
	_handle = handle("", Vector3(0.12, GAP.w - GAP.z, 2.6), Vector3(15.74, 1.42, 5.2), func(_by: Player) -> void:
		blinds = ((blinds + 1) % 3) as Blinds
		Sounds.play(self, "hotel_odd_blinds", Vector3(15.7, 1.5, 5.2), -8.0, 1.0 if blinds != Blinds.RAISED else 0.8)
		if _tween != null:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_method(_show_blinds, openness, float(blinds), 0.55 if blinds != Blinds.RAISED else 0.9).set_trans(Tween.TRANS_SINE))


## `share` is 0 closed, 1 open, 2 raised.
func _show_blinds(share: float) -> void:
	openness = share
	var tilt := deg_to_rad(lerpf(76.0, 4.0, clampf(share, 0.0, 1.0)))
	var up := clampf(share - 1.0, 0.0, 1.0)
	for i: int in SLATS:
		var hung := GAP.w - 0.02 - (i + 0.5) * (GAP.w - GAP.z) / SLATS
		var stacked := GAP.w - 0.01 - i * 0.0052
		_slats.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, tilt * (1.0 - up)), Vector3(15.755, lerpf(hung, stacked, up), 5.2)))
	var light := clampf(share, 0.0, 1.0)
	_sun.light_energy = 17.0 if share > 0.02 else 5.0
	_day.light_energy = 0.35 + 0.75 * light + 0.25 * up
	_slat_material.emission_energy_multiplier = lerpf(0.75, 0.12, light)
	_handle.prompt = ["Open the blinds", "Raise the blinds", "Close the blinds"][blinds]
