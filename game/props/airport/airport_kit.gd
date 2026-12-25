class_name AirportKit
## Shapes and small helpers shared by Concourse D's props.

const STEEL := "airport_aluminum"
const RUBBER := "airport_rubber"
const VINYL := "airport_vinyl"
const DARK := "#1c1d1f r0.5"
const YELLOW := "#f4b80c r0.5"
const SHEETS := "res://data/airport/sheets.json"
const PICTURES := "res://art/textures/airport/"

const MODELS := "res://art/models/airport_"

static var _sheets: Dictionary = {}
static var _meshes: Dictionary[String, Mesh] = {}
static var _tinted: Dictionary[String, StandardMaterial3D] = {}
static var _glowing: Dictionary[String, ShaderMaterial] = {}


## One part of a model made by tools/airport/models, such as mesh("phones/phones", "pay").
static func mesh(file: String, node: String) -> Mesh:
	var key := file + ":" + node
	if not _meshes.has(key):
		var scene := (load(MODELS + file + ".glb") as PackedScene).instantiate()
		var found := scene.find_child(node, true, false) as MeshInstance3D
		if found == null:
			push_error("%s has no %s" % [file, node])
			scene.free()
			return null
		_meshes[key] = found.mesh
		scene.free()
	return _meshes[key]


## Gives the white parts of a model, those of one material, a color.
static func tint(node: MeshInstance3D, material: String, color: Color) -> void:
	for surface: int in node.mesh.get_surface_count():
		var old := node.mesh.surface_get_material(surface) as StandardMaterial3D
		if old == null or old.resource_name != material:
			continue
		var key := material + color.to_html()
		if not _tinted.has(key):
			_tinted[key] = old.duplicate() as StandardMaterial3D
			_tinted[key].albedo_color = color
		node.set_surface_override_material(surface, _tinted[key])


## The player, or null in a scene without one.
static func player(from: Node) -> Player:
	return from.get_tree().get_first_node_in_group(&"player") as Player if from.is_inside_tree() else null


## Whether the camera could see a point now. Things change only when it is false.
static func watched(from: Node3D, point: Vector3) -> bool:
	var camera := from.get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


static func sheet(kind: String) -> Dictionary:
	if _sheets.is_empty():
		_sheets = Building.read_json(SHEETS)
	return _sheets[kind]


## A picture cut from a sheet, lit from behind. `glow` is how brightly.
static func picture(kind: String, at: Array, size: Vector2, glow: float) -> ArrayMesh:
	var key := "%s %.2f" % [kind, glow]
	if not _glowing.has(key):
		var material := ShaderMaterial.new()
		material.shader = load("res://game/props/airport/lit_sheet.gdshader") as Shader
		material.set_shader_parameter(&"sheet", load(PICTURES + kind + ".png"))
		material.set_shader_parameter(&"glow", glow)
		_glowing[key] = material
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_glowing[key])
	tool.set_normal(Vector3.BACK)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_uv(Vector2(at[0] + corner.x * at[2], at[1] + corner.y * at[3]))
		tool.add_vertex(Vector3((corner.x - 0.5) * size.x, (0.5 - corner.y) * size.y, 0))
	return tool.commit()


## Four corners in a ring, wound so that the side its normals point to is seen.
static func quad(tool: SurfaceTool, corners: Array[Vector3], normals: Array[Vector3], spots: Array[Vector2]) -> void:
	var face := (corners[1] - corners[0]).cross(corners[2] - corners[0])
	if face.length_squared() < 1e-14:
		face = (corners[2] - corners[0]).cross(corners[3] - corners[0])
	var flip := face.dot(normals[0] + normals[2]) >= 0.0
	for j: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
		tool.set_normal(normals[j])
		tool.set_uv(spots[j])
		tool.add_vertex(corners[j])


## A ribbon with a cross-section of [out, up] points along a level path. Its UV is
## meters along the section and along the path, for moving belts and rails.
static func sweep(section: PackedVector2Array, path: PackedVector3Array, material: Material, closed := false) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	var gone := PackedFloat32Array([0.0])
	for i: int in range(1, path.size()):
		gone.append(gone[-1] + path[i].distance_to(path[i - 1]))
	var outs := PackedVector3Array()
	for i: int in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		outs.append(along.cross(Vector3.UP).normalized())
	var sides := section.size() if closed else section.size() - 1
	var across := 0.0
	for side: int in sides:
		var a := section[side]
		var b := section[(side + 1) % section.size()]
		var way := (b - a).normalized()
		var wide := a.distance_to(b)
		for i: int in path.size() - 1:
			var corners: Array[Vector3] = []
			var normals: Array[Vector3] = []
			var spots: Array[Vector2] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var point := a if step.x == 0 else b
				var at := i + step.y
				corners.append(path[at] + outs[at] * point.x + Vector3.UP * point.y)
				normals.append(outs[at] * -way.y + Vector3.UP * way.x)
				spots.append(Vector2(across + (wide if step.x == 1 else 0.0), gone[at]))
			quad(tool, corners, normals, spots)
		across += wide
	return tool.commit()


## Copies every mesh under `from` into `to`, keeping where they are, with another look.
static func trace(from: Node3D, to: Node3D, look: Callable) -> void:
	for node: Node in [from] + from.find_children("*", "GeometryInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var up := node
		var shown := true
		while up != from:
			at = (up as Node3D).transform * at
			shown = shown and (up as Node3D).visible
			up = up.get_parent()
		var copy: GeometryInstance3D
		var mesh: Mesh
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
			var one := MeshInstance3D.new()
			one.mesh = mesh
			copy = one
		if mesh == null or not shown:
			if copy != null:
				copy.free()
			continue
		for surface: int in mesh.get_surface_count():
			(copy as MeshInstance3D).set_surface_override_material(surface, look.call(mesh.surface_get_material(surface)))
		copy.transform = at
		to.add_child(copy)
