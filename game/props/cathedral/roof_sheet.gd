class_name CathedralRoofSheet
extends Prop
## A banner on its pole, or a drawing pinned to a wall, cut from a picture that holds several. The origin is
## the middle of its foot, and it faces +Z.

const PATH := "res://art/pictures/cathedral_roof/%s.jpg"

@export var picture := "banners"
@export var across := 3
@export var down := 2
@export var which := 0
@export var width := 0.8
@export var height := 1.6
@export var cloth := true ## Hangs in folds and has a back, with a crossbar and a pole behind it.
@export var lying := 0.0 ## Degrees that it leans back, for a drawing on a desk.
@export var pole := 2.35 ## How tall the pole is, or 0 for none.


func _ready() -> void:
	rotate_object_local(Vector3.RIGHT, -deg_to_rad(lying))
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(PATH % picture) as Texture2D
	paint.roughness = 0.85
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var foot := pole - height - 0.08 if pole > 0.0 else 0.0
	part(_sheet(paint), Vector3(0, foot, 0))
	var rest := BowlingAssembly.new()
	if cloth:
		rest.lathe([Vector2(0, -width / 2 - 0.05), Vector2(0.022, -width / 2 - 0.04), Vector2(0.022, -width / 2 - 0.01), Vector2(0.012, -width / 2), Vector2(0.012, width / 2), Vector2(0.022, width / 2 + 0.01), Vector2(0.022, width / 2 + 0.04), Vector2(0, width / 2 + 0.05)],
				Vector3(0, foot + height, 0), CathedralRoof.BRASS, Vector3(0, 0, 90), 12)
		if pole > 0.0:
			rest.lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.016, pole), Vector2(0, pole)], Vector3(0, 0, -0.045), CathedralRoof.OAK, Vector3.ZERO, 12)
			for bar: Vector3 in [Vector3(0.028, 0.2, 0.014), Vector3(0.13, 0.028, 0.0145)]:
				rest.box(bar, Vector3(0, pole + (0.1 if bar.y > bar.x else 0.12), -0.045), CathedralRoof.BRASS)
			rest.ball(Vector3.ONE * 0.05, Vector3(0, pole, -0.045), CathedralRoof.BRASS)
	else:
		for x: float in [-1.0, 1.0]:
			for y: float in [0.02, height - 0.02]:
				rest.ball(Vector3(0.014, 0.014, 0.008), Vector3(x * (width / 2 - 0.02), y, 0.006), CathedralRoof.BRASS)
	part(rest.build(), Vector3.ZERO)


## A sheet with its share of the picture, in soft folds where it is cloth.
func _sheet(paint: Material) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := 22 if cloth else 1
	var tall := 10 if cloth else 1
	var part_ := Vector2(1.0 / across, 1.0 / down)
	var corner := Vector2(which % across, which / across) * part_ # Whole rows
	for side: int in (2 if cloth else 1):
		for j: int in tall + 1:
			for i: int in wide + 1:
				var u := i / float(wide)
				var v := j / float(tall)
				var deep := 0.004 + 0.018 * v if cloth else 0.0
				var bend := sin(u * 15.0 + which) * deep + sin(u * 6.0 + v * 1.4 + which * 2.0) * deep * 1.2
				var slope := (cos(u * 15.0 + which) * 15.0 + cos(u * 6.0 + v * 1.4 + which * 2.0) * 7.2) * deep / width
				var way := Vector3(-slope, 0, 1).normalized()
				made.set_normal(way if side == 0 else -way)
				made.set_uv(corner + Vector2(clampf(u, 0.004, 0.996), clampf(v, 0.002, 0.998)) * part_)
				made.add_vertex(Vector3((u - 0.5) * width, height * (1.0 - v), bend + (0.004 if side == 0 else 0.0)))
	for side: int in (2 if cloth else 1):
		var first := side * (tall + 1) * (wide + 1)
		for j: int in tall:
			for i: int in wide:
				var a := first + j * (wide + 1) + i
				var c := a + wide + 1
				var turn := PackedInt32Array([a, a + 1, c, a + 1, c + 1, c])
				if side == 1:
					turn.reverse()
				for k: int in turn:
					made.add_index(k)
	made.set_material(paint)
	return made.commit()
