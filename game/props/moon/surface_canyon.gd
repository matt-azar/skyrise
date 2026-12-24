class_name MoonSurfaceCanyon
extends Prop
## The lookout over the canyon in the north: a rail, a sign, a viewer on a post, stones to
## throw and a rope down. It faces +Z, over the edge.

const EDGE := 1.7
const STONES := Vector3(1.9, 0, 0.9)
const VIEWER := Vector3(-0.9, 0, 0.75)
const ROPE: Array[Vector2] = [Vector2(4.2, 0.6), Vector2(4.2, 5.2), Vector2(4.1, 9.8), Vector2(3.9, 14.4), Vector2(3.6, 18.2)]

var thrown := 0

var _stones: Array[Dictionary] = [] # {"node", "speed"}
var _eye: PropStation
var _head: Node3D
var _look := Vector2(0, -9)


func _ready() -> void:
	var shape := MoonSurfaceShape.new()
	const WOOD := "#7a5a3a r0.9"
	var posts: Array[Vector3] = []
	for x: float in [-3.2, -1.6, 0.0, 1.6, 3.2]:
		posts.append(_down(x, EDGE))
	for i: int in posts.size():
		shape.rounded(Vector3(0.13, 1.35, 0.13), 0.03, posts[i] + Vector3(0, 0.42, 0), WOOD)
		if i > 0:
			for y: float in [0.5, 0.95]:
				shape.tube([posts[i - 1] + Vector3(-0.1, y, 0), posts[i] + Vector3(0.1, y, 0)], 0.045, WOOD, 8)
	Blocks.add_shape(self, "Rail", Vector3(6.6, 2.2, 0.16), _down(0, EDGE) + Vector3(0, 0.6, 0))
	var sign_at := _down(-2.5, 0.7)
	for x: float in [-0.36, 0.36]:
		shape.rounded(Vector3(0.09, 1.55, 0.09), 0.02, sign_at + Vector3(x, 0.6, -0.06), WOOD)
	shape.rounded(Vector3(0.9, 0.62, 0.05), 0.03, sign_at + Vector3(0, 1.12, -0.03), "#5a3a22 r0.9")
	Blocks.add_shape(self, "Sign", Vector3(0.9, 1.4, 0.12), sign_at + Vector3(0, 0.7, -0.05))
	var notice := Document.new()
	notice.name = "Notice"
	notice.text = "moon_surface/canyon"
	notice.lying = false
	notice.fixed = true
	notice.position = sign_at + Vector3(0, 1.12, -0.062)
	notice.rotation.y = PI # To whoever comes from the base
	add_child(notice)
	# A bench to take it in from
	var bench := _down(0.2, -0.9)
	shape.rounded(Vector3(1.7, 0.06, 0.42), 0.02, bench + Vector3(0, 0.43, 0), WOOD)
	for x: float in [-0.65, 0.65]:
		shape.rounded(Vector3(0.12, 0.6, 0.36), 0.03, bench + Vector3(x, 0.12, 0), "#8d8a84 r1")
	Blocks.add_shape(self, "Bench", Vector3(1.7, 0.46, 0.42), bench + Vector3(0, 0.23, 0))
	for x: float in [-0.42, 0.42]:
		MoonSurfaceKit.seat(self, bench + Vector3(x, 0.46, 0))
	# Stones, in a bucket
	var bucket := _down(STONES.x, STONES.z)
	shape.lathe([Vector2(0, 0), Vector2(0.14, 0), Vector2(0.18, 0.3), Vector2(0.19, 0.31), Vector2(0.17, 0.31), Vector2(0.14, 0.2), Vector2(0, 0.2)], bucket, "#b9bec0 r0.4 m0.5")
	for i: int in 9:
		var a := i * 2.4
		shape.ball(Vector3(0.1, 0.075, 0.085), bucket + Vector3(sin(a) * 0.024 * (i % 5), 0.25 + 0.012 * i, cos(a) * 0.024 * (i % 5)), "#6b6760 r1" if i % 2 == 0 else "#56534d r1", Vector3(i * 40, i * 70, 0), 6)
	handle("Throw a stone", Vector3(0.42, 0.45, 0.42), bucket + Vector3(0, 0.22, 0), throw)
	# The rope, and a tin at the bottom
	var line: Array[Vector3] = []
	for spot: Vector2 in ROPE:
		line.append(_down(spot.x, spot.y))
	MoonSurfaceKit.rope(shape, line)
	var tin := _down(3.0, 19.0)
	shape.rounded(Vector3(0.24, 0.13, 0.17), 0.03, tin + Vector3(0, 0.06, 0), "#4f6256 r0.5")
	for i: int in 5:
		shape.ball(Vector3(0.3 - 0.03 * i, 0.12, 0.26 - 0.02 * i), tin + Vector3(-0.45 + 0.02 * (i % 2), 0.05 + 0.1 * i, 0.02 * (i % 3)), "#77736b r1" if i % 2 == 0 else "#5b5852 r1", Vector3(0, 50 * i, 6), 7)
	var note := Document.new()
	note.name = "Tin"
	note.text = "moon_surface/canyon_tin"
	note.position = tin + Vector3(0, 0.13, 0)
	add_child(note)
	for end: int in 2:
		handle("Take the rope up" if end == 1 else "Take the rope down", Vector3(0.45, 1.0, 0.45), line[-1 if end == 1 else 0] + Vector3(0, 0.5, 0), func(who: Player) -> void:
			var way: Array[Vector3] = []
			for point: Vector3 in line:
				way.append(to_global(point + Vector3(-0.6, 0.03, 0)))
			if end == 1:
				way.reverse()
				way.append(to_global(_down(3.6, -0.6)) + Vector3.UP * 0.03)
			MoonSurfaceKit.carry(self, who, way, 3.4))
	_make_viewer(shape)
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(false, 0.35)))
	MoonSurfaceKit.arrive(self, 5.0, func() -> void: MoonBase.enter(self, "canyon"))
	MoonBase.outdoors(self)
	set_physics_process(false)
	set_process(false)


