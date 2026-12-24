class_name MobyMastheadKit
## Shapes and pictures that the mastheads, the gallery and the sail loft share.

const FOLDER := "res://art/pictures/moby_masthead/"
const PAPERS := "res://data/moby_dick/masthead_papers.json"
const CLOTH := "moby_canvas_loose"

static var _papers: Dictionary = {}
static var _paper: StandardMaterial3D


## Cloth: a grid of points from `point`, which gets 0..1 across and down. Seen from both sides.
static func cloth(across: int, down: int, point: Callable, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for side: int in 2:
		for j: int in down + 1:
			for i: int in across + 1:
				tool.set_uv(Vector2(float(i) / across, float(j) / down))
				tool.set_smooth_group(side)
				tool.add_vertex(point.call(float(i) / across, float(j) / down) as Vector3)
	var row := across + 1
	for side: int in 2:
		var first := side * row * (down + 1)
		for j: int in down:
			for i: int in across:
				var a := first + j * row + i
				var corners: Array[int] = [a, a + 1, a + row, a + 1, a + row + 1, a + row]
				if side == 1:
					corners.reverse()
				for corner: int in corners:
					tool.add_index(corner)
	tool.generate_normals()
	tool.set_material(material)
	return tool.commit()


## A picture from papers.jpg, this high, flat and facing +Z with its middle at the origin.
static func paper(id: String, height: float) -> QuadMesh:
	if _papers.is_empty():
		_papers = Building.read_json(PAPERS)
		_paper = StandardMaterial3D.new()
		_paper.albedo_texture = load(FOLDER + "papers.jpg") as Texture2D
		_paper.roughness = 0.85
		_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var at: Array = _papers.papers[id].at
	var sheet := float(_papers.size)
	var material := _paper.duplicate() as StandardMaterial3D
	material.uv1_offset = Vector3(float(at[0]) / sheet, float(at[1]) / sheet, 0)
	material.uv1_scale = Vector3(float(at[2]) / sheet, float(at[3]) / sheet, 1)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(height * float(at[2]) / float(at[3]), height)
	mesh.material = material
	return mesh


static func facts_of(id: String) -> Dictionary:
	paper(id, 1.0)
	return _papers.papers[id]


## The round black edge of a telescope's view. Free it when the eye leaves the glass.
static func eyepiece(parent: Node) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = -1 # Under the game's own words.
	var ring := ColorRect.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/moby/masthead_eyepiece.gdshader") as Shader
	ring.material = look
	layer.add_child(ring)
	parent.add_child(layer)
	return layer


## The part of mist.png with this number: spouts 0 to 2, then the foam and the flame.
static func mist(region: Rect2) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/moby/masthead_mist.gdshader") as Shader
	look.set_shader_parameter(&"sheet", load(FOLDER + "mist.png"))
	look.set_shader_parameter(&"region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	return look


## Coils of rope lying flat, about the origin.
static func coil(art: BowlingAssembly, at: Vector3, radius: float, turns: int, material: String, turn := Basis.IDENTITY) -> void:
	var path: Array[Vector3] = []
	var steps := turns * 14
	for i: int in steps + 1:
		var a := TAU * i / 14.0
		var layer := float(i) / steps
		path.append(at + turn * Vector3(cos(a) * radius * (1.0 - 0.12 * sin(a * 0.37)), layer * 0.028 * turns * 0.6, sin(a) * radius * (1.0 - 0.1 * layer)))
	art.tube(path, 0.011, material, 6)


## Turns a station's front to -Z, for things used from the gallery's side of the rail. Its
## camera stays where it was.
static func turn_front(station: PropStation) -> void:
	var half := Basis(Vector3.UP, PI)
	station.basis = half
	station.view.transform = Transform3D(half.inverse()) * station.view.transform
