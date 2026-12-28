@tool
class_name Fittings
## Finer railings, window frames, sills and door furniture than the plain ones
## the floors are generated with. They are made as a floor comes in and are lit
## by probes. The baked meshes they replace stay, undrawn, so that no floor's
## light has to be baked again.

const RAIL_MESHES: Array[StringName] = [&"Rail", &"LeftRail", &"RightRail"]
const HEIGHT := 0.95 ## Of a handrail, as `tools/floor_generator.gd` has it.

enum Style { TURNED, METAL, STONE }

static var _made: Dictionary[String, ArrayMesh] = {}


## Dresses the railings and windows in a part of a floor.
static func dress(root: Node) -> void:
	for node: Node in [root] + root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.layers == 0 or mesh.mesh == null:
			continue
		if mesh.name in RAIL_MESHES:
			_dress_rail(mesh)
		elif String(mesh.name).ends_with("Frame") and mesh.get_parent() is StaticBody3D \
				and mesh.mesh.surface_get_material(0) == Blocks.material("window_frame"):
			_dress_window(mesh)


static func _replace(old: MeshInstance3D, mesh: ArrayMesh, at: Vector3, id: String) -> void:
	old.layers = 0 # Still there for the baked shadows.
	var made := Blocks.add_mesh(old.get_parent(), id, mesh, at)
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


# Railings.

static func _dress_rail(old: MeshInstance3D) -> void:
	var shape := old.get_parent().get_node_or_null(NodePath(String(old.name) + "Shape")) as CollisionShape3D
	if shape == null or not shape.shape is BoxShape3D:
		return
	var box := (shape.shape as BoxShape3D).size
	if not is_equal_approx(box.y, HEIGHT + 0.15) or not is_equal_approx(box.z, 0.08):
		return
	var half := shape.transform.basis.x * box.x / 2.0
	var middle := shape.position - Vector3.UP * (HEIGHT + 0.15) / 2.0
	var from := middle - half
	var to := middle + half
	var below := maxf(minf(from.y, to.y) - (old.mesh.get_aabb().position.y + old.position.y), 0.0)
	var panel := old.get_parent().has_node(NodePath(String(old.name) + "Panel"))
	var material := old.mesh.surface_get_material(0)
	var key := "rail %s %s %.3f %s %s" % [from, to, below, panel, material.get_instance_id()]
	if not _made.has(key):
		_made[key] = _rail(from, to, below, panel, material)
	_replace(old, _made[key], Vector3.ZERO, String(old.name) + "Fine")


static func _style(material: Material) -> Style:
	var id := material.resource_path.get_file().get_basename()
	for word: String in ["stone", "marble", "ashlar", "concrete"]:
		if word in id:
			return Style.STONE
	for word: String in ["wood", "oak", "walnut", "maple", "timber", "board", "beam", "white"]:
		if word in id:
			return Style.TURNED
	var plain := material as StandardMaterial3D
	if id.is_empty() and plain != null and plain.metallic < 0.4 and plain.albedo_color.get_luminance() > 0.6:
		return Style.TURNED # Painted woodwork.
	return Style.METAL


