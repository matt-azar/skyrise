extends Prop
## A dancing lesson on the floor, done with the feet. Step on the prints in
## order and the music keeps up.

const PRINTS: Array[Vector3] = [ # x, z and turn.
	Vector3(-0.72, 0.62, 0), Vector3(-0.74, -0.22, -12), Vector3(-0.2, -0.66, -75), Vector3(0.48, -0.6, -110), Vector3(0.74, 0.12, 178), Vector3(0.16, 0.6, 95),
]
const REACH := 0.36
const PATIENCE := 6.0

## How many prints have been stepped on, in order.
var step := 0
var dances := 0

var _lights: Array[StandardMaterial3D] = []
var _waited := 0.0
var _ending := 0.0


func _ready() -> void:
	for i: int in PRINTS.size():
		var paint := StandardMaterial3D.new()
		paint.roughness = 0.5
		_lights.append(paint)
		var print_ := pivot(Vector3(PRINTS[i].x, 0.021, PRINTS[i].y))
		print_.rotation.y = deg_to_rad(PRINTS[i].z)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var side := -1.0 if i % 2 == 0 else 1.0
		for piece: Array in [[Vector2(0, 0.085), Vector2(0.045, 0.055)], [Vector2(side * 0.006, -0.06), Vector2(0.062, 0.1)]]:
			var center: Vector2 = piece[0]
			var wide: Vector2 = piece[1]
			for j: int in 20:
				for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * j / 20.0), Vector2.from_angle(TAU * (j + 1) / 20.0)]:
					tool.set_normal(Vector3.UP)
					tool.add_vertex(Vector3(center.x + corner.x * wide.x, 0, center.y + corner.y * wide.y))
		var mesh := tool.commit()
		mesh.surface_set_material(0, paint)
		part(mesh, Vector3.ZERO, print_).scale = Vector3(1.55, 1, 1.55)
		var number := words(str(i + 1), 0.16, Vector3(PRINTS[i].x + 0.24 * signf(PRINTS[i].x), 0.022, PRINTS[i].y - 0.02), Color("4a2246"), "bold")
		number.rotation.x = -PI / 2.0
	_show()


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or absf(player.global_position.y - global_position.y) > 0.5:
		return
	if _ending > 0.0:
		_ending -= delta
		_show()
		if _ending <= 0.0:
			step = 0
			_show()
		return
	var at := to_local(player.global_position)
	if absf(at.x) > 1.6 or absf(at.z) > 1.6:
		if step > 0:
			step = 0
			_show()
		return
	_waited += delta
	if step > 0 and _waited > PATIENCE:
		step = 0
		_show()
	if Vector2(at.x, at.z).distance_to(Vector2(PRINTS[step].x, PRINTS[step].y)) < REACH:
		_next()


func _next() -> void:
	sound("mall_w15_waltz_%d" % step, Vector3(0, 0.5, 0), -6.0)
	step += 1
	_waited = 0.0
	if step == PRINTS.size():
		dances += 1
		_ending = 5.6
		sound("mall_w15_waltz_end", Vector3(0, 0.5, 0), -5.0)
		Captions.say(self, ["That was the box step. You led very well.", "Again. This time somebody kept up.", "The floor would like to sit this one out."][mini(dances - 1, 2)], 5.0)
		fact("box_step")
	_show()


func _show() -> void:
	var beat := floori(_ending / 0.21)
	for i: int in _lights.size():
		var lit := i < step if _ending <= 0.0 else (i + beat) % 3 == 0
		var next := i == step and _ending <= 0.0
		_lights[i].albedo_color = Color("#f0b040") if lit else (Color("#d86c9c") if next else Color("#1f8a86"))
		_lights[i].emission_enabled = lit or next
		_lights[i].emission = _lights[i].albedo_color
		_lights[i].emission_energy_multiplier = 1.1 if lit else 0.45
