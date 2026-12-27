class_name P85Planting
extends FinaleAct
## Restraint. Dante's tree bends down and offers a ripe fruit. Whoever eats it is offered another.
## Planted in the open earth, it becomes the tree whose boughs are the way up to the next terrace.

const GROWING := 21.0 ## Seconds.
const EARTH := preload("res://game/props/finale/purgatorio/p85_earth.gdshader")
const BOUGHS := 5
const HINGE := 3.0 ## How high the boughs that bend down stand on the trunk.
const LONG := 1.6 ## How large the bough is.
const BOUGH_LONG := 2.4 ## In its own meters, as in p85_bend.gdshaderinc and p85_trees.py.
const STALK := 0.13 ## The same for the stalk of its fruit.
const FRUIT_SIZE := 1.4
const REACH := 6.4 ## They feel somebody this near to the tree.
const RIPENS := 3.2 ## Seconds.
const OFFERED := 3 ## The bough that pictures show.
const CLODS := 34 ## Lumps of earth that are thrown out of the hole, and roll back into it.
const KEEP_OFF := 4.3 ## While it grows.
const HELD_LONG := 1.3 ## Seconds that each part of the planting takes.

enum Stage { CLOSED, OPEN, LAID, COVERED, GROWING, GROWN }

var stage := Stage.CLOSED
var share := 0.0 ## How far the tree has grown, from 0 to 1.
var eaten := 0
var planting: PropStation

var _data: Dictionary
var _ring := Vector3.ZERO
var _tree := Vector3.ZERO
var _toward := Vector3.FORWARD # From the ring's middle to where it is open.
var _boughs: Array[Node3D] = []
var _bends: Array[float] = []
var _hangs: Array[Node3D] = [] # The stalk of each, and under it the fruit.
var _bough_woods: Array[ShaderMaterial] = []
var _bough_leaves: Array[ShaderMaterial] = []
var _ripe: Array[float] = []
var _handles: Array[Interactable] = []
var _earth: ShaderMaterial
var _seed: MeshInstance3D # The fruit in the earth.
var _shell: MeshInstance3D
var _clods: MultiMesh
var _paths: Array[Dictionary] = [] # Of each: which way it is thrown, how far, when, and how large it is.
var _stream: MeshInstance3D
var _work := 0.0
var _busy := false
var _grown: Node3D
var _bark: ShaderMaterial
var _steps: ShaderMaterial
var _leaves: ShaderMaterial
var _blossom: ShaderMaterial
var _fruit: ShaderMaterial
var _shoot: MultiMeshInstance3D
var _barrier: CollisionShape3D
var _petals: CPUParticles3D
var _solids: Array[CollisionShape3D] = []
var _safe := Vector3.ZERO
var _dip: Tween
var _falling := false


func _build() -> void:
	_data = P85.data()
	_ring = P85.place(_data.ring)
	_tree = P85.place(_data.tree)
	_toward = Vector3(cos(float(_data.ring_gap)), 0, sin(float(_data.ring_gap)))
	_open_earth()
	for i: int in BOUGHS:
		_hang_bough(i)
	_stand_grown()
	Finale.of(self).news.connect(func(what: StringName) -> void:
		if what == &"act_done" and stage < Stage.GROWING:
			_grow())


func _show_done() -> void:
	stage = Stage.GROWN
	_earth.set_shader_parameter(&"heave", 1.0)
	_seed.hide()
	planting.enabled = false
	_grown.show()
	_show_growth(1.0)
	_end_growth()


func focus() -> Vector3:
	if stage == Stage.GROWN or is_done():
		return to_global(P85.place(_data.ledge) + Vector3.UP)
	return to_global(_ring if Hands.has(self, "p85_fruit") or stage >= Stage.LAID else _tree + Vector3.UP * 2.0)


# The fruit.