func _down(x: float, z: float) -> Vector3:
	return Vector3(x, MoonSurfaceKit.ground(self, x, z), z)


func _make_viewer(shape: MoonSurfaceShape) -> void:
	var foot := _down(VIEWER.x, VIEWER.z)
	shape.lathe([Vector2(0.2, -0.1), Vector2(0.19, 0.04), Vector2(0.06, 0.1), Vector2(0.055, 1.1), Vector2(0.09, 1.14), Vector2(0, 1.16)], foot, "#8fa392 r0.45")
	Blocks.add_shape(self, "Viewer", Vector3(0.36, 1.5, 0.36), foot + Vector3(0, 0.75, 0))
	_head = pivot(foot + Vector3(0, 1.36, 0))
	var top := MoonSurfaceShape.new() # Two eyes, looking at +Z
	top.lathe([Vector2(0, -0.15), Vector2(0.15, -0.13), Vector2(0.2, -0.02), Vector2(0.2, 0.06), Vector2(0.15, 0.13), Vector2(0, 0.15)], Vector3.ZERO, "#b9bec0 r0.35 m0.6", Vector3(90, 0, 0), 26)
	for x: float in [-0.075, 0.075]:
		top.lathe([Vector2(0.05, 0), Vector2(0.056, 0.14), Vector2(0.045, 0.14), Vector2(0.04, 0.1), Vector2(0, 0.1)], Vector3(x, 0.03, 0.1), "#8fa392 r0.45", Vector3(90, 0, 0), 16)
		top.lathe([Vector2(0.03, 0), Vector2(0.036, 0.09), Vector2(0.02, 0.09), Vector2(0, 0.07)], Vector3(x * 0.45, 0.03, -0.1), "#26292b r0.6", Vector3(-90, 0, 0), 12)
	top.tube([Vector3(-0.2, -0.02, 0), Vector3(-0.27, -0.08, -0.1)], 0.014, "#d2571e r0.5")
	top.tube([Vector3(0.2, -0.02, 0), Vector3(0.27, -0.08, -0.1)], 0.014, "#d2571e r0.5")
	MoonSurfaceKit.show_mesh(self, top.finish(MoonSurfaceKit.paint()), Vector3.ZERO, _head)
	MoonSurfaceKit.lettering(self, "FREE", 0.05, Vector3(0, -0.07, -0.142), Color("26302b"), "sign", _head).rotation.y = PI
	_eye = station("Look through the viewer", "[W] [A] [S] [D]  Turn     [Esc]  Step away", Vector3(0.5, 0.5, 0.4), _head.position + Vector3(0, 0, -0.1), _head.position + Vector3(0, 0.03, 0.3), _head.position + Vector3(0, -0.2, 3))
	_eye.name = "Viewer"
	_eye.rotation.y = PI # Its front is where one stands.
	_eye.field_of_view = 13.0
	_eye.began.connect(func() -> void:
		_aim()
		set_process(true))
	_eye.finished.connect(func() -> void: set_process(false))