static func _rail(from: Vector3, to: Vector3, below: float, panel: bool, material: Material) -> ArrayMesh:
	var style := _style(material)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := to - from
	var run := Vector2(along.x, along.z).length()
	var length := along.length()
	# The handrail lies along the slope.
	var x := along / length
	var z := x.cross(Vector3.UP).normalized()
	var slope := Basis(x, z.cross(x), z)
	var top := (from + to) / 2.0 + Vector3.UP * HEIGHT
	var thick := 0.05
	match style:
		Style.METAL:
			var bar := Shapes.tube(PackedVector3Array([Vector3(-length / 2.0 - 0.025, 0, 0), Vector3(length / 2.0 + 0.025, 0, 0)]), 0.025, material, 8)
			_join(tool, bar, Transform3D(slope, top))
		Style.TURNED:
			_join(tool, _profile(PackedVector2Array([Vector2(-0.022, -0.025), Vector2(0.022, -0.025), Vector2(0.02, -0.008),
					Vector2(0.034, 0.004), Vector2(0.032, 0.02), Vector2(0.018, 0.032), Vector2(-0.018, 0.032), Vector2(-0.032, 0.02),
					Vector2(-0.034, 0.004), Vector2(-0.02, -0.008)]), length + 0.05, material), Transform3D(slope, top))
		Style.STONE:
			thick = 0.09
			_join(tool, _profile(PackedVector2Array([Vector2(-0.05, -0.045), Vector2(0.05, -0.045), Vector2(0.05, -0.022),
					Vector2(0.075, -0.008), Vector2(0.075, 0.022), Vector2(0.055, 0.038), Vector2(-0.055, 0.038), Vector2(-0.075, 0.022),
					Vector2(-0.075, -0.008), Vector2(-0.05, -0.022)]), length + 0.06, material), Transform3D(slope, top))
	for end: Vector3 in [from, to]:
		_post(tool, style, end + Vector3.DOWN * below, HEIGHT + 0.1 + below, material)
	if not panel:
		var gap := 0.19 if style == Style.STONE else 0.12
		var count := maxi(roundi(run / gap), 1)
		var baluster := _baluster(style, HEIGHT + below - thick / 2.0, material)
		for i: int in range(1, count):
			var at := from.lerp(to, float(i) / count) + Vector3.DOWN * below
			_join(tool, baluster, Transform3D(Basis.IDENTITY, at))
	tool.set_material(material)
	return tool.commit()


static func _post(tool: SurfaceTool, style: Style, foot: Vector3, height: float, material: Material) -> void:
	match style:
		Style.METAL:
			_join(tool, Shapes.lathe(PackedVector2Array([Vector2(0.055, 0), Vector2(0.055, 0.012), Vector2(0.032, 0.025),
					Vector2(0.03, height - 0.03), Vector2(0.038, height - 0.02), Vector2(0.038, height), Vector2(0.018, height + 0.008),
					Vector2(0.034, height + 0.035), Vector2(0.028, height + 0.06), Vector2(0, height + 0.07)]), material, 10),
					Transform3D(Basis.IDENTITY, foot))
		Style.TURNED:
			for part: Array in [[Vector3(0.09, 0.24, 0.09), 0.0], [Vector3(0.09, 0.2, 0.09), height - 0.2], [Vector3(0.112, 0.022, 0.112), height]]:
				var size: Vector3 = part[0]
				_join(tool, Blocks.rounded_mesh(size, 0.008, "wood"), Transform3D(Basis.IDENTITY, foot + Vector3.UP * (float(part[1]) + size.y / 2.0)))
			var shaft := height - 0.44
			_join(tool, Shapes.lathe(PackedVector2Array([Vector2(0.042, 0), Vector2(0.028, 0.035), Vector2(0.04, 0.09),
					Vector2(0.027, shaft * 0.75), Vector2(0.038, shaft - 0.04), Vector2(0.028, shaft - 0.025), Vector2(0.042, shaft)]), material, 10),
					Transform3D(Basis.IDENTITY, foot + Vector3.UP * 0.24))
			_join(tool, Shapes.lathe(PackedVector2Array([Vector2(0.022, 0), Vector2(0.018, 0.012), Vector2(0.042, 0.035),
					Vector2(0.044, 0.055), Vector2(0.032, 0.077), Vector2(0, 0.088)]), material, 10),
					Transform3D(Basis.IDENTITY, foot + Vector3.UP * (height + 0.022)))
		Style.STONE:
			for part: Array in [[Vector3(0.17, 0.1, 0.17), 0.0], [Vector3(0.13, height - 0.1, 0.13), 0.1], [Vector3(0.18, 0.045, 0.18), height]]:
				var size: Vector3 = part[0]
				_join(tool, Blocks.rounded_mesh(size, 0.01, "stone"), Transform3D(Basis.IDENTITY, foot + Vector3.UP * (float(part[1]) + size.y / 2.0)))
			_join(tool, Shapes.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.075, 0.03), Vector2(0.066, 0.075), Vector2(0, 0.11)]), material, 10),
					Transform3D(Basis.IDENTITY, foot + Vector3.UP * (height + 0.045)))


