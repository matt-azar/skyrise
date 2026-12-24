class_name LabSaucerWindows
extends Node3D
## Windows that light up behind the craft when it goes by low. Each lies exactly over a
## real window of the facade, a few centimeters out, and goes dark again after a while.

const COUNT := 420
const REACH := 62.0
const EACH := 0.09 # Seconds between looks.
## For each facade style: the width of a bay, the height of a storey, and the window's
## left, right, bottom and top as shares of those. As in CityBuilder and facade.gdshader.
const BAYS: Array[float] = [2.6, 2.7, 3.2, 1.6]
const STOREYS: Array[float] = [3.5, 3.6, 3.7, 3.9]
const FRAMES: Array[Vector4] = [Vector4(0.29, 0.71, 0.24, 0.78), Vector4(0.24, 0.76, 0.2, 0.8), Vector4(0.05, 0.95, 0.3, 0.86), Vector4(0.03, 0.97, 0.06, 0.97)]

var map: LabSaucerMap
var lit := 0 ## How many so far, for tests.

var _many := MultiMesh.new()
var _look := ShaderMaterial.new()
var _next := 0
var _wait := 0.0
var _now := 0.0


func _ready() -> void:
	name = "Windows"
	_look.shader = load("res://game/props/secret_lab/saucer_windows.gdshader")
	var quad := QuadMesh.new()
	quad.material = _look
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_custom_data = true
	_many.mesh = quad
	_many.instance_count = COUNT
	for i: int in COUNT:
		_many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _many
	node.layers = City.OUTDOORS
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-3000, 0, -3500), Vector3(6200, 500, 6500))
	add_child(node)


func tick(delta: float, at: Vector3, speed: float, eager := false) -> void:
	_now += delta
	_look.set_shader_parameter(&"now", _now)
	_wait -= delta
	if _wait > 0.0 or (speed < 12.0 and not eager):
		return
	_wait = EACH
	var near := map.walls_near(at)
	if near.is_empty():
		return
	for attempt: int in 26 if eager else clampi(int(speed / 4.0), 6, 22):
		_try(near[randi() % near.size()], at)


func _try(first: int, at: Vector3) -> void:
	var walls := map.walls
	var a := Vector2(walls[first], walls[first + 1])
	var b := Vector2(walls[first + 2], walls[first + 3])
	var bottom := walls[first + 4]
	var top := walls[first + 5]
	var style := int(walls[first + 6])
	var out := (b - a).orthogonal().normalized()
	var beside := Vector2(at.x, at.z)
	if style > 3 or out.dot(beside - a) < 0.0:
		return
	var bays := maxf(roundf(a.distance_to(b) / BAYS[style]), 1.0)
	var low := walls[first + 7]
	var high := maxf(roundf(top / STOREYS[style]), low + 1.0)
	var bay := randi() % int(bays)
	var y := at.y + randf_range(-26.0, 20.0)
	if y < bottom or y > top:
		return
	var storey := floorf(low + (y - bottom) / (top - bottom) * (high - low))
	if storey < 1.0 or storey >= high:
		return
	var frame := FRAMES[style]
	var each := (top - bottom) / (high - low)
	var middle := a.lerp(b, (bay + (frame.x + frame.y) / 2.0) / bays) + out * 0.07
	y = bottom + (storey - low + (frame.z + frame.w) / 2.0) * each
	var there := Vector3(middle.x, y, middle.y)
	if there.distance_to(at) > REACH:
		return
	var size := Vector3((frame.y - frame.x) * a.distance_to(b) / bays, (frame.w - frame.z) * each, 1.0)
	_many.set_instance_transform(_next, Transform3D(Basis.looking_at(Vector3(-out.x, 0, -out.y)).scaled_local(size), there))
	_many.set_instance_custom_data(_next, Color(_now + randf_range(0.15, 0.9), randf(), randf_range(14.0, 40.0), 0.0))
	_next = (_next + 1) % COUNT
	lit += 1
