class_name PierFunHouseBridge
extends PierFunHousePart
## A plank bridge that rolls like the sea under it. It lies along Z. Each plank is a body
## that moves, so whoever stands on it goes along.

const LONG := 3.4
const WIDE := 1.3
const PLANKS := 14
const REST := 0.1 # Height of the planks in the middle when all is calm.
const SWELL := 0.06
const WAVE := 1.7 # Metres from crest to crest.
const HASTE := 2.3
const POSTS: Array[int] = [1, 4, 7, 9, 12]
const PAINTS: Array[String] = ["#a8503f r0.75", "#cfc0a0 r0.8"]

var _planks: Array[AnimatableBody3D] = []
var _ropes: Array[MeshInstance3D] = []
var _seas: Array[Node3D] = []
var _boat: Node3D
var _fish: Node3D
var _time := 0.0
var _creak: AudioStreamPlayer3D


func build() -> void:
	reach = 8.0
	var wood: Array[Material] = []
	for i: int in 3:
		var paint := Blocks.material("pier_boards").duplicate() as StandardMaterial3D
		paint.uv1_world_triplanar = false # Or the grain would swim as it moves.
		paint.uv1_offset = Vector3(0.31, 0.17, 0.43) * i
		paint.albedo_color = [Color(0.95, 0.88, 0.78), Color(0.8, 0.75, 0.7), Color(0.88, 0.7, 0.58)][i]
		wood.append(paint)
	var step := LONG / PLANKS
	for i: int in PLANKS:
		var plank := AnimatableBody3D.new()
		plank.name = "Plank%d" % (i + 1)
		add_child(plank)
		var board := rounded(Vector3(WIDE - 0.02 - 0.04 * (i * 7 % 3), 0.04, step - 0.022), 0.008, Vector3(0, -0.02, 0), "#7d7264 r0.9", plank)
		board.material_override = wood[i * 5 % 3]
		Blocks.add_shape(plank, "Shape", Vector3(WIDE, 0.04, step + 0.02), Vector3(0, -0.02, 0))
		_planks.append(plank)
		if i in POSTS:
			for side: float in [-1.0, 1.0]:
				cylinder(0.026, 0.95, Vector3(side * (WIDE / 2.0 - 0.03), 0.47, 0), PAINTS[POSTS.find(i) % 2], plank)
				ball(0.042, Vector3(side * (WIDE / 2.0 - 0.03), 0.97, 0), "#a8874a r0.6 m0.55", plank)
	for plank: AnimatableBody3D in _planks:
		_fuse_posts(plank)
	var rope := CylinderMesh.new()
	rope.top_radius = 0.013
	rope.bottom_radius = 0.013
	rope.height = 1.0
	rope.radial_segments = 6
	rope.rings = 0
	rope.material = Blocks.material("#a89468 r0.95")
	for i: int in (POSTS.size() + 1) * 4: # Two ropes on each side, tied to the bollards at both ends
		_ropes.append(part(rope, Vector3.ZERO))
	_make_sea()
	_creak = loop("loop_pier_fun_house_bridge", Vector3(0, 0.4, 0), -5.0, 11.0)
	_pose()


func woke() -> void:
	_creak.playing = awake
	if not awake and guide() != null:
		guide().lean(&"bridge")


## The height of the deck at a point along the bridge, from the prop's origin.
func height_at(z: float) -> float:
	var hold := smoothstep(LONG / 2.0, LONG / 2.0 - 0.75, absf(z))
	return 0.012 + hold * (REST + SWELL * sin(z * TAU / WAVE - _time * HASTE))


func sway_at(z: float) -> float:
	return smoothstep(LONG / 2.0, LONG / 2.0 - 1.0, absf(z)) * 0.045 * sin(_time * 1.3)


func _physics_process(delta: float) -> void:
	_time += delta
	_pose()
	var at := visitor_at()
	if guide() == null:
		return
	if absf(at.z) < LONG / 2.0 and absf(at.x) < WIDE / 2.0 and absf(at.y) < 1.0:
		var slope := atan((height_at(at.z + 0.2) - height_at(at.z - 0.2)) / 0.4)
		var much := PierFunHouseGuide.strength()
		guide().lean(&"bridge", Quaternion(Vector3.RIGHT, -slope * 0.4 * much) * Quaternion(Vector3.BACK, sin(_time * 1.3) * 0.06 * much), 6.0)
	else:
		guide().lean(&"bridge")


