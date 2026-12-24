class_name TrickPuppet
extends Node3D
## Something on the miniature street that can be moved between two frames. Where
## it is and how it stands are eight numbers, so a frame of film is numbers too.
##
## It faces +Z and its origin is on the street.

const X := 0
const Z := 1
const TURN := 2
const POSE := 3 # The first of the four that the pose keys change.
const HEAD := 7
const COUNT := 8

## What the four pose keys do: {name, from, to, by} goes up and back down,
## {name, by} goes round from 0 to 1, and `ahead` also moves it along.
var moves: Array[Dictionary] = []
var title := ""
## Where it may stand, in meters from the middle of the table.
var bounds := Rect2(-0.8, -0.16, 1.6, 0.9)
var start := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
## How wide it is, for the ring around the one picked.
var wide := 0.4

var _back: Array[bool] = [false, false, false, false]


## Stands as the numbers say.
func pose(_values: PackedFloat32Array) -> void:
	pass


## The numbers after one press of a pose key.
func step(values: PackedFloat32Array, key: int) -> PackedFloat32Array:
	var move := moves[key]
	var result := values.duplicate()
	var i := POSE + key
	if not move.has("to"):
		result[i] = snappedf(fposmod(values[i] + float(move.by), 1.0), 0.001)
	else:
		var way := -1.0 if _back[key] else 1.0
		if values[i] + way * float(move.by) > float(move.to) + 0.001 or values[i] + way * float(move.by) < float(move.from) - 0.001:
			way = -way
			_back[key] = way < 0.0
		result[i] = snappedf(clampf(values[i] + way * float(move.by), move.from, move.to), 0.001)
	if move.has("ahead"):
		return shift(result, Vector2(sin(result[TURN]), cos(result[TURN])) * float(move.ahead))
	return result


func shift(values: PackedFloat32Array, by: Vector2) -> PackedFloat32Array:
	var result := values.duplicate()
	result[X] = clampf(values[X] + by.x, bounds.position.x, bounds.end.x)
	result[Z] = clampf(values[Z] + by.y, bounds.position.y, bounds.end.y)
	return result


func turn(values: PackedFloat32Array, by: float) -> PackedFloat32Array:
	var result := values.duplicate()
	result[TURN] = wrapf(values[TURN] + by, -PI, PI)
	return result


## A soft dark patch, since the studio lamps cast no shadows.
func _shadow(size: Vector2) -> MeshInstance3D:
	var quad := PlaneMesh.new()
	quad.size = size
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = _soft()
	paint.render_priority = -1
	quad.material = paint
	var node := Blocks.add_mesh(self, "Shadow", quad, Vector3.UP * 0.012)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static var _softness: GradientTexture2D

static func _soft() -> Texture2D:
	if _softness == null:
		var shades := Gradient.new()
		shades.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		shades.colors = PackedColorArray([Color(0, 0, 0, 0.78), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0)])
		_softness = GradientTexture2D.new()
		_softness.gradient = shades
		_softness.width = 64
		_softness.height = 64
		_softness.fill = GradientTexture2D.FILL_RADIAL
		_softness.fill_from = Vector2(0.5, 0.5)
		_softness.fill_to = Vector2(1.0, 0.5)
	return _softness
