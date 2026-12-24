class_name CathedralNaveLabyrinth
extends Prop
## The labyrinth in the nave's floor. It is entered from the west, and knows how far along its
## one path the player has walked. Stepping over the lines doesn't count and doesn't undo anything:
## the glow waits where it was left. In the middle a low note sounds, and the way is done.
##
## The path comes from tools/cathedral/nave_labyrinth.py.

const DATA := "res://data/cathedral/nave_labyrinth.json"
const NEAR := 0.36 ## How far from the middle of the path still counts as on it.
const AHEAD := 11 ## Points looked over ahead, 0.1 m each. Fewer than reach the next ring.

var walked := 0 ## Points of the path behind the player.
var times := 0 ## How often the middle has been reached.

var _path := PackedVector2Array()
var _look: ShaderMaterial
var _player: Player
var _wait := 0.0
var _left := false
var _shown := 0.0


func _ready() -> void:
	remember()
	var data := Building.read_json(DATA)
	for p: Array in data.path:
		_path.append(Vector2(p[0], p[1]))
	var radius: float = data.radius
	# A disc of dark stone, with the path laid on it.
	var disc := Shapes.lathe(PackedVector2Array([Vector2(radius + 0.05, 0), Vector2(radius + 0.05, 0.003), Vector2(0, 0.0031)]), Blocks.material("#2b2d33 r0.5"), 64)
	part(disc, Vector3.ZERO)
	part(Shapes.lathe(PackedVector2Array([Vector2(radius + 0.16, 0), Vector2(radius + 0.16, 0.0025), Vector2(radius + 0.05, 0.0026)]), Blocks.material("#a99a78 r0.6"), 64), Vector3.ZERO)
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/cathedral/nave_labyrinth.gdshader") as Shader
	part(_ribbon(float(data.lane) / 2.0 - 0.035), Vector3.ZERO)
	_middle(float(data.middle))
	var near := Area3D.new()
	near.collision_layer = 0
	near.collision_mask = 4 # The player's
	var shape := CylinderShape3D.new()
	shape.radius = radius + 0.4
	shape.height = 2.0
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.position.y = 1.0
	near.add_child(solid)
	add_child(near)
	near.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			_player = body as Player
			set_process(true))
	near.body_exited.connect(func(body: Node3D) -> void:
		if body == _player:
			_leave())
	set_process(false)


func _ribbon(half: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var places := PackedVector2Array()
	var order := PackedInt32Array()
	var last := _path.size() - 6 # The middle has a stone of its own.
	for i: int in last:
		var along := (_path[mini(i + 1, last - 1)] - _path[maxi(i - 1, 0)]).normalized()
		for side: int in 2:
			var at := _path[i] + along.orthogonal() * half * (side * 2 - 1)
			points.append(Vector3(at.x, 0.005, at.y))
			normals.append(Vector3.UP)
			places.append(Vector2(i * 0.1, side))
		if i > 0:
			var a := i * 2 - 2
			order.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _look)
	return mesh


## A bell in blue stone, in a ring of twelve boats. One is only an outline.
func _middle(radius: float) -> void:
	var made := BowlingAssembly.new()
	var flat := Vector3(-90, 0, 0)
	made.lathe([Vector2(radius - 0.05, 0), Vector2(radius - 0.05, 0.0045), Vector2(0, 0.0046)], Vector3.ZERO, "#b7a988 r0.6", Vector3.ZERO, 36)
	made.lathe([Vector2(0.31, 0), Vector2(0.31, 0.0052), Vector2(0, 0.0053)], Vector3.ZERO, "#223a78 r0.45", Vector3.ZERO, 28)
	made.lathe([Vector2(0.275, 0), Vector2(0.275, 0.0058), Vector2(0, 0.0059)], Vector3.ZERO, "#c6b994 r0.6", Vector3.ZERO, 28)
	made.prism(PackedVector2Array([Vector2(-0.17, -0.12), Vector2(0.17, -0.12), Vector2(0.115, -0.05), Vector2(0.095, 0.08), Vector2(0.03, 0.15), Vector2(-0.03, 0.15), Vector2(-0.095, 0.08), Vector2(-0.115, -0.05)]), 0.002, Vector3(0, 0.0062, 0), "#223a78 r0.45", Vector3(-90, -90, 0))
	made.lathe([Vector2(0.032, 0), Vector2(0.032, 0.0072), Vector2(0, 0.0073)], Vector3(-0.155, 0, 0), "#223a78 r0.45", Vector3.ZERO, 14)
	for i: int in 12:
		var turn := TAU * i / 12.0
		var paint := "#8f825f r0.7" if i == 11 else "#223a78 r0.45"
		made.prism(PackedVector2Array([Vector2(-0.055, 0.022), Vector2(-0.03, -0.012), Vector2(0.03, -0.012), Vector2(0.055, 0.022)]), 0.002, Vector3(sin(turn) * 0.43, 0.005, cos(turn) * 0.43), paint, Vector3(flat.x, rad_to_deg(turn), 0))
	part(made.build(), Vector3.ZERO)


func _process(delta: float) -> void:
	if _player == null:
		set_process(false)
		return
	_shown = lerpf(_shown, float(walked), 1.0 - exp(-6.0 * delta))
	_look.set_shader_parameter(&"walked", _shown * 0.1)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.05
	var flat := to_local(_player.global_position)
	follow(Vector2(flat.x, flat.z))


## Moves on if this place is on the path, close to where the walk has got to.
func follow(at: Vector2) -> void:
	if walked >= _path.size() - 1:
		return
	var best := -1
	for i: int in range(maxi(walked - 3, 0), mini(walked + AHEAD, _path.size())):
		if at.distance_to(_path[i]) < NEAR and (best < 0 or at.distance_to(_path[i]) < at.distance_to(_path[best])):
			best = i
	if best <= walked:
		return
	if walked < 12 and best >= 12 and times == 0:
		Captions.say(self, "There is only one path. It lights up behind you.", 4.0)
	walked = best
	if walked >= _path.size() - 3:
		_arrive()


func _arrive() -> void:
	walked = _path.size() - 1
	times += 1
	sound("cathedral_nave_middle", Vector3(0, 0.4, 0), 0.0)
	Captions.say(self, "The middle. For a moment even the candles hold still." if times == 1 else "The middle again. It is never quite as far as last time.", 5.0)
	create_tween().tween_method(func(now: float) -> void: _look.set_shader_parameter(&"shine", now), 1.0, 0.0, 7.0).set_ease(Tween.EASE_IN)
	Cathedral.keep(self, "labyrinth")
	remember()


## The glow stays where it was, except once the middle was reached. Then the floor is clean again.
func _leave() -> void:
	_player = null
	if walked >= _path.size() - 1:
		walked = 0
		_shown = 0.0
	_look.set_shader_parameter(&"walked", walked * 0.1)


func capture() -> Variant:
	return {"walked": walked, "times": times}


func restore(state: Variant) -> void:
	times = int((state as Dictionary).get("times", 0))
	walked = clampi(int((state as Dictionary).get("walked", 0)), 0, _path.size() - 1)
	if walked >= _path.size() - 1:
		walked = 0
	_shown = walked
	_look.set_shader_parameter(&"walked", walked * 0.1)
