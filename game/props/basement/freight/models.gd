class_name FreightModels
extends Resource
## The shapes of everything in the lost and found, as loose triangles.
## tools/assets/freight_finds.py writes them.

## How many surfaces cloths.webp has.
@export var layers := 1
## By kind: how many points, its runs of points as [count, color, metal, rough,
## layer, brightness], and all points, normals, texture places and shade, packed. The color
## "t" is the thing's own tint, and "t0.7" a darker shade of it.
@export var things: Dictionary[String, Array] = {}


func build(kind: String, tint: Color) -> FreightMesh:
	var made := FreightMesh.new()
	if not things.has(kind):
		push_error("No such thing: " + kind)
		return made.box(Vector3.ONE * 0.1, Vector3.ZERO, tint.to_html())
	var count: int = things[kind][0]
	var bytes := (things[kind][2] as PackedByteArray).decompress(count * 36, FileAccess.COMPRESSION_DEFLATE)
	made.points = bytes.slice(0, count * 12).to_vector3_array()
	made.normals = bytes.slice(count * 12, count * 24).to_vector3_array()
	made.wraps = bytes.slice(count * 24, count * 32).to_vector2_array()
	made.shades = bytes.slice(count * 32).to_float32_array()
	for run: Array in things[kind][1]:
		var name := String(run[1])
		var paint := Color(name) if name.begins_with("#") else tint
		paint = paint.srgb_to_linear()
		if name.length() > 1 and name.begins_with("t"):
			paint *= float(name.substr(1))
		paint *= float(run[5])
		made.fill(run[0], paint, Vector2(float(run[2]) + 2.0 * float(run[4]), run[3]))
	return made
