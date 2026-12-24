class_name PierFoodFloss
extends Node3D
## Cotton candy on its paper cone. The cone's tip is the origin.

const LAYERS := 13
const BITES := 9

## From 0 to about 1. Good turning gets all of the sugar.
var amount := 0.0
var tint := Color("f3a2b4")

var _paint := ShaderMaterial.new()
var _lumps := PackedFloat32Array()
var _bites: Array[Vector4] = []


func _init() -> void:
	_lumps.resize(16)
	_bites.resize(10)
	_paint.shader = preload("res://game/props/pier/food_floss.gdshader")
	var room := AABB(Vector3(-0.24, 0, -0.24), Vector3(0.48, 0.65, 0.48))
	PierFood.layers(PierFood.grid(48, 30, room), LAYERS, _paint, room, self)
	var cone := BowlingAssembly.new()
	cone.lathe([Vector2(0, 0), Vector2(0.004, 0), Vector2(0.031, 0.24), Vector2(0.029, 0.24), Vector2(0.004, 0.02)], Vector3.ZERO, PierFood.PAPER, Vector3.ZERO, 20)
	for i: int in 4: # A stripe that winds up the paper
		cone.tube(_wind(TAU * i / 4.0), 0.0012, PierFood.CORAL, 4)
	var stick := MeshInstance3D.new()
	stick.mesh = cone.build()
	stick.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(stick)
	_show()


static func _wind(from: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in 15:
		var t := i / 14.0
		var out := 0.0045 + 0.0268 * t
		path.append(Vector3(sin(from + t * 2.6) * out, 0.004 + 0.236 * t, cos(from + t * 2.6) * out))
	return path


## Adds floss on the side of the cone at `angle`, spread out evenly if the cone is turning.
func gather(more: float, angle: float, evenly: float) -> void:
	amount += more
	for i: int in 16:
		var away := absf(angle_difference(angle, TAU * i / 16.0))
		var here := maxf(1.0 - away / 1.1, 0.0) * more * 3.2 * (1.0 - evenly)
		_lumps[i] = clampf(lerpf(_lumps[i], 0.0, more * evenly * 5.0) + here, 0.0, 0.9)
	_show()


## 1 for a round one, down to 0 for one with everything on the same side.
func roundness() -> float:
	var most := 0.0
	for lump: float in _lumps:
		most = maxf(most, lump)
	return 1.0 - clampf(most / 0.6, 0.0, 1.0)


func across() -> float:
	return 0.15 * pow(maxf(amount, 0.0), 0.42)


func top() -> float:
	return 0.235 + across() * 1.3


func set_tint(color: Color) -> void:
	tint = color
	_show()


## Shows it with this many bites left of BITES.
func bite(left: int) -> void:
	var number := BITES - left
	var t := 0.78 - 0.55 * number / BITES # From the top down, going round.
	var angle := number * 2.2
	var wide := across()
	var out := wide * pow(sin(PI * pow(t, 0.9)), 0.52)
	_bites[number - 1] = Vector4(sin(angle) * out, lerpf(_low(), top(), t), cos(angle) * out, wide * 0.62)
	_paint.set_shader_parameter(&"bites", _bites)
	_paint.set_shader_parameter(&"bite_count", number)


## Only the paper cone is left.
func finish() -> void:
	amount = 0.0
	_show()


func _low() -> float:
	return 0.2 - across() * 0.75


func _show() -> void:
	get_child(0).set(&"visible", amount > 0.003)
	_paint.set_shader_parameter(&"color", tint)
	_paint.set_shader_parameter(&"size", across())
	_paint.set_shader_parameter(&"low", _low())
	_paint.set_shader_parameter(&"high", top())
	_paint.set_shader_parameter(&"fuzz", minf(across() * 0.24, 0.03))
	_paint.set_shader_parameter(&"lumps", _lumps)
