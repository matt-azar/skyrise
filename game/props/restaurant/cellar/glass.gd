class_name RestCellarGlass
extends Node3D
## A stemmed glass or a decanter that shows how much is in it. The origin is under its foot.

const SHAPES: Dictionary[String, Array] = {
	"wine": [[0.0, 0.0], [0.034, 0.0], [0.034, 0.002], [0.005, 0.007], [0.004, 0.08], [0.02, 0.09], [0.038, 0.112], [0.041, 0.135], [0.034, 0.175]],
	"flute": [[0.0, 0.0], [0.03, 0.0], [0.03, 0.002], [0.004, 0.008], [0.004, 0.07], [0.016, 0.09], [0.024, 0.14], [0.023, 0.21]],
	"decanter": [[0.0, 0.0], [0.06, 0.0], [0.082, 0.02], [0.086, 0.05], [0.07, 0.1], [0.03, 0.145], [0.018, 0.17], [0.017, 0.215], [0.028, 0.235]],
}
const INSIDE: Dictionary[String, Array] = {
	"wine": [[0.0, 0.085], [0.019, 0.093], [0.0365, 0.113], [0.0395, 0.135], [0.0325, 0.175]],
	"flute": [[0.0, 0.074], [0.0145, 0.091], [0.0225, 0.14], [0.0215, 0.21]],
	"decanter": [[0.0, 0.006], [0.058, 0.007], [0.079, 0.022], [0.083, 0.05], [0.067, 0.1], [0.028, 0.144], [0.0165, 0.17]],
}

static var _clear: StandardMaterial3D

var kind := "wine"
var level := 0.0
var surface := 0.0 ## How high the wine stands.

var _wine: MeshInstance3D
var _foam: MeshInstance3D
var _tint: StandardMaterial3D


func _init(new_kind := "wine") -> void:
	kind = new_kind
	RestCellarThings.meshed(self, Shapes.lathe(_outline(SHAPES[kind]), clear(), 22))
	_tint = StandardMaterial3D.new()
	_tint.roughness = 0.06
	_tint.emission_enabled = true
	_tint.emission_energy_multiplier = 0.18
	_wine = RestCellarThings.meshed(self, null)
	_foam = RestCellarThings.meshed(self, null)


static func clear() -> StandardMaterial3D:
	if _clear == null:
		_clear = StandardMaterial3D.new()
		_clear.albedo_color = Color(0.88, 0.95, 0.93, 0.14)
		_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_clear.cull_mode = BaseMaterial3D.CULL_DISABLED
		_clear.roughness = 0.03
		_clear.metallic_specular = 0.8
	return _clear


## `amount` runs from 0 to 1.
func fill(amount: float, color: Color, foam := 0.0) -> void:
	level = clampf(amount, 0.0, 1.0)
	_tint.albedo_color = color
	_tint.emission = color
	var inside: Array = INSIDE[kind]
	var low := float(inside[0][1])
	surface = lerpf(low, float((inside[-1] as Array)[1]) - 0.008, level)
	_wine.visible = level > 0.01
	_foam.visible = _wine.visible and foam > 0.0
	if _wine.visible:
		_wine.mesh = Shapes.lathe(_slice(inside, low, surface), _tint, 22)
	if _foam.visible:
		_foam.mesh = Shapes.lathe(_slice(inside, surface, surface + foam), Blocks.material("#f6eedb r0.95"), 22)


static func _outline(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point: Array in points:
		out.append(Vector2(point[0], point[1]))
	return out


## The part of an outline between two heights, closed below and above.
static func _slice(points: Array, low: float, high: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(0, low)])
	for i: int in points.size():
		var here := Vector2(points[i][0], points[i][1])
		if i > 0:
			var before := Vector2(points[i - 1][0], points[i - 1][1])
			for edge: float in [low, high]:
				if before.y < edge and here.y > edge:
					out.append(before.lerp(here, (edge - before.y) / (here.y - before.y)))
		if here.y > low + 0.0001 and here.y < high - 0.0001:
			out.append(here)
	out.append(Vector2(0, high))
	return out