func _process(delta: float) -> void:
	var stick := _eye.stick()
	if stick != Vector2.ZERO:
		_look = Vector2(clampf(_look.x - stick.x * delta * 16.0, -70, 70), clampf(_look.y - stick.y * delta * 12.0, -24, 14))
		_aim()


func _aim() -> void:
	_eye.view.global_transform = global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(_look.y), PI + deg_to_rad(_look.x), 0)), _head.position + Vector3(0, 0.03, 0) + Basis(Vector3.UP, deg_to_rad(_look.x)) * Vector3(0, 0, 0.3))
	_head.rotation = Vector3(deg_to_rad(-_look.y), deg_to_rad(_look.x), 0)


## A stone goes where the player looks, slowly, and lands without a sound.
func throw(who: Player) -> void:
	thrown += 1
	var way := -global_basis.z if who == null else -who.camera.global_basis.z
	way = (Vector3(way.x, 0, way.z).normalized() if Vector2(way.x, way.z).length() > 0.05 else global_basis.z)
	if way.dot(global_basis.z) < 0.35: # Never at the bench.
		way = global_basis.z
	var stone := ball(0.05, Vector3.ZERO, "#6b6760 r1")
	stone.mesh = Shapes.sphere(Vector3(0.11, 0.08, 0.09), Blocks.material("#6b6760 r1"), 6)
	stone.visibility_range_end = 0.0
	stone.layers = City.OUTDOORS
	stone.top_level = true
	stone.global_position = to_global(_down(0.9, 1.0) + Vector3(0, 1.6, 0))
	_stones.append({"node": stone, "speed": way * 8.0 + Vector3.UP * 3.2, "turn": Vector3(3, 1, 2)})
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	for i: int in range(_stones.size() - 1, -1, -1):
		var one := _stones[i]
		var node: MeshInstance3D = one.node
		one.speed += Vector3.DOWN * MoonBase.GRAVITY * delta
		node.global_position += (one.speed as Vector3) * delta
		node.rotation += (one.turn as Vector3) * delta
		var land := MoonGround.height(node.global_position)
		if one.get("grain", false):
			if node.global_position.y < land:
				node.queue_free()
				_stones.remove_at(i)
		elif node.global_position.y <= land + 0.03:
			node.global_position.y = land + 0.02
			_stones.remove_at(i)
			_splash(node.global_position)
			get_tree().create_timer(40.0).timeout.connect(func() -> void:
				if is_instance_valid(node):
					node.queue_free())
	if _stones.is_empty():
		set_physics_process(false)


## Dust goes up in clean arcs, as there is no air to hang in.
func _splash(at: Vector3) -> void:
	for i: int in 16:
		var a := TAU * i / 16.0
		var grain := ball(0.035, Vector3.ZERO, "#a8a298 r1")
		grain.visibility_range_end = 0.0
		grain.layers = City.OUTDOORS
		grain.top_level = true
		grain.global_position = at + Vector3.UP * 0.05
		_stones.append({"node": grain, "grain": true, "speed": Vector3(sin(a) * 0.8, 1.2 + 0.5 * (i % 3), cos(a) * 0.8), "turn": Vector3.ZERO})
