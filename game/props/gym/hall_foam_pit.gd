extends Prop
## A pit of foam cubes beside the trampoline. The cubes give way around whoever
## wades through, and the landing is soft. A cube can be taken and thrown.

const HALF := Vector2(1.02, 1.32)
const FLOOR := 0.1
const FILL := 0.44 # Middle of the top cubes.
const SIDE := 0.17
const PAINTS: Array[String] = ["7fb9e0", "7fb9e0", "f1ece0", "1f57b8", "f2b632", "4a93cc"]

var _cubes := MultiMesh.new()
var _homes: Array[Vector3] = []
var _turns: Array[Basis] = []
var _moved: PackedVector3Array = []
var _speeds: PackedVector3Array = []
var _player: Player
var _under := false
var _awake := 0.0
var _rustled := 0.0


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * SIDE
	var foam := StandardMaterial3D.new()
	foam.vertex_color_use_as_albedo = true
	foam.vertex_color_is_srgb = true
	foam.roughness = 1.0
	cube.material = foam
	for layer: int in 2:
		var step := 0.152
		var x := -HALF.x + 0.09
		while x < HALF.x - 0.05:
			var z := -HALF.y + 0.09
			while z < HALF.y - 0.05:
				_homes.append(Vector3(x + dice.randf_range(-0.03, 0.03), FILL - 0.14 * layer + dice.randf_range(-0.05, 0.035), z + dice.randf_range(-0.03, 0.03)))
				_turns.append(Basis.from_euler(Vector3(dice.randf_range(-0.7, 0.7), dice.randf_range(0, TAU), dice.randf_range(-0.7, 0.7))))
				z += step
			x += step
	_cubes.transform_format = MultiMesh.TRANSFORM_3D
	_cubes.use_colors = true
	_cubes.mesh = cube
	_cubes.instance_count = _homes.size()
	_moved.resize(_homes.size())
	_speeds.resize(_homes.size())
	for i: int in _homes.size():
		_cubes.set_instance_transform(i, Transform3D(_turns[i], _homes[i]))
		_cubes.set_instance_color(i, Color(PAINTS[dice.randi() % PAINTS.size()]).darkened(dice.randf_range(0.0, 0.12)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _cubes
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.custom_aabb = AABB(Vector3(-1.3, -0.1, -1.6), Vector3(2.6, 1.4, 3.2))
	add_child(node)
	handle("Take a cube", Vector3(HALF.x * 2.0, 0.12, HALF.y * 2.0), Vector3(0, FILL + 0.02, 0), _take)


func _take(player: Player) -> void:
	var held := Held.new(&"foam_cube", "Foam cube", Vector3.ONE * SIDE)
	rounded(Vector3.ONE * SIDE, 0.012, Vector3(0, SIDE / 2.0, 0), "#7fb9e0 r1.0", held)
	held.verb = "Throw"
	held.mass = 0.05
	held.on_use = func(by: Player) -> void:
		var thrown := Hands.of(by).put_down()
		if thrown != null:
			thrown.linear_velocity = -by.camera.global_basis.z * 6.5 + Vector3.UP * 1.2
			thrown.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	Hands.of(player).take(held)
	sound("gym_hall_foam", Vector3(0, 0.5, 0), -10.0)


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	var inside := absf(at.x) < HALF.x + 0.2 and absf(at.z) < HALF.y + 0.2 and at.y > -0.2 and at.y < 0.6
	if inside:
		if not _under:
			_under = true
			var fell := -player.velocity.y
			sound("gym_hall_foam", at, -2.0 if fell > 3.0 else -10.0, 0.85 if fell > 3.0 else 1.0)
			_burst(at, clampf(fell, 1.0, 9.0))
		player.velocity.y = maxf(player.velocity.y, -2.0)
		var flat := Vector2(player.velocity.x, player.velocity.z)
		if flat.length() > 0.4:
			# Wading is slow.
			player.velocity.x *= exp(-6.0 * delta)
			player.velocity.z *= exp(-6.0 * delta)
			_rustled += delta
			if _rustled > 0.55:
				_rustled = 0.0
				sound("gym_hall_foam", at, -15.0, randf_range(0.9, 1.2))
		_awake = 2.5
	else:
		_under = false
	if _awake <= 0.0:
		return
	_awake -= delta
	_settle(at, inside, delta)


func _burst(at: Vector3, fell: float) -> void:
	_awake = 2.5
	for i: int in _homes.size():
		var away := _homes[i] - at
		away.y = 0.0
		var near := exp(-away.length_squared() * 2.5)
		_speeds[i] += (away.normalized() * 0.4 + Vector3.UP * randf_range(0.2, 0.6)) * near * fell * 0.55


func _settle(at: Vector3, inside: bool, delta: float) -> void:
	for i: int in _homes.size():
		var wanted := Vector3.ZERO
		if inside:
			var away := _homes[i] - at
			away.y = 0.0
			var far := away.length()
			if far < 0.75:
				var push := 1.0 - far / 0.75
				wanted = away / maxf(far, 0.02) * push * 0.34 + Vector3.UP * push * (0.12 if far > 0.3 else -0.16)
		var moved := _moved[i]
		if not inside and moved.length_squared() < 0.00001 and _speeds[i].length_squared() < 0.0001:
			continue
		_speeds[i] += ((wanted - moved) * 60.0 - _speeds[i] * 10.0) * delta
		moved += _speeds[i] * delta
		_moved[i] = moved
		_cubes.set_instance_transform(i, Transform3D(_turns[i] * Basis.from_euler(moved * 2.5), _homes[i] + moved))
