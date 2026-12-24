class_name LibMapsFrame
extends Prop
## A map in a frame on the wall, to look at closely. The back is at z = 0 and the
## picture faces +Z, its middle at the prop's height.

## A sheet of maps.json.
@export var sheet := "cook"
@export var width := 1.0


func _ready() -> void:
	var picture := load(LibMaps.path_of(sheet)) as Texture2D
	var size := Vector2(width, width * picture.get_height() / picture.get_width())
	part(border(size), Vector3.ZERO)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = LibMaps.paint(picture)
	part(quad, Vector3(0, 0, 0.02))
	var sheet_words := LibMaps.sheet(sheet)
	var plate := size.y / 2.0 + 0.026
	words(sheet_words.title, 0.015, Vector3(0, -plate, 0.0395), LibMaps.INK, "serif_bold").visibility_range_end = 5.0
	var stop := station("Look at the map", "", Vector3(size.x, size.y, 0.04), Vector3(0, 0, 0.27), Vector3(0, 0, size.x * 0.9), Vector3.ZERO)
	(stop.get_node(^"Shape") as Node3D).position.z = -0.25 # The station is in front, so it is in reach over a chest.
	var viewer := LibMapsViewer.new()
	viewer.sheet = sheet
	add_child(viewer)
	viewer.serve(stop)


## An oak molding around a picture of this size, with a brass plate below.
static func border(size: Vector2, plated := true) -> ArrayMesh:
	const BAR := 0.052
	var pieces: Array[Array] = [[Ironwork.box(Vector3(size.x + 0.04, size.y + 0.04, 0.012), 0.0, "#4a3220 r0.65"), Vector3(0, 0, 0.006)]]
	for side: float in [-1.0, 1.0]:
		pieces.append([Ironwork.box(Vector3(size.x + BAR * 2.0, BAR, 0.036), 0.008, "lib_oak_loose"), Vector3(0, side * (size.y + BAR) / 2.0, 0.02)])
		pieces.append([Ironwork.box(Vector3(BAR, size.y + BAR, 0.036), 0.008, "lib_oak_loose"), Vector3(side * (size.x + BAR) / 2.0, 0, 0.02)])
		pieces.append([Ironwork.box(Vector3(size.x, 0.008, 0.012), 0.003, "#c39a4a r0.35 m0.85"), Vector3(0, side * (size.y / 2.0 - 0.003), 0.026)])
		pieces.append([Ironwork.box(Vector3(0.008, size.y, 0.012), 0.003, "#c39a4a r0.35 m0.85"), Vector3(side * (size.x / 2.0 - 0.003), 0, 0.026)])
	if plated:
		pieces.append([Ironwork.box(Vector3(minf(0.42, size.x * 0.7), 0.026, 0.004), 0.0, Ironwork.BRASS), Vector3(0, -size.y / 2.0 - 0.026, 0.0375)])
	return Ironwork.join(pieces)
