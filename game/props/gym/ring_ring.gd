extends GymRingProp
## The boxing ring's ropes. They give when leaned on, throw the player back a
## little, and sink out of the way at the steps. The platform is data.
##
## The origin is on the floor under its middle. The steps are on the +Z side.

const HALF := 2.1
const DECK := 0.5
const LEVELS: Array[float] = [0.42, 0.8, 1.18]
const COLORS: Array[Color] = [Color("1c2b4a"), Color("f1ece0"), Color("e4572e")]
const PLAYER := 0.26 # From the player's middle to their back.

## Middle of the way in, along the +Z side.
@export var gate := -0.6
@export var gate_width := 1.1

var _sides: Array[MeshInstance3D] = []
var _out: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _speed: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _along: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _open := 0.0
var _creak := 0.0


func _ready() -> void:
	var mesh := _ropes()
	for side: int in 4: # South, east, north, west.
		var ropes := part(mesh, Vector3(0, DECK, 0))
		ropes.rotation.y = side * PI / 2.0
		ropes.position += ropes.basis.z * HALF
		ropes.extra_cull_margin = 0.5
		_sides.append(ropes)
	for side: int in 4:
		_wall(side)
	wake_within(4.6)


func is_busy() -> bool:
	return absf(_out[0]) + absf(_out[1]) + absf(_out[2]) + absf(_out[3]) > 0.004


## How far a side is bowed out, in meters, for tests.
func bowed(side: int) -> float:
	return _out[side]


func _process(delta: float) -> void:
	var who := player()
	if who == null:
		return
	delta = minf(delta, 0.04)
	_creak -= delta
	var at := to_local(who.global_position)
	var on_deck := at.y > DECK - 0.2 and absf(at.x) < 2.5 and absf(at.z) < 2.5
	for side: int in 4:
		var turned := at.rotated(Vector3.UP, -side * PI / 2.0)
		var goal := 0.0
		var is_way_in := side == 0 and absf(at.x - gate) < gate_width / 2.0
		if on_deck and not is_way_in:
			goal = clampf(turned.z + PLAYER - HALF, 0.0, 0.32)
		if goal > 0.0:
			_along[side] = lerpf(_along[side], turned.x, 1.0 - exp(-18.0 * delta))
			if _out[side] < 0.02 and _creak <= 0.0:
				_along[side] = turned.x
				_creak = 1.2
				sound(S + "rope", Vector3(at.x, 1.3, at.z), -9.0, randf_range(0.9, 1.1))
			_out[side] = lerpf(_out[side], goal, 1.0 - exp(-26.0 * delta))
			_speed[side] = 0.0
		elif absf(_out[side]) > 0.0005 or absf(_speed[side]) > 0.01: # Let go, they twang.
			_speed[side] += (-_out[side] * 420.0 - _speed[side] * 6.0) * delta
			_out[side] += _speed[side] * delta
		else:
			_out[side] = 0.0
		_sides[side].set_instance_shader_parameter(&"lean", Vector2(_along[side], _out[side]))
	var near_gate := Vector2(at.x - gate, at.z - HALF).length() < 0.85
	_open = move_toward(_open, 1.0 if near_gate else 0.0, delta * 4.5)
	_sides[0].set_instance_shader_parameter(&"way_in", Vector2(gate, smoothstep(0.0, 1.0, _open)))


## Nothing to see, and only solid enough to lean on. It lets the body press the
## ropes out before it stops.
func _wall(side: int) -> void:
	var stretches: Array[Vector2] = [Vector2(-2.4, 2.4)]
	if side == 0:
		stretches = [Vector2(-2.4, gate - gate_width / 2.0), Vector2(gate + gate_width / 2.0, 2.4)]
	for stretch: Vector2 in stretches:
		var shape := CollisionShape3D.new()
		var solid := BoxShape3D.new()
		solid.size = Vector3(stretch.y - stretch.x, 1.35, 0.04)
		shape.shape = solid
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		shape.transform = Transform3D(turn, turn * Vector3((stretch.x + stretch.y) / 2.0, DECK + 0.675, HALF + 0.28))
		add_child(shape)


func _ropes() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/gym/ring_ropes.gdshader") as Shader
	paint.set_shader_parameter(&"half_length", HALF)
	tool.set_material(paint)
	var steps := 42
	var around := 8
	for i: int in 3:
		var start := i * (steps + 1) * around
		for k: int in steps + 1:
			var x := lerpf(-HALF, HALF, float(k) / steps)
			for j: int in around:
				var angle := TAU * j / around
				var out := Vector3(0, cos(angle), sin(angle))
				tool.set_color(COLORS[i])
				tool.set_normal(out)
				tool.add_vertex(Vector3(x, LEVELS[i], 0) + out * 0.019)
		for k: int in steps:
			for j: int in around:
				var a := start + k * around + j
				var b := start + k * around + (j + 1) % around
				for index: int in [a, a + around, b, b, a + around, b + around]:
					tool.add_index(index)
	return tool.commit()