static func _baluster(style: Style, height: float, material: Material) -> ArrayMesh:
	var h := height
	match style:
		Style.METAL:
			return Shapes.lathe(PackedVector2Array([Vector2(0.009, 0), Vector2(0.009, h * 0.62), Vector2(0.019, h * 0.65),
					Vector2(0.019, h * 0.67), Vector2(0.009, h * 0.7), Vector2(0.009, h)]), material, 6)
		Style.STONE:
			return Shapes.lathe(PackedVector2Array([Vector2(0.042, 0), Vector2(0.042, h * 0.07), Vector2(0.022, h * 0.1),
					Vector2(0.05, h * 0.3), Vector2(0.021, h * 0.72), Vector2(0.021, h * 0.88), Vector2(0.038, h * 0.92), Vector2(0.038, h)]), material, 8)
	return Shapes.lathe(PackedVector2Array([Vector2(0.016, 0), Vector2(0.016, h * 0.1), Vector2(0.009, h * 0.14),
			Vector2(0.023, h * 0.32), Vector2(0.011, h * 0.62), Vector2(0.009, h * 0.86), Vector2(0.016, h * 0.9), Vector2(0.016, h)]), material, 6)


## A moulding: an outline across it, drawn out along x.
static func _profile(outline: PackedVector2Array, length: float, material: Material) -> ArrayMesh:
	var prism := Shapes.prism(outline, length, material)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(Shapes.loose(prism), 0, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO))
	return tool.commit()


static func _join(tool: SurfaceTool, mesh: Mesh, place: Transform3D) -> void:
	tool.append_from(Shapes.loose(mesh), 0, place)


# Windows.

static func _dress_window(old: MeshInstance3D) -> void:
	var body := old.get_parent()
	var id := String(old.name).trim_suffix("Frame")
	var glass := body.get_node_or_null(NodePath(id + "Glass")) as MeshInstance3D
	if glass == null or not glass.mesh is BoxMesh:
		return
	var size := (glass.mesh as BoxMesh).size
	var sill := body.get_node_or_null(NodePath(id + "Sill")) as MeshInstance3D
	var thickness := 0.0
	if sill != null and sill.mesh is BoxMesh:
		thickness = (sill.mesh as BoxMesh).size.z - 0.1
	else:
		for child: Node in body.get_children():
			var part := child as MeshInstance3D
			if part != null and String(part.name).begins_with("Part") and part.mesh is BoxMesh:
				thickness = (part.mesh as BoxMesh).size.z
				break
	var key := "window %.3f %.3f %.3f %s" % [size.x, size.y, thickness, sill != null]
	if not _made.has(key):
		_made[key] = _window(size.x, size.y, thickness)
	_replace(old, _made[key], old.position, id + "FrameFine")
	if sill != null:
		var board := "sill %.3f %.3f" % [size.x, thickness]
		if not _made.has(board):
			_made[board] = _sill(size.x, thickness)
		_replace(sill, _made[board], sill.position, id + "SillFine")


static func _bar(tool: SurfaceTool, size: Vector3, at: Vector3, material: String, radius := 0.006) -> void:
	_join(tool, Blocks.rounded_mesh(size, radius, material), Transform3D(Basis.IDENTITY, at))


