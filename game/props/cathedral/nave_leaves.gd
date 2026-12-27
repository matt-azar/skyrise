class_name CathedralNaveLeaves
extends Node3D
## An open book or a sheet lying flat, whose print a script draws. The origin is the middle
## of the spine, on the underside, and the top of the page is toward -Z.
##
## `paint` gets a Control to draw on, `WIDE` dots across, and is called again by `redraw`.

const WIDE := 1400

var canvas: Control
var size: Vector2

var _sheet: SubViewport


static func make(parent: Node3D, at: Vector3, new_size: Vector2, paint: Callable, cover := "#1d3678 r0.75", is_book := true) -> CathedralNaveLeaves:
	var made := CathedralNaveLeaves.new()
	made.name = "Leaves"
	made.position = at
	made.size = new_size
	made._build(paint, cover, is_book)
	parent.add_child(made)
	return made


func _build(paint: Callable, cover: String, is_book: bool) -> void:
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(WIDE, roundi(WIDE * size.y / size.x))
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	canvas = Control.new()
	canvas.size = _sheet.size
	canvas.draw.connect(paint.bind(canvas))
	_sheet.add_child(canvas)
	add_child(_sheet)
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.85
	paper.albedo_texture = _sheet.get_texture()
	paper.emission_enabled = true # Small print has to be read in candlelight.
	paper.emission_texture = _sheet.get_texture()
	paper.emission_energy_multiplier = 0.14
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var body := MeshInstance3D.new()
	body.name = "Page"
	body.mesh = _page_mesh(paper, is_book)
	body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(body)
	if is_book:
		var made := BowlingAssembly.new()
		for side: float in [-1.0, 1.0]:
			made.box(Vector3(size.x / 2.0 + 0.008, 0.005, size.y + 0.02), Vector3(side * (size.x / 4.0 + 0.004), 0.0025, 0), cover)
			made.box(Vector3(size.x / 2.0 - 0.004, 0.014, size.y - 0.002), Vector3(side * size.x / 4.0, 0.012, 0), "#cdbf9c r0.95")
		made.box(Vector3(0.008, 0.001, size.y + 0.09), Vector3(0.012, 0.0215, 0.05), "#1f3f94 r0.7") # The ribbon
		var block := MeshInstance3D.new()
		block.mesh = made.build()
		block.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(block)


## Two leaves that rise a little out of the spine.
func _page_mesh(material: Material, is_book: bool) -> ArrayMesh:
	return leaves(size, material) if is_book else leaves(size, material, 0.002, 0.0)


## Both pages of an open book as one curved sheet, `spread` wide and deep. It starts `base` high at the spine,
## and `swell` is how far the pages bow, where 1 is a centimeter or so. `from` and `to` pick a part of the width.
static func leaves(spread: Vector2, material: Material, base := 0.021, swell := 1.0, from := 0.0, to := 1.0) -> ArrayMesh:
	const STEPS := 14
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var places := PackedVector2Array()
	var order := PackedInt32Array()
	for i: int in STEPS + 1:
		var part := float(i) / STEPS
		var across := lerpf(from, to, part)
		var up := base + swell * _rise(across)
		var slope := swell * (_rise(across + 0.005) - _rise(across - 0.005)) / (0.01 * spread.x)
		for end: int in 2:
			points.append(Vector3((across - 0.5) * spread.x, up, (end - 0.5) * spread.y))
			normals.append(Vector3(-slope, 1.0, 0.0).normalized())
			places.append(Vector2(part, end))
		if i > 0:
			var a := i * 2 - 2
			order.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


static func _rise(across: float) -> float:
	var out := absf(across - 0.5) * 2.0
	return 0.012 * sin(minf(out * 1.6, 1.0) * PI) - 0.004 * out


func redraw() -> void:
	canvas.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- Drawing ----------------------------------------------------------------------------

static func fill(on: Control, paper := Color("e4d9bd"), is_book := true) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), paper)
	if not is_book:
		return
	for i: int in 40: # The page darkens into the spine.
		var dark := Color(0.25, 0.18, 0.1, 0.010 * (1.0 - i / 40.0))
		on.draw_rect(Rect2(on.size.x / 2.0 - (40 - i) * 2.4, 0, (40 - i) * 4.8, on.size.y), dark)


## Writes words that wrap at `wide`, and returns the height they took.
static func write(on: Control, text: String, at: Vector2, wide: float, font: String, points: int, ink := Color("2a2420"), align := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var face := Lettering.font(font)
	on.draw_multiline_string(face, at + Vector2(0, face.get_ascent(points)), text, align, wide, points, -1, ink)
	return face.get_multiline_string_size(text, align, wide, points).y