func _hang_bough(i: int) -> void:
	var node := pivot(_tree + Vector3(0.24 * sin(HINGE * 0.62), HINGE, 0.17 * sin(HINGE * 0.8 + 1.0))) # In the middle of the trunk.
	node.rotation.y = TAU * (i + 0.5) / BOUGHS
	var bent := pivot(Vector3.ZERO, node)
	bent.scale = Vector3.ONE * LONG
	var wood := P85.bark(self, true, {"gray": 0.35, "tint": Color("#e0c6a4"), "mossy": 0.2})
	P85.shown(P85.mesh("bough", "bark"), wood, bent).extra_cull_margin = 3.0
	var sprays := P85.leaf(self, {"glow": 0.85, "larger": 0.72})
	P85.strew(P85.cloud("bough_leaves", P85.mesh("spray", "near")), sprays, bent).extra_cull_margin = 3.0
	# The fruit hangs straight down from the bough's end, whichever way that is turned.
	var stalk := pivot(Vector3.ZERO, node)
	P85.shown(P85.mesh("bough", "stalk"), P85.bark(self, true, {"gray": 0.2, "bright": 1.1, "tint": Color("#c9b878"), "mossy": 0.0}), stalk, Transform3D(Basis.from_scale(Vector3.ONE * FRUIT_SIZE)))
	var hang := pivot(Vector3.DOWN * (STALK - 0.010) * FRUIT_SIZE, stalk)
	P85.shown(P85.mesh("fruit", "apple"), P85.fruit(self, "dante", {"alone": true, "gold": 0.14}), hang, Transform3D(Basis.from_scale(Vector3.ONE * FRUIT_SIZE), Vector3.DOWN * 0.062 * FRUIT_SIZE))
	var take := handle("Take the fruit", Vector3.ONE * 0.42, Vector3.DOWN * (STALK + 0.05) * FRUIT_SIZE, func(_by: Player) -> void: take_fruit(i), stalk)
	take.enabled = false
	take.collision_layer = 0
	_boughs.append(node)
	_bends.append(0.0)
	_hangs.append(hang)
	_bough_woods.append(wood)
	_bough_leaves.append(sprays)
	_ripe.append(1.0)
	_handles.append(take)


## The player takes the fruit of a bough.
func take_fruit(i: int) -> void:
	_ripe[i] = 0.0
	sound("greenhouse_rustle", _hangs[i].global_position - global_position, -8.0, 1.1)
	sound("moby_bower_leaves", _tree + Vector3.UP * 4.0, -14.0)
	Hands.of(player()).take(fruit_held())


func fruit_held() -> Held:
	var held := Held.new(&"p85_fruit", "Ripe fruit", Vector3(0.1, 0.1, 0.1))
	held.verb = "Eat"
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3(0.14, -0.27, -0.46))
	P85.shown(P85.mesh("fruit", "apple_fine"), P85.fruit(self, "dante", {"alone": true, "gold": 0.14}), held, Transform3D(Basis(Vector3.BACK, 0.25).scaled(Vector3.ONE * 0.98), Vector3(0.0, 0.05, 0.0)))
	held.on_use = func(by: Player) -> void: _eat(by)
	return held