## About its own middle, as the plain frame is.
static func _window(width: float, height: float, thickness: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := "window_frame"
	for side: float in [-1.0, 1.0]:
		_bar(tool, Vector3(0.05, height, 0.09), Vector3(side * (width - 0.05) / 2.0, 0, 0), paint)
		_bar(tool, Vector3(width - 0.1, 0.05, 0.09), Vector3(0, side * (height - 0.05) / 2.0, 0), paint)
	# Upright and level bars part the glass into panes.
	var across := maxi(ceili(width / 1.3), 1)
	for i: int in range(1, across):
		_bar(tool, Vector3(0.04, height - 0.1, 0.07), Vector3(-width / 2.0 + width * i / across, 0, 0), paint)
	var transom := height > 1.5
	if transom:
		_bar(tool, Vector3(width - 0.1, 0.04, 0.072), Vector3(0, height * 0.22, 0), paint)
	# A bead holds each pane, on both faces.
	var pane := width / across
	for i: int in across:
		var middle := -width / 2.0 + pane * (i + 0.5)
		for face: float in [-0.026, 0.026]:
			for side: float in [-1.0, 1.0]:
				_bar(tool, Vector3(0.016, height - 0.1, 0.016), Vector3(middle + side * (pane / 2.0 - 0.052), 0, face), paint, 0.004)
				_bar(tool, Vector3(pane - 0.1, 0.016, 0.016), Vector3(middle, side * (height / 2.0 - 0.058), face), paint, 0.004)
	# Casing on both faces of the wall.
	if thickness > 0.0:
		for face: float in [-1.0, 1.0]:
			var z := face * (thickness / 2.0 + 0.008)
			for side: float in [-1.0, 1.0]:
				_bar(tool, Vector3(0.06, height, 0.016), Vector3(side * (width / 2.0 + 0.028), 0, z), paint, 0.005)
			_bar(tool, Vector3(width + 0.116, 0.07, 0.02), Vector3(0, height / 2.0 + 0.035, z + face * 0.002), paint, 0.005)
			_bar(tool, Vector3(width + 0.15, 0.022, 0.034), Vector3(0, height / 2.0 + 0.081, z + face * 0.009), paint, 0.006)
	tool.set_material(Blocks.material(paint))
	return tool.commit()


## A nosed board with an apron under it on both faces, about the plain sill's
## middle and with its top.
static func _sill(width: float, thickness: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bar(tool, Vector3(width + 0.15, 0.034, thickness + 0.12), Vector3(0, -0.002, 0), "sill", 0.012)
	for face: float in [-1.0, 1.0]:
		var z := face * (thickness / 2.0 + 0.01)
		_bar(tool, Vector3(width + 0.1, 0.05, 0.018), Vector3(0, -0.04, z), "sill", 0.005)
		_bar(tool, Vector3(width + 0.08, 0.014, 0.028), Vector3(0, -0.068, z + face * 0.003), "sill", 0.005)
	tool.set_material(Blocks.material("sill"))
	return tool.commit()


# Doors.

## A knob, a lever or a ring on both faces of a leaf, and the joinery that goes
## with its material. The leaf's hinge is at the origin. A door with a script of
## its own takes the handles only, and may free or hide them for its own.
static func furnish_door(hinge: Node3D, size: Vector3, middle: Vector3, material: String, handles: bool, plain: bool) -> void:
	var cathedral := material.begins_with("cathedral")
	var wooden := not cathedral and ("wood" in material or "oak" in material or "birch" in material or "walnut" in material or "maple" in material)
	var glazed := "glass" in material
	var metal := "brass" if wooden else ("cathedral_iron" if cathedral else "chrome")
	if handles:
		for side: float in [-1.0, 1.0]:
			var key := "handle %s %.3f %s" % [metal, size.x, side]
			if not _made.has(key):
				_made[key] = _handle(size.x, metal, wooden, cathedral, side)
			# One mesh for each face, out at the face's side of the leaf.
			var hardware := Blocks.add_mesh(hinge, "Handle", _made[key], Vector3(middle.x, 0, side * 0.05))
			hardware.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	if glazed or not plain:
		return
	var key := "joinery %s %s" % [material, size]
	if not _made.has(key):
		_made[key] = _joinery(size, material, cathedral)
	if _made[key] != null:
		var joinery := Blocks.add_mesh(hinge, "Joinery", _made[key], middle)
		joinery.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


## For a leaf about the origin, hinged at -x.
static func _handle(width: float, metal: String, wooden: bool, cathedral: bool, side: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made := Blocks.material(metal)
	var x := width / 2.0 - 0.085
	var face := Door.THICKNESS / 2.0 - 0.05 # The mesh stands 0.05 out.
	var out := Basis(Vector3.RIGHT, side * PI / 2.0) # A lathe's axis, out of the door.
	var place := Transform3D(out, Vector3(x, 1.02, side * face))
	if cathedral:
		_bar(tool, Vector3(0.085, 0.17, 0.008), Vector3(x, 1.02, side * (face + 0.004)), metal, 0.003)
		var ring := PackedVector3Array()
		for i: int in 17:
			var turn := TAU * i / 16.0
			ring.append(Vector3(sin(turn) * 0.055, cos(turn) * 0.055 - 0.05, 0))
		_join(tool, Shapes.tube(ring, 0.008, made, 8), Transform3D(Basis.IDENTITY, Vector3(x, 1.03, side * (face + 0.022))))
		_join(tool, Shapes.lathe(PackedVector2Array([Vector2(0.022, 0), Vector2(0.014, 0.012), Vector2(0.018, 0.026), Vector2(0, 0.034)]), made, 10),
				Transform3D(out, Vector3(x, 1.035, side * face)))
	elif wooden:
		_join(tool, Shapes.lathe(PackedVector2Array([Vector2(0.032, 0), Vector2(0.032, 0.005), Vector2(0.024, 0.01), Vector2(0, 0.01)]), made, 14), place)
		_join(tool, Shapes.lathe(PackedVector2Array([Vector2(0.012, 0.008), Vector2(0.01, 0.03), Vector2(0.022, 0.038),
				Vector2(0.03, 0.05), Vector2(0.027, 0.064), Vector2(0.016, 0.071), Vector2(0, 0.073)]), made, 14), place)
		# A keyhole under it.
		_join(tool, Shapes.lathe(PackedVector2Array([Vector2(0.018, 0), Vector2(0.017, 0.006), Vector2(0, 0.007)]), made, 10),
				Transform3D(out, Vector3(x, 0.93, side * face)))
		_bar(tool, Vector3(0.006, 0.016, 0.002), Vector3(x, 0.928, side * (face + 0.007)), "plastic_black", 0.0008)
	else:
		_join(tool, Shapes.lathe(PackedVector2Array([Vector2(0.032, 0), Vector2(0.032, 0.005), Vector2(0.024, 0.01), Vector2(0, 0.01)]), made, 14), place)
		_join(tool, Shapes.tube(Shapes.bent(PackedVector3Array([Vector3(x, 1.02, side * (face + 0.008)), Vector3(x, 1.02, side * (face + 0.048)),
				Vector3(x - 0.035, 1.02, side * (face + 0.056)), Vector3(x - 0.125, 1.016, side * (face + 0.056))]), 4), 0.0095, made, 8),
				Transform3D.IDENTITY)
	tool.set_material(made)
	return tool.commit()


## Moulded panels on a wooden or painted leaf, strap hinges on a church's, and a
## plate to kick on a metal one. About the leaf's middle.
static func _joinery(size: Vector3, material: String, cathedral: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := size.z / 2.0
	var finish := material
	if cathedral:
		finish = "cathedral_iron"
		for side: float in [-1.0, 1.0]:
			for y: float in [-size.y * 0.33, size.y * 0.3]:
				_bar(tool, Vector3(size.x * 0.66, 0.055, 0.008), Vector3(-size.x * 0.17, y, side * (face + 0.003)), finish, 0.003)
				for i: int in 4:
					_bar(tool, Vector3(0.022, 0.022, 0.012), Vector3(-size.x * 0.46 + size.x * 0.17 * i, y, side * (face + 0.008)), finish, 0.006)
	elif "steel" in material or "metal" in material or material == "lab_door" or "enamel" in material:
		finish = "steel"
		for side: float in [-1.0, 1.0]:
			_bar(tool, Vector3(size.x - 0.1, 0.22, 0.006), Vector3(0, -size.y / 2.0 + 0.15, side * (face + 0.002)), finish, 0.002)
	elif size.x > 0.5 and size.y > 1.6:
		var wide := size.x - 0.24
		if material == "wood":
			finish = "walnut" # Darker than the leaf, or the mouldings don't show.
		for side: float in [-1.0, 1.0]:
			for panel: Array in [[-size.y * 0.27, size.y * 0.33], [size.y * 0.2, size.y * 0.47]]:
				var y: float = panel[0]
				var tall: float = panel[1]
				var z := side * (face + 0.005)
				for edge: float in [-1.0, 1.0]:
					_bar(tool, Vector3(0.032, tall, 0.018), Vector3(edge * (wide / 2.0 - 0.013), y, z), finish, 0.005)
					_bar(tool, Vector3(wide - 0.064, 0.032, 0.018), Vector3(0, y + edge * (tall / 2.0 - 0.013), z), finish, 0.005)
				if finish == material: # A raised field, where one color serves both.
					_bar(tool, Vector3(wide - 0.14, tall - 0.14, 0.012), Vector3(0, y, side * (face + 0.002)), finish, 0.004)
	else:
		return null
	tool.set_material(Blocks.material(finish))
	return tool.commit()
