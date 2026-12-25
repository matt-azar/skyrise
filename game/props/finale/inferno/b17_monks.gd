class_name B17Monks
extends Prop
## The hypocrites: two files that go round the sixth ditch for ever, so slowly that they hardly seem to
## move. Where the way is narrow they go shoulder to shoulder and nobody gets through, unless `parted`.

const ROAD := 32.0 # These are also in tools/finale/land/b17.py.
const THROAT := 22.0
const COUNT := 140
const SPEED := 0.55 ## Meters a second. They take it in steps.
const STEP := 0.42 ## Meters.
const WIDE := 1.25 ## From the middle of the road to each file.
const TIGHT := 0.64
const NEAR := 17.0 ## Meters within which they are drawn well.
const MOST_NEAR := 26
const GILDING := 0.6

## True when they make room for the player: for one in their own cloak, and once the act is done.
var parted := false:
	set(value):
		parted = value
		if is_node_ready():
			_barrier.disabled = value

var _went := 0.0
var _files: Array[float] = [] # How far each stands from the middle of the road now.
var _seeds: Array[float] = []
var _meshes: Array[MultiMesh] = [] # Two kinds well drawn, then the same two plainer.
var _barrier: CollisionShape3D
var _pit: B17Pit
var _angles: PackedFloat32Array = []
var _still := 1.0


static func of(node: Node) -> B17Monks:
	return node.get_tree().get_first_node_in_group(&"b17_monks") as B17Monks


func _ready() -> void:
	add_to_group(&"b17_monks")
	_pit = B17Pit.of(self)
	var dice := RandomNumberGenerator.new()
	dice.seed = 23
	for i: int in COUNT:
		_files.append(WIDE if i % 2 else -WIDE)
		_seeds.append(dice.randf())
	# They crowd before the narrow place: a table from an even way round to the real angle.
	for i: int in 721:
		var u := i * 0.5
		var a := u
		for _round: int in 30:
			a -= (_evenly(a) - u) / (1.0 + 1.0 / pow(cosh((a - THROAT) / 7.0), 2.0)) * 0.8
		_angles.append(a)
	var material := _pit.stone(Color("#6b6d73"), GILDING)
	material.set_shader_parameter(&"many", true)
	material.set_shader_parameter(&"lead_within", true)
	material.set_shader_parameter(&"rim", 0.5)
	for i: int in 4:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = FinaleFigures.mesh(["b17_monk_a", "b17_monk_b", "b17_monk_a_far", "b17_monk_b_far"][i])
		many.instance_count = COUNT
		many.visible_instance_count = 0
		many.custom_aabb = AABB(Vector3(-36, -20, -36), Vector3(72, 5, 72))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_meshes.append(many)
	var body := StaticBody3D.new()
	add_child(body)
	_barrier = _wall(body, THROAT, 1.6, 4.5)
	_barrier.disabled = parted
	for degrees: float in [-9.0, 84.0]: # Under the fallen bridges it is too dark and too full.
		_wall(body, degrees, 1.0, 4.0)
		var quad := QuadMesh.new()
		quad.size = Vector2(4.6, 4.0)
		var dark := part(quad, B17Pit.on(degrees, ROAD, -16.7))
		dark.rotation.y = deg_to_rad(degrees + (90.0 if degrees < 0.0 else -90.0))
		var black := StandardMaterial3D.new()
		black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		black.albedo_color = Color("#040405")
		dark.material_override = black
	loop("loop_b17_monks", B17Pit.on(30.0, ROAD, -17.0), -6.0, 34.0).play()


## How high the road is at an angle.
func road(degrees: float) -> float:
	var row: Array = _pit.places.road
	var at := fposmod(degrees, 360.0) / 4.0
	return lerpf(row[int(at) % row.size()], row[(int(at) + 1) % row.size()], fposmod(at, 1.0))


## Everybody stops for a moment, such as when lead strikes stone.
func startle() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_still", 0.0, 0.15)
	tween.tween_interval(3.5)
	tween.tween_property(self, "_still", 1.0, 2.5)