## Nothing follows but the next one.
func _eat(by: Player) -> void:
	eaten += 1
	Hands.of(by).discard()
	sound("bite", to_local(by.camera.global_position), -6.0)
	sound("moby_bower_leaves", _tree + Vector3.UP * 5.0, -9.0, 0.8)
	var ground := FinaleGround.of(self)
	var sun: Dictionary = ground.look.key_a
	var orchard := P85Orchard.of(self)
	if _dip != null:
		_dip.kill()
	_dip = create_tween()
	_dip.tween_method(func(low: float) -> void:
		ground.shine("key_a", Color(String(sun.color)).lerp(Color("#ff8f4a"), low * 0.6), float(sun.energy) * (1.0 - 0.42 * low))
		orchard.bare("dante", low * 0.42), 0.0, 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	_dip.tween_interval(0.6)
	_dip.tween_method(func(low: float) -> void:
		ground.shine("key_a", Color(String(sun.color)).lerp(Color("#ff8f4a"), low * 0.6), float(sun.energy) * (1.0 - 0.42 * low))
		orchard.bare("dante", low * 0.42), 1.0, 0.0, 6.0).set_trans(Tween.TRANS_SINE)


## The nearest bough comes down to whoever stands by the tree with nothing of it with them.
func _bend(delta: float) -> void:
	var at := player_at()
	var from := at - _tree
	from.y = 0.0
	var wants := stage < Stage.LAID and from.length() < REACH and at.y < 3.0 and not Hands.has(self, "p85_fruit") and player().station == null
	var way := atan2(from.x, from.z)
	for i: int in BOUGHS:
		var rest := TAU * (i + 0.5) / BOUGHS
		var off := angle_difference(rest, way)
		var here := wants and absf(off) <= PI / BOUGHS + 0.04
		if here or _bends[i] > 0.0 or _ripe[i] < 1.0:
			_ripe[i] = minf(1.0, _ripe[i] + delta / RIPENS)
			_bends[i] = move_toward(_bends[i], 1.0 if here and _ripe[i] > 0.25 else 0.0, delta / 2.4)
			_hangs[i].scale = Vector3.ONE * _ripeness(i)
			if here:
				if _bends[i] < 0.05 and not _handles[i].has_meta(&"heard"):
					_handles[i].set_meta(&"heard", true)
					sound("finale_p85_bough", _tree + from.normalized() * 2.0 + Vector3.UP * 2.6, -9.0)
				_boughs[i].rotation.y = lerp_angle(_boughs[i].rotation.y, rest + clampf(off, -0.5, 0.5), 1.0 - exp(-1.6 * delta))
		elif _handles[i].has_meta(&"heard"):
			_handles[i].remove_meta(&"heard")
		_pose_bough(i)
		var ready := _bends[i] > 0.72 and _ripe[i] > 0.9
		if ready != _handles[i].enabled:
			_handles[i].enabled = ready
			_handles[i].collision_layer = Interactable.LAYER if ready else 0


## How large the fruit of a bough is, from almost nothing to 1. It grows from the end of its stalk, which stays.
func _ripeness(i: int) -> float:
	return maxf(0.001, smoothstep(0.25, 1.0, _ripe[i]))


func _pose_bough(i: int) -> void:
	var bend := smoothstep(0.0, 1.0, _bends[i])
	(_hangs[i].get_child(0) as MeshInstance3D).mesh = P85.mesh("fruit", "apple_fine" if bend > 0.0 else "apple") # Finer while it is near.
	var time := Time.get_ticks_msec() / 1000.0
	var breath := sin(time * 1.1 + i) * 0.012
	var bent := _boughs[i].get_child(0) as Node3D
	bent.rotation.x = lerpf(-0.24, 0.03, bend) + breath * 0.5
	var arch := lerpf(0.30, 0.90, bend) + breath * (1.0 + bend)
	_bough_woods[i].set_shader_parameter(&"arch", arch)
	_bough_leaves[i].set_shader_parameter(&"arch", arch)
	_bough_leaves[i].set_shader_parameter(&"hinge", bent.global_transform)
	var stalk := _boughs[i].get_child(1) as Node3D
	stalk.position = bent.transform * end_of(arch)
	# It swings a little, and more while the bough is on its way.
	var way := 1.0 + 3.0 * sin(PI * _bends[i])
	stalk.rotation = Vector3(sin(time * 1.7 + i * 2.0) * 0.022 * way, 0, sin(time * 1.3 + i) * 0.020 * way)


## Where the end of a bough is that is bent by `arch`, as in p85_bend.gdshaderinc.
static func end_of(arch: float) -> Vector3:
	return Vector3(0, -(arch / 3.0 - pow(arch, 3.0) / 42.0), 1.0 - arch * arch / 10.0 + pow(arch, 4.0) / 216.0) * BOUGH_LONG


# The planting.

func _open_earth() -> void:
	_earth = P85.material(EARTH, self, {"soil": load("res://art/textures/greenhouse_soil/color.jpg"), "soil_normal": load("res://art/textures/greenhouse_soil/normal.jpg")})
	P85.shown(P85.mesh("earth", "earth"), _earth, self, Transform3D(Basis.IDENTITY, _ring))
	_seed = P85.shown(P85.mesh("fruit", "apple_fine"), P85.fruit(self, "dante", {"alone": true, "gold": 0.14}), self, Transform3D(Basis(Vector3.BACK, 0.5), _ring + Vector3.DOWN * 0.03))
	_seed.hide()
	var eye := _ring + _toward * 0.56 + Vector3.UP * 0.66
	planting = station("Kneel at the open earth", "", Vector3(3.6, 0.9, 3.6), _ring + Vector3.UP * 0.35, eye, _ring + Vector3.UP * 0.05)
	_lay_clods()
	_shell = P85.carved("shell", P85.marble(self, Color("#e8d5bd"), 0.35, {"weather": 0.0}), self, Transform3D.IDENTITY)
	_shell.hide()
	var fall := CylinderMesh.new()
	fall.top_radius = 0.012
	fall.bottom_radius = 0.022
	fall.height = 0.30
	fall.radial_segments = 7
	fall.rings = 1
	_stream = P85.shown(fall, P85.material(P85Orchard.WATER, self, {"flows": 1.0, "deep": Color("#9db0a4")}), self)
	_stream.hide()


## The clods lie on the rim of the hole once they are out of it.
func _lay_clods() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 85
	var near: Array[Vector3] = []
	for point: Vector3 in Shapes.arrays_of(P85.mesh("earth", "earth"))[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		if absf(Vector2(point.x, point.z).length() - 0.35) < 0.13:
			near.append(point)
	_clods = MultiMesh.new()
	_clods.transform_format = MultiMesh.TRANSFORM_3D
	_clods.mesh = FinaleClod.make(16, 10)
	_clods.instance_count = CLODS
	for i: int in CLODS:
		var stroke := i % 3 # As the ground gives three times.
		_paths.append({"way": TAU * (i + dice.randf_range(-0.4, 0.4)) * 0.382, "from": dice.randf_range(0.0, 0.10), "to": dice.randf_range(0.27, 0.43), "at": (stroke + dice.randf_range(0.05, 0.55)) / 3.0,
				"size": lerpf(0.012, 0.034, pow(dice.randf(), 2.0)), "turn": Vector3(dice.randf(), dice.randf(), dice.randf()) * TAU, "high": dice.randf_range(0.07, 0.17)})
		var goal := Vector2.from_angle(float(_paths[i].way)) * float(_paths[i].to)
		var best := INF
		for point: Vector3 in near: # The earth is raked in rows, so it isn't level.
			var far := Vector2(point.x, point.z).distance_squared_to(goal)
			if far < best:
				best = far
				_paths[i]["ground"] = point.y
	var node := MultiMeshInstance3D.new()
	node.multimesh = _clods
	node.material_override = P85.marble(self, Color("#1d140e"), 1.0, {"weather": 0.0, "rim": -0.05, "veins": 0.0})
	node.position = _ring
	add_child(node)
	_move_clods(0.0)


## `out` runs from 0, where they are still in the ground, to 1, where all lie around the hole. `rim` is how high it stands.
func _move_clods(out: float, rim := 1.0) -> void:
	for i: int in CLODS:
		var path := _paths[i]
		var t := clampf((out - float(path.at)) / 0.15, 0.0, 1.0)
		var size := float(path.size) * smoothstep(0.0, 0.2, t)
		var far := lerpf(path.from, path.to, t)
		var off := far - 0.33
		var lies := float(path.ground) + rim * 0.075 * exp(-off * off * 100.0) + float(path.size) * 0.35
		var at := Vector3(cos(float(path.way)) * far, lerpf(-0.10, lies, t) + sin(t * PI) * float(path.high), sin(float(path.way)) * far)
		var turned := Basis.from_euler((path.turn as Vector3) + Vector3(t * 5.0, 0.0, t * 3.0))
		_clods.set_instance_transform(i, Transform3D(turned.scaled(Vector3.ONE * maxf(size, 0.0001)), at))


func _leave() -> void:
	_shell.hide()
	_stream.hide()


func _tell() -> void:
	match stage:
		Stage.CLOSED:
			planting.say_hint("[Space]  Hold to open the earth      [Esc]  Stand up")
		Stage.OPEN:
			planting.say_hint("[Space]  Lay the fruit in the earth      [Esc]  Stand up" if Hands.has(self, "p85_fruit") else "The earth is open and empty.      [Esc]  Stand up")
		Stage.LAID:
			planting.say_hint("[Space]  Hold to close the earth      [Esc]  Stand up")
		Stage.COVERED:
			planting.say_hint("[Space]  Hold to pour the water      [Esc]  Stand up")


func _plant(delta: float) -> void:
	if not planting.in_use():
		if planting.has_meta(&"told"):
			planting.remove_meta(&"told")
			_leave()
			_work = 0.0 if stage != Stage.CLOSED else _work
		planting.prompt = "Lay the fruit in the earth" if stage == Stage.OPEN and Hands.has(self, "p85_fruit") else "Kneel at the open earth"
		return
	if not planting.has_meta(&"told"):
		planting.set_meta(&"told", true)
		_tell()
	if _busy:
		return
	var held := planting.is_held()
	match stage:
		Stage.CLOSED:
			if _worked(delta, held, "greenhouse_soil"):
				stage = Stage.OPEN
			_earth.set_shader_parameter(&"hole", smoothstep(0.0, 1.0, _work) if stage == Stage.CLOSED else 1.0)
			_move_clods(_work if stage == Stage.CLOSED else 1.0)
		Stage.OPEN:
			if held and Hands.has(self, "p85_fruit"):
				_lay()
		Stage.LAID:
			if _worked(delta, held, "greenhouse_soil"):
				stage = Stage.COVERED
				_seed.hide()
			var done := smoothstep(0.0, 1.0, _work) if stage == Stage.LAID else 1.0
			_earth.set_shader_parameter(&"hole", 1.0 - done)
			_earth.set_shader_parameter(&"mound", done)
			_move_clods(1.0 - (_work if stage == Stage.LAID else 1.0), 1.0 - done)
		Stage.COVERED:
			var poured := _worked(delta, held, "finale_b12_pour")
			_earth.set_shader_parameter(&"wet", _work if not poured else 1.0)
			_pour(_work, held)
			if poured:
				_leave()
				_grow()


## Work done by holding the key, some of it at a time. True once it is finished.
func _worked(delta: float, held: bool, noise: String) -> bool:
	if not held:
		return false
	var before := int(_work * 3.0)
	if _work == 0.0 or int((_work + delta / (HELD_LONG * 1.6)) * 3.0) > before and _work < 0.9:
		sound(noise, _ring, -5.0, randf_range(0.9, 1.1))
	_work += delta / (HELD_LONG * 1.6)
	if _work < 1.0:
		return false
	_work = 0.0
	_after.call_deferred()
	return true


func _after() -> void:
	if planting.in_use():
		_tell()


func _pour(done: float, held: bool) -> void:
	var side := Vector3.UP.cross(_toward).normalized()
	var tip := smoothstep(0.0, 0.15, done) * (0.75 if held or done > 0.0 else 0.0)
	_shell.show()
	_shell.transform = Transform3D(Basis(side, Vector3.UP, _toward) * Basis(Vector3.RIGHT, -tip), _ring + _toward * 0.17 + Vector3.UP * 0.37 + side * 0.07)
	_stream.visible = held and done > 0.10
	_stream.position = _ring + _toward * 0.045 + Vector3.UP * 0.19 + side * 0.07


func _lay() -> void:
	_busy = true
	Hands.of(player()).discard()
	_seed.show()
	var from := _ring + Vector3.UP * 0.31 + _toward * 0.06
	var fall := create_tween()
	fall.tween_method(func(t: float) -> void:
		_seed.position = from.lerp(_ring + Vector3.DOWN * 0.03, t), 0.0, 1.0, 1.5).set_trans(Tween.TRANS_SINE)
	fall.tween_callback(func() -> void:
		sound("greenhouse_soil", _ring, -12.0, 1.2)
		_busy = false
		stage = Stage.LAID
		_tell())


## The player carries nothing of the tree once the planting is over.
func _put_away() -> void:
	if Hands.has(self, "p85_fruit"):
		Hands.of(player()).discard()


## For pictures: a moment of the planting, or of the growing.
func show_at(what: String, much := 0.45) -> void:
	_busy = true
	_put_away()
	match what:
		"dig":
			_earth.set_shader_parameter(&"hole", much * 1.4)
			_move_clods(much)
		"lay":
			_earth.set_shader_parameter(&"hole", 1.0)
			_seed.show()
			_seed.position = _ring + Vector3.UP * 0.17 + _toward * 0.045
			_move_clods(1.0)
		"close":
			_seed.hide()
			_earth.set_shader_parameter(&"hole", 0.4)
			_earth.set_shader_parameter(&"mound", 0.6)
			_move_clods(1.0 - much, 0.4)
		"pour":
			_earth.set_shader_parameter(&"mound", 1.0)
			_earth.set_shader_parameter(&"wet", much)
			_pour(much, true)
		"fruit":
			Hands.of(player()).take(fruit_held())
			Hands.of(player()).item.reparent(planting.view, false)
			Hands.of(player()).item.transform = Hands.of(player()).item.pose
			var at := _tree + Vector3(-1.7, 1.67, -4.9)
			planting.view.global_transform = global_transform * Transform3D(Basis.looking_at(_tree + Vector3.UP * 1.9 - at), at)
		"offer": # The bough on the side of the sea, with its fruit as ripe as `much`.
			set_physics_process(false)
			_bends[OFFERED] = 1.0
			_ripe[OFFERED] = much
			_hangs[OFFERED].scale = Vector3.ONE * _ripeness(OFFERED)
			_pose_bough(OFFERED)
			var stalk := _boughs[OFFERED].get_child(1) as Node3D
			var fruit := to_local(stalk.global_position) + Vector3.DOWN * 0.2
			var out_ := (fruit - _tree) * Vector3(1, 0, 1)
			var eye := fruit + out_.normalized() * 0.75 + Vector3(0.55, 0.22, 0.0)
			planting.view.global_transform = global_transform * Transform3D(Basis.looking_at(fruit + Vector3.UP * 0.12 - eye), eye)
		"grow":
			_leave()
			_grown.show()
			_show_growth(much)
			var from := _ring + _toward * 8.5 + Vector3.UP * 1.6
			planting.view.global_transform = global_transform * Transform3D(Basis.looking_at(_ring + Vector3.UP * lerpf(0.8, 7.0, smoothstep(0.0, 0.5, much)) - from), from)


# The tree.

func _stand_grown() -> void:
	_grown = pivot(_ring)
	_bark = P85.bark(self, false, {"bright": 0.85, "gray": 0.35, "tint": Color("#d9bd97"), "mossy": 0.25, "grow": 0.0})
	_steps = P85.bark(self, false, {"bright": 1.05, "gray": 0.3, "tint": Color("#e2c69c"), "mossy": 0.5, "many": true, "grow": 0.0})
	_leaves = P85.leaf(self, {"glow": 1.15, "grow": 0.0})
	_blossom = P85.leaf(self, {"grow": 0.0, "larger": 1.55, "glow": 2.2})
	_fruit = P85.fruit(self, "dante", {"grow": 0.0, "larger": 1.45, "gold": 0.3})
	P85.shown(P85.mesh("grown", "bark"), _bark, _grown)
	P85.strew(P85.cloud("grown_steps", P85.mesh("step", "step")), _steps, _grown)
	P85.strew(P85.cloud("grown_leaves", P85.mesh("spray", "near")), _leaves, _grown, Transform3D.IDENTITY, 0.0, 10.0)
	P85.strew(P85.cloud("grown_leaves", P85.mesh("spray", "far"), 0.85), _leaves, _grown, Transform3D.IDENTITY, 10.0)
	P85.strew(P85.cloud("grown_blossom", P85.mesh("spray", "far")), _blossom, _grown).name = "Blossom"
	P85.strew(P85.cloud("grown_fruit", P85.mesh("fruit", "apple")), _fruit, _grown, Transform3D.IDENTITY, 0.0, 9.0)
	P85.strew(P85.cloud("grown_fruit", P85.mesh("fruit", "apple_far")), _fruit, _grown, Transform3D.IDENTITY, 9.0)
	_shoot = P85.strew(_tuft(), P85.leaf(self, {"glow": 1.3}), _grown)
	for part_: String in ["solid", "rail"]:
		var solid := P85.add_solid(self, P85.mesh("grown", part_), Transform3D(Basis.IDENTITY, _ring))
		(solid.shape as ConcavePolygonShape3D).backface_collision = true
		_solids.append(solid)
	_solids.append(_post(0.72, 11.0))
	_barrier = _post(KEEP_OFF - 0.4, 5.0)
	for shape: CollisionShape3D in _solids + [_barrier]:
		shape.disabled = true
	_petals = CPUParticles3D.new()
	var petal := QuadMesh.new()
	petal.size = Vector2(0.026, 0.02)
	_petals.mesh = petal
	var white := P85.fruit(self, "apple", {"alone": true, "skin": Color("#fff0ea"), "blush": Color("#ffd9d6"), "gloss": 0.0, "stem": Color("#fff0ea")})
	_petals.material_override = white
	_petals.amount = 420
	_petals.lifetime = 6.0
	_petals.explosiveness = 0.0
	_petals.one_shot = true
	_petals.emitting = false
	_petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_petals.emission_sphere_radius = 5.2
	_petals.position = Vector3(0, 12.6, 0)
	_petals.gravity = Vector3(0.12, -0.55, -0.1)
	_petals.damping_min = 0.1
	_petals.damping_max = 0.3
	_petals.initial_velocity_max = 0.4
	_petals.spread = 180.0
	_petals.angular_velocity_min = -160.0
	_petals.angular_velocity_max = 160.0
	_petals.particle_flag_rotate_y = true
	_petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grown.add_child(_petals)
	_grown.hide()


func _post(radius: float, high: float) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = high
	node.shape = shape
	node.position = _ring + Vector3.UP * (high / 2.0 - 0.3)
	add_child(node)
	return node


## The young crown, which rides on the tip of the stem until the boughs come out: leaves, and buds among them.
func _tuft() -> MultiMesh:
	var buffer := PackedFloat32Array()
	for i: int in 96:
		var up := (i + 0.5) / 96.0
		var a := i * 2.4
		var wide := sin(PI * pow(up, 0.75)) * 0.62 + 0.05
		var from := Vector3(cos(a) * wide * 0.55, (up - 0.62) * 1.5, sin(a) * wide * 0.55)
		var way := Vector3(cos(a) * (1.0 - up * 0.6), 0.25 + up, sin(a) * (1.0 - up * 0.6)).normalized()
		var side := way.cross(Vector3.UP).normalized()
		var bud := i % 9 == 4
		var turned := Basis(side, way, side.cross(way)).scaled(Vector3.ONE * (0.30 if bud else 0.44 - 0.12 * up))
		buffer.append_array([turned.x.x, turned.y.x, turned.z.x, from.x, turned.x.y, turned.y.y, turned.z.y, from.y, turned.x.z, turned.y.z, turned.z.z, from.z, 3.0 if bud else [0.0, 1.0, 2.0][i % 3], 0.65 + 0.35 * up, fposmod(i * 0.37, 1.0), 0.0])
	return P85.many(buffer, P85.mesh("spray", "near"))


func _grow() -> void:
	stage = Stage.GROWING
	planting.enabled = false
	_seed.hide()
	_put_away()
	if planting.in_use():
		planting.leave()
	_keep_off()
	_barrier.set_deferred(&"disabled", false)
	_grown.show()
	_show_growth(0.0)
	sound("finale_p85_grow", _ring + Vector3.UP * 3.0, 2.0)
	var up := create_tween()
	up.tween_method(_show_growth, 0.0, 1.0, GROWING)
	up.tween_callback(func() -> void:
		_end_growth()
		if not is_done():
			finish()
			get_tree().create_timer(1.4, false).timeout.connect(func() -> void: PurgatorioMark.release(player(), Finale.marks())))
	var ground := FinaleGround.of(self)
	var sun: Dictionary = ground.look.key_a
	var glow := create_tween()
	for goal: float in [1.22, 1.0]:
		glow.tween_method(func(much: float) -> void: ground.shine("key_a", Color(String(sun.color)), float(sun.energy) * much), 2.22 - goal, goal, GROWING * 0.5).set_trans(Tween.TRANS_SINE)


## Whoever stands in the ring is set down before it, looking at the shoot.
func _keep_off() -> void:
	var at := player_at()
	var from := Vector3(at.x - _ring.x, 0, at.z - _ring.z)
	if from.length() > KEEP_OFF or at.y > 4.0:
		return
	var there := _ring + _toward * KEEP_OFF
	var way := -_toward
	player().place(to_global(Vector3(there.x, maxf(at.y, 0.12), there.z)), atan2(-way.x, -way.z), -0.12)


func _show_growth(done: float) -> void:
	share = done
	var wood := done / 0.80
	_bark.set_shader_parameter(&"grow", wood if wood < 1.3 else 9.0)
	_steps.set_shader_parameter(&"grow", wood if wood < 1.3 else 9.0)
	_leaves.set_shader_parameter(&"grow", wood * 0.98 if done < 1.0 else 9.0)
	# Some of the blossom falls when the fruit sets, and most of it stays.
	_blossom.set_shader_parameter(&"grow", maxf(wood * 0.98 if done < 0.6 else 0.735, 0.74 + (done - 0.70) * 1.5 if done > 0.6 else 0.0) if done < 1.0 else 9.0)
	_blossom.set_shader_parameter(&"bare", 0.3 * smoothstep(0.86, 0.98, done))
	_fruit.set_shader_parameter(&"grow", 0.90 + (done - 0.88) * 1.1 if done < 1.0 else 9.0)
	if done > 0.84 and done < 0.95 and not _petals.emitting and stage == Stage.GROWING:
		_petals.emitting = true
	# The stem's tip, and the leaves on it.
	var tip := clampf((1.32 * wood - 0.05) / 0.52, 0.0, 1.0)
	var size := (0.55 + 1.75 * smoothstep(0.0, 0.7, tip)) * smoothstep(0.002, 0.035, done) * smoothstep(0.68, 0.52, done)
	_shoot.visible = size > 0.01
	_shoot.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.01)), Vector3(0.10 * sin(tip * 7.0), 0.05 + 11.0 * tip, 0.12 * sin(tip * 5.0 + 2.0)))
	_earth.set_shader_parameter(&"heave", smoothstep(0.02, 0.5, done))
	_earth.set_shader_parameter(&"mound", 1.0 - smoothstep(0.0, 0.3, done))
	P85.cast_grown(smoothstep(0.35, 0.85, done))


func _end_growth() -> void:
	stage = Stage.GROWN
	for shape: CollisionShape3D in _solids:
		shape.set_deferred(&"disabled", false)
	_barrier.set_deferred(&"disabled", true)


# Every frame.

func _physics_process(delta: float) -> void:
	if player() == null or _boughs.is_empty():
		return
	_bend(delta)
	if stage < Stage.GROWING:
		_plant(delta)
	_catch()


## Whoever falls off the terrace finds themselves on it again.
func _catch() -> void:
	var walker := player()
	var at := player_at()
	if at.y > -0.8 and walker.is_on_floor():
		_safe = at
	elif at.y < -4.0 and not _falling and not Finale.of(self).crossing:
		_falling = true
		var back := _safe if _safe != Vector3.ZERO else _ring + _toward * KEEP_OFF
		var inward := (_ring - back) * Vector3(1, 0, 1)
		walker.place(to_global(back + inward.normalized() * 1.2 + Vector3.UP * 0.4))
		_falling = false