func _pose() -> void:
	var step := LONG / PLANKS
	for i: int in PLANKS:
		var z := -LONG / 2.0 + step * (i + 0.5)
		var slope := atan((height_at(z + step / 2.0) - height_at(z - step / 2.0)) / step)
		var roll := 0.05 * sin(_time * 1.3 + z) * smoothstep(LONG / 2.0, LONG / 2.0 - 1.0, absf(z))
		_planks[i].transform = Transform3D(Basis.from_euler(Vector3(-slope, 0, roll)), Vector3(sway_at(z), height_at(z), z))
	var tied := 0
	for side: float in [-1.0, 1.0]:
		for height: float in [0.9, 0.5]:
			var from := Vector3(side * (WIDE / 2.0 + 0.12), height, -LONG / 2.0)
			for i: int in POSTS.size() + 1:
				var to := Vector3(side * (WIDE / 2.0 + 0.12), height, LONG / 2.0)
				if i < POSTS.size():
					to = _planks[POSTS[i]].transform * Vector3(side * (WIDE / 2.0 - 0.03), height, 0)
				var along := to - from
				var up := along.normalized()
				var across := up.cross(Vector3.RIGHT).normalized()
				_ropes[tied].transform = Transform3D(Basis(up.cross(across), along, across), (from + to) / 2.0)
				tied += 1
				from = to
	for i: int in _seas.size(): # Rows of painted waves pushed to and fro, as on a stage
		var beat := _time * (1.1 + 0.13 * (i % 3)) + i * 1.9
		_seas[i].position.z = sin(beat) * 0.09
		_seas[i].position.y = cos(beat) * 0.03
	_boat.rotation.x = sin(_time * 1.2) * 0.2
	_boat.position.y = 0.52 + sin(_time * 1.2 + 1.0) * 0.04
	var leap := fmod(_time, 7.0) / 1.1 # A fish on a stick, every seven seconds
	_fish.visible = leap < 1.0
	if leap < 1.0:
		_fish.position = Vector3(1.42, 0.25 + 0.75 * sin(leap * PI), -0.8 + 1.5 * leap)
		_fish.rotation.x = lerpf(-0.9, 0.9, leap)


func _make_sea() -> void:
	const COLORS: Array[String] = ["#3f6f70 r0.85", "#2f5a62 r0.85", "#23434f r0.85"]
	for side: float in [-1.0, 1.0]:
		for row: int in 3:
			var wave := pivot(Vector3.ZERO)
			var tall := 0.3 + row * 0.13
			for crest: int in 2:
				var outline := PackedVector2Array([Vector2(1.62, 0.02), Vector2(-1.62, 0.02)])
				var rise := 0.028 if crest == 0 else 0.0
				for i: int in 61: # Curls that lean one way
					var x := -1.62 + 3.24 * i / 60.0
					var t := fposmod(x * 2.4 + row * 0.37, 1.0)
					outline.append(Vector2(x, tall + rise + 0.11 * (pow(t, 1.7) if t < 0.86 else pow((1.0 - t) / 0.14, 0.7))))
				var cut := part(Shapes.prism(outline, 0.012, Blocks.material("#cfc7ac r0.85" if crest == 0 else COLORS[row])), Vector3.ZERO, wave)
				cut.rotation.y = PI / 2.0
				cut.position.x = side * (1.0 + row * 0.28 + (0.013 if crest == 0 else 0.0))
			fuse(wave)
			_seas.append(wave)
	_boat = pivot(Vector3(-1.42, 0.52, 0.55))
	var hull := part(Shapes.prism(PackedVector2Array([Vector2(-0.22, 0.1), Vector2(0.27, 0.13), Vector2(0.17, -0.04), Vector2(-0.16, -0.04)]), 0.02, Blocks.material("#a8503f r0.75")), Vector3.ZERO, _boat)
	hull.rotation.y = PI / 2.0
	var sail := part(Shapes.prism(PackedVector2Array([Vector2(0.01, 0.16), Vector2(0.2, 0.18), Vector2(0.01, 0.56)]), 0.01, Blocks.material("#cfc0a0 r0.8")), Vector3.ZERO, _boat)
	sail.rotation.y = PI / 2.0
	cylinder(0.008, 0.5, Vector3(0, 0.34, 0), "#5e4030 r0.7", _boat)
	fuse(_boat)
	_fish = pivot(Vector3(1.42, 0.3, 0))
	var body := PackedVector2Array()
	for i: int in 14:
		body.append(Vector2(cos(TAU * i / 14.0) * 0.13, sin(TAU * i / 14.0) * 0.055))
	var silver := part(Shapes.prism(body, 0.012, Blocks.material("#9aa39a r0.6")), Vector3.ZERO, _fish)
	silver.rotation.y = PI / 2.0
	var tail := part(Shapes.prism(PackedVector2Array([Vector2(0.11, 0), Vector2(0.21, 0.07), Vector2(0.18, 0), Vector2(0.21, -0.07)]), 0.012, Blocks.material("#a8503f r0.75")), Vector3.ZERO, _fish)
	tail.rotation.y = PI / 2.0
	ball(0.012, Vector3(-0.008, 0.015, 0.085), "#1a1715 r0.95", _fish)
	fuse(_fish)


## The board keeps its own wood. The posts and knobs on it become one.
func _fuse_posts(plank: AnimatableBody3D) -> void:
	var board := plank.get_child(0)
	if plank.get_child_count() < 3:
		return
	plank.remove_child(board)
	fuse(plank)
	plank.add_child(board)
