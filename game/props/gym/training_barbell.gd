class_name GymBarbell
extends Node3D
## A seven foot bar and what is on it. The bar lies along X and bends with the load.

const GROUP := &"gym_barbells"
const COLLAR := 0.66 # Where the sleeve starts.
const LONG := 1.09
const ROOM := 0.36 # Of sleeve, for plates.

## Pounds on the left and the right end, from the collar out.
var sides: Array[Array] = [[], []]
var bend := 0.0

var _look: ShaderMaterial
var _stacks: Array[Node3D] = []


func _init() -> void:
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/gym/training_barbell.gdshader") as Shader


func _ready() -> void:
	add_to_group(GROUP)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_look)
	var path: Array[Vector2] = [Vector2(-LONG, 0.0), Vector2(-LONG, 0.024), Vector2(-COLLAR, 0.024), Vector2(-COLLAR, 0.036), Vector2(-COLLAR + 0.03, 0.036), Vector2(-COLLAR + 0.03, 0.0145)]
	for i: int in range(-9, 10):
		path.append(Vector2(i * 0.0667, 0.0145))
	path.append_array([Vector2(COLLAR - 0.03, 0.0145), Vector2(COLLAR - 0.03, 0.036), Vector2(COLLAR, 0.036), Vector2(COLLAR, 0.024), Vector2(LONG, 0.024), Vector2(LONG, 0.0)] as Array[Vector2])
	const AROUND := 14
	for i: int in path.size() - 1:
		var flat := absf(path[i].x - path[i + 1].x) < 0.0001
		for j: int in AROUND:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var turn := TAU * (j + step.y) / AROUND
				var way := Vector3(0, cos(turn), sin(turn))
				var place := path[i + step.x]
				tool.set_normal(way if not flat else Vector3(signf(path[i + 1].y - path[i].y) * -1.0, 0, 0))
				tool.set_uv2(Vector2(place.x, 0))
				tool.add_vertex(Vector3(place.x, 0, 0) + way * place.y)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	for side: int in 2:
		var stack := Node3D.new()
		add_child(stack)
		_stacks.append(stack)
	_dress()


func total() -> float:
	return GymIron.BAR + _weigh(0) + _weigh(1)


func is_even() -> bool:
	return is_equal_approx(_weigh(0), _weigh(1))


func fits(side: int, pounds: float) -> bool:
	var taken := 0.0
	for one: float in sides[side]:
		taken += GymIron.PLATES[one][1]
	return taken + GymIron.PLATES[pounds][1] <= ROOM


func put_on(side: int, pounds: float) -> void:
	sides[side].append(pounds)
	_dress()


func take_off(side: int) -> float:
	var gone: float = sides[side].pop_back()
	_dress()
	return gone


## Bends the bar by `load` times what is on it, 1 being at rest in the hands.
func flex(load_now: float) -> void:
	bend = 0.0002 * (total() - GymIron.BAR) * load_now
	_look.set_shader_parameter(&"bend", bend)
	for side: int in 2:
		var x := (1.0 if side == 1 else -1.0) * (COLLAR + 0.1)
		_stacks[side].position = Vector3(x, -bend * x * x, 0)
		_stacks[side].rotation.z = -2.0 * bend * x


func capture() -> Variant:
	return sides


func restore(state: Variant) -> void:
	sides = [[], []]
	for side: int in 2:
		for pounds: Variant in state[side]:
			if GymIron.PLATES.has(float(pounds)):
				sides[side].append(float(pounds))
	_dress()


func _weigh(side: int) -> float:
	var sum := 0.0
	for one: float in sides[side]:
		sum += one
	return sum


func _dress() -> void:
	for side: int in 2:
		var way := 1.0 if side == 1 else -1.0
		for old: Node in _stacks[side].get_children():
			old.queue_free()
		var out := -0.1
		for pounds: float in sides[side]:
			var thick: float = GymIron.PLATES[pounds][1]
			var node := MeshInstance3D.new()
			node.mesh = GymIron.plate(pounds)
			node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			node.position.x = way * (out + thick / 2.0)
			_stacks[side].add_child(node)
			out += thick + 0.001
	flex(0.0)