func _process(delta: float) -> void:
	var who := get_tree().get_first_node_in_group(&"player") as Player
	if who == null:
		return
	_went += SPEED * _still * delta
	var eye := to_local(who.global_position)
	var turn := rad_to_deg(atan2(eye.x, eye.z))
	var out := Vector2(eye.x, eye.z).length()
	var lens := to_local(get_viewport().get_camera_3d().global_position)
	var beside := absf(eye.y + 18.0) < 2.5 and out > 27.0 and out < 38.0
	var counts: Array[int] = [0, 0, 0, 0]
	var light: Array = _pit.places.road_light
	for i: int in COUNT:
		var own := _went + _seeds[i] * STEP
		var steps := own / STEP
		var share := fposmod(steps, 1.0)
		var far := (floorf(steps) + smoothstep(0.25, 0.9, share)) * STEP # One foot, then the other.
		var angle := _angle_of(i * 360.0 / COUNT + rad_to_deg(far / ROAD))
		var side := 1.0 if i % 2 else -1.0
		var bed := smoothstep(9.0, 4.5, absf(angle - B17Pit.STAKED.x)) # They keep to one side of whoever lies there.
		var narrow := smoothstep(6.5, 3.0, absf(angle - THROAT))
		var wanted := side * lerpf(WIDE, 1.18 if parted else TIGHT, narrow) - bed * (0.45 if side < 0.0 else 1.45)
		if beside and (parted or narrow < 0.5):
			var close := smoothstep(3.4, 1.7, absf(deg_to_rad(wrapf(angle - turn, -180.0, 180.0))) * ROAD)
			if close > 0.0:
				var room := out - ROAD + side * 1.12
				if absf(room) > 2.6: # No room on that side.
					room = out - ROAD - side * 1.12
				wanted = lerpf(wanted, clampf(maxf(wanted, room) if room > out - ROAD else minf(wanted, room), -2.3, 2.6), close)
		_files[i] = lerpf(_files[i], wanted, 1.0 - exp(-1.6 * delta))
		var sway := sin(steps * PI) # From one foot to the other.
		var at := B17Pit.on(angle, ROAD + _files[i], road(angle) + 0.02 * absf(sway))
		var near := Vector2(at.x - lens.x, at.z - lens.z).length_squared() < NEAR * NEAR and absf(at.y - lens.y) < 9.0 and counts[i / 2 % 2] < MOST_NEAR
		var kind := (i / 2) % 2 + (0 if near else 2)
		var turned := Basis(Vector3.UP, deg_to_rad(angle + 90.0) + (_seeds[i] - 0.5) * 0.3) * Basis(Vector3.BACK, 0.045 * sway) * Basis(Vector3.RIGHT, 0.03 * sin(steps * TAU))
		_meshes[kind].set_instance_transform(counts[kind], Transform3D(turned.scaled(Vector3.ONE * (0.98 + 0.12 * _seeds[i])), at))
		var seen: Array = light[int(fposmod(angle, 360.0) / 4.0) % light.size()]
		_meshes[kind].set_instance_custom_data(counts[kind], Color(seen[0], seen[1], _seeds[i], GILDING * (0.75 + 0.5 * _seeds[(i * 7) % COUNT])))
		counts[kind] += 1
	for kind: int in 4:
		_meshes[kind].visible_instance_count = counts[kind]


func _evenly(a: float) -> float:
	return a + 7.0 * (tanh((a - THROAT) / 7.0) - tanh((0.0 - THROAT) / 7.0)) - a * 14.0 / 360.0


func _angle_of(even: float) -> float:
	var at := fposmod(even, 360.0) * 2.0
	return lerpf(_angles[int(at)], _angles[mini(int(at) + 1, 720)], fposmod(at, 1.0))


func _wall(body: StaticBody3D, degrees: float, thick: float, tall: float) -> CollisionShape3D:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(thick, tall, 9.0)
	solid.shape = shape
	solid.position = B17Pit.on(degrees, ROAD + 0.8, -18.5 + tall / 2.0)
	solid.rotation.y = deg_to_rad(degrees)
	body.add_child(solid)
	return solid
