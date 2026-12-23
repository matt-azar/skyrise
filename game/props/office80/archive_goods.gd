class_name Office80Goods
## What stands on the archive's shelves: boxes, ledgers, folders and cases. A
## whole shelving unit's worth is one mesh with one material, so it draws at once.
## tools/office80/archive_art.py draws the texture and knows the same places.

enum Kind { BOX, LEDGERS, FOLDERS, CASES, SPARSE }

const TEXTURE := "res://art/textures/office80_archive/goods.jpg"
const VARIANTS := 6
const BAYS := 3 # On each side of a unit.
const BOXES := 15 # In each bay, three to a shelf, from the top left.
const SHELVES: Array[float] = [1.87, 1.43, 0.99, 0.55, 0.11] # Top of each board.
const SLOT := Vector3(0.322, 0.405, 0.385)
const FRONT := 0.385 # From the middle of the unit to the front of its things.
const BOX := Vector3(0.3, 0.25, 0.37)

const CARD := Rect2(516, 1796, 248, 248)
const PAGES := Rect2(772, 1796, 248, 248)
const CLOTH := Rect2(1028, 1796, 248, 248)
const WHITE := Rect2(1290, 1802, 200, 200)
const BOARD_TINTS: Array[String] = ["b08c60", "d2c8b0", "9c7a50", "848a7a"]
const COVER_TINTS: Array[String] = ["5c1f1c", "26382c", "2b2a2c", "6b4a26", "5c1f1c", "24304a", "26382c", "7a2f22",
		"3a2a20", "28292b", "64502e", "472026", "8a8c86", "a7503a", "33524f", "5a5a58"]

static var _material: StandardMaterial3D
static var _units: Dictionary[int, ArrayMesh] = {}

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _uvs := PackedVector2Array()
var _colors := PackedColorArray()
var _corners := PackedInt32Array()
var _dice := RandomNumberGenerator.new()
## Things deep in a shelf get darker.
var _in_shelf := false


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_texture = load(TEXTURE) as Texture2D
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.85
		_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _material


## Which variant stands at an aisle, so that cards can point at real boxes.
static func variant_at(aisle: int, first_bay: int) -> int:
	return posmod(aisle * 5 + first_bay / (2 * BAYS) * 3, VARIANTS)


## What a slot holds. `bay` counts from 0 within the unit, `number` from 1.
static func kind_at(variant: int, bay: int, number: int) -> Kind:
	var roll := absi(hash(Vector3i(variant, bay, number))) % 100
	if roll < 54:
		return Kind.BOX
	if roll < 74:
		return Kind.LEDGERS
	if roll < 86:
		return Kind.FOLDERS
	return Kind.CASES if roll < 95 else Kind.SPARSE


## The bottom middle of a slot, at the front of the shelf, facing out of it.
static func slot_place(bay: int, number: int) -> Transform3D:
	var row := (number - 1) / 3
	var x := -1.0 + bay % BAYS + ((number - 1) % 3 - 1) * SLOT.x
	var at := Transform3D(Basis.IDENTITY, Vector3(x, SHELVES[row], FRONT))
	return at if bay < BAYS else Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * at


## The slot at a point on the front of side 0 or 1, as [bay, number].
static func slot_near(point: Vector3) -> Vector2i:
	var side := 0 if point.z > 0.0 else 1
	var x := point.x if side == 0 else -point.x
	var bay := clampi(floori(x + 1.5), 0, BAYS - 1)
	var place := clampi(floori((x + 1.5 - bay - 0.5) / SLOT.x + 1.5), 0, 2)
	var row := 0
	while row < SHELVES.size() - 1 and point.y < SHELVES[row] - 0.01:
		row += 1
	return Vector2i(bay + side * BAYS, row * 3 + place + 1)


## Everything on one unit. `boxed` slots hold a box whatever the variant says,
## `bare` ones nothing. Units with neither share one mesh for each variant.
static func unit_mesh(variant: int, boxed: Array[Vector2i] = [], bare: Array[Vector2i] = [], umbrellas := false) -> ArrayMesh:
	var plain := boxed.is_empty() and bare.is_empty() and not umbrellas
	if plain and _units.has(variant):
		return _units[variant]
	var goods := Office80Goods.new()
	goods._in_shelf = true
	for bay: int in 2 * BAYS:
		for number: int in range(1, BOXES + 1):
			var slot := Vector2i(bay, number)
			if slot in bare:
				continue
			goods._dice.seed = hash(Vector3i(variant, bay, number * 7 + 1))
			var kind := Kind.BOX if slot in boxed else kind_at(variant, bay, number)
			var place := slot_place(bay, number)
			if umbrellas and kind != Kind.BOX:
				goods._umbrella(place)
			else:
				goods._fill(kind, place, number, slot in boxed)
			goods.ticket(place * Transform3D(Basis.IDENTITY, Vector3(0, -0.017, 0.008)), 0.04, number)
	var mesh := goods.commit()
	if plain:
		_units[variant] = mesh
	return mesh


## One closed or open box, standing on its own. `part` is "body", "lid" or "all".
static func box_mesh(design: int, label: int, part := "all") -> ArrayMesh:
	var goods := Office80Goods.new()
	if part != "lid":
		goods._box_body(Transform3D(Basis.IDENTITY, Vector3(0, 0, BOX.z / 2.0)), design, label, part == "body")
	if part != "body":
		goods._box_lid(Transform3D(Basis.IDENTITY, Vector3(0, 0, BOX.z / 2.0)), design, part == "lid")
	return goods.commit()


func commit() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material())
	return mesh


## The design and label of a box on a shelf, for the copy that comes out.
static func box_look(variant: int, bay: int, number: int) -> Vector2i:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(Vector3i(variant, bay, number * 7 + 1))
	return Vector2i(dice.randi() % 4, dice.randi() % 32)


func _fill(kind: Kind, place: Transform3D, number: int, by_hand := false) -> void:
	match kind:
		Kind.BOX:
			var design := _dice.randi() % 4
			var label := _dice.randi() % 32
			var turned := place * Transform3D(Basis(Vector3.UP, _dice.randf_range(-0.03, 0.03)),
					Vector3(_dice.randf_range(-0.006, 0.006), 0, -_dice.randf_range(0.005, 0.03)))
			_box_body(turned, design, -1 if by_hand else label)
			_box_lid(turned, design)
			ticket(turned * Transform3D(Basis.IDENTITY, Vector3(-0.112, 0.05, 0.0025)), 0.05, number)
			if number > 3 and _dice.randf() < 0.3: # Something left on top.
				ledger_flat(turned * Transform3D(Basis(Vector3.UP, _dice.randf_range(-0.1, 0.1)), Vector3(0, BOX.y + 0.004, -0.16)), _dice.randi() % 12)
		Kind.LEDGERS:
			var x := -0.155
			var lean := 0.0
			while x < 0.115:
				var thick := _dice.randf_range(0.034, 0.055)
				var tall := _dice.randf_range(0.28, 0.35)
				if x > 0.06 and _dice.randf() < 0.4:
					lean = 0.09
				var spine := _dice.randi() % 16
				ledger(place * Transform3D(Basis(Vector3.BACK, lean), Vector3(x + thick / 2.0 + lean * 0.3, 0, -_dice.randf_range(0.0, 0.03))),
						Vector3(thick, tall, _dice.randf_range(0.24, 0.29)), spine)
				x += thick + 0.002
		Kind.FOLDERS:
			var piles := 1 + _dice.randi() % 2
			for i: int in piles:
				var tall := _dice.randf_range(0.1, 0.17)
				var at := place * Transform3D(Basis(Vector3.UP, _dice.randf_range(-0.05, 0.05)), Vector3(_dice.randf_range(-0.01, 0.01), i * 0.175, -0.02 - i * 0.015))
				block(at, Vector3(0.29, tall, 0.33), Rect2(_dice.randi() % 4 * 512 + 4, 1540, 504, 248 * tall / 0.17), CARD, Color("cdb27c"))
		Kind.CASES:
			for i: int in 3:
				var design := _dice.randi() % 4
				block(place * Transform3D(Basis.IDENTITY, Vector3((i - 1) * 0.105, 0, -_dice.randf_range(0.0, 0.02))), Vector3(0.102, 0.31, 0.27),
						Rect2(design * 128 + 1, 1793, 126, 254), CARD, Color("8f8f88"))
		Kind.SPARSE:
			for i: int in 2:
				ledger_flat(place * Transform3D(Basis(Vector3.UP, _dice.randf_range(-0.1, 0.1)), Vector3(0, i * 0.046, -0.15)), _dice.randi() % 12)


## A bound book standing with its spine out.
func ledger(place: Transform3D, size: Vector3, design: int) -> void:
	var cover := Color(COVER_TINTS[design])
	block(place, size, Rect2(design * 128 + 1, 1026, 126, 508), CLOTH, cover)
	var paper := place * Transform3D(Basis.IDENTITY, Vector3(0, size.y + 0.0006, -0.008))
	_quad(paper, [Vector3(-size.x * 0.36, 0, 0), Vector3(size.x * 0.36, 0, 0), Vector3(size.x * 0.36, 0, -size.z + 0.01), Vector3(-size.x * 0.36, 0, -size.z + 0.01)],
			Vector3.UP, PAGES, Color("c8bfa4"))


## A bound book lying down with its spine out, from the middle of its underside.
func ledger_flat(place: Transform3D, design: int) -> void:
	var laid := place * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.145, 0.022, 0.115))
	block(laid, Vector3(0.044, 0.29, 0.23), Rect2(design * 128 + 1, 1026, 126, 508), CLOTH, Color(COVER_TINTS[design]))


func ticket(place: Transform3D, width: float, number: int) -> void:
	var half := Vector2(width, width * 0.75) / 2.0
	_quad(place, [Vector3(-half.x, -half.y, 0), Vector3(half.x, -half.y, 0), Vector3(half.x, half.y, 0), Vector3(-half.x, half.y, 0)],
			Vector3.BACK, Rect2((number - 1) * 128 + 1, 929, 126, 94), Color.WHITE)


## A box from its bottom middle front. An open one shows its inside.
func _box_body(place: Transform3D, design: int, label: int, open := false) -> void:
	var tint := Color(BOARD_TINTS[design])
	var front := Rect2(design * 512 + 2, 2, 508, 412)
	block(place, BOX, front, CARD, tint, not open)
	if open:
		var inner := Vector3(BOX.x / 2.0 - 0.004, BOX.y - 0.004, BOX.z - 0.004)
		var dark := tint.darkened(0.35)
		_quad(place, [Vector3(-inner.x, 0.005, -0.004), Vector3(inner.x, 0.005, -0.004), Vector3(inner.x, 0.005, -inner.z), Vector3(-inner.x, 0.005, -inner.z)], Vector3.UP, CARD, dark)
		_quad(place, [Vector3(-inner.x, 0.005, -inner.z), Vector3(inner.x, 0.005, -inner.z), Vector3(inner.x, inner.y, -inner.z), Vector3(-inner.x, inner.y, -inner.z)], Vector3.BACK, CARD, dark)
		_quad(place, [Vector3(inner.x, 0.005, -0.004), Vector3(-inner.x, 0.005, -0.004), Vector3(-inner.x, inner.y, -0.004), Vector3(inner.x, inner.y, -0.004)], Vector3.FORWARD, CARD, dark)
		for side: float in [-1.0, 1.0]:
			var x := side * inner.x
			_quad(place, [Vector3(x, 0.005, -side * 0.18 - 0.185), Vector3(x, 0.005, side * 0.18 - 0.185), Vector3(x, inner.y, side * 0.18 - 0.185), Vector3(x, inner.y, -side * 0.18 - 0.185)],
					Vector3(-side, 0, 0), CARD, dark)
		block(place * Transform3D(Basis.IDENTITY, Vector3(0, BOX.y - 0.003, 0)), Vector3(BOX.x, 0.003, 0.005), CARD, CARD, tint)
		block(place * Transform3D(Basis.IDENTITY, Vector3(0, BOX.y - 0.003, -BOX.z + 0.005)), Vector3(BOX.x, 0.003, 0.005), CARD, CARD, tint)
		for side: float in [-1.0, 1.0]:
			block(place * Transform3D(Basis.IDENTITY, Vector3(side * (BOX.x / 2.0 - 0.0025), BOX.y - 0.003, 0)), Vector3(0.005, 0.003, BOX.z), CARD, CARD, tint)
	# A label of -1 is blank, for words written by hand.
	var plate := Rect2(label % 8 * 256 + 2, 416 + label / 8 * 128 + 2, 252, 124) if label >= 0 else CARD
	_quad(place * Transform3D(Basis.IDENTITY, Vector3(0.028, 0.095, 0.0015)), [Vector3(-0.09, -0.045, 0), Vector3(0.09, -0.045, 0), Vector3(0.09, 0.045, 0), Vector3(-0.09, 0.045, 0)],
			Vector3.BACK, plate, Color.WHITE if label >= 0 else Color("e4dabf"))


func _box_lid(place: Transform3D, design: int, hollow := false) -> void:
	var tint := Color(BOARD_TINTS[design]).darkened(0.08)
	var at := place * Transform3D(Basis.IDENTITY, Vector3(0, BOX.y - 0.045, 0.006))
	block(at, Vector3(BOX.x + 0.012, 0.05, BOX.z + 0.012), CARD, CARD, tint)
	if hollow:
		var half := Vector2(BOX.x, BOX.z) / 2.0
		_quad(at * Transform3D(Basis.IDENTITY, Vector3(0, 0.001, -half.y - 0.006)), [Vector3(-half.x, 0, -half.y), Vector3(half.x, 0, -half.y), Vector3(half.x, 0, half.y), Vector3(-half.x, 0, half.y)],
				Vector3.DOWN, CARD, tint.darkened(0.4))


## A furled green umbrella lying on the shelf, handle out.
func _umbrella(place: Transform3D) -> void:
	for i: int in 1 + _dice.randi() % 3:
		var at := place * Transform3D(Basis(Vector3.UP, _dice.randf_range(-0.06, 0.06)), Vector3(-0.1 + i * 0.09, 0.03, -0.07))
		_taper(at, 0.026, 0.017, 0.24, CLOTH, Color("2f7a4c"), 0.0)
		_taper(at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.075)), 0.006, 0.006, 0.08, WHITE, Color("c8ccd0"), 0.0)
		var hook := at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.1))
		for bend: int in 7: # The crook of the handle.
			var turn := PI * bend / 6.0
			_taper(hook * Transform3D(Basis(Vector3.RIGHT, -turn), Vector3(0, 0.024 - cos(turn) * 0.024, sin(turn) * 0.024 - 0.022)), 0.0085, 0.0085, 0.018, WHITE, Color("8a5a30"), 0.0)


## A tapered six-sided bar from its front end, running back.
func _taper(place: Transform3D, front: float, back: float, length: float, picture: Rect2, tint: Color, _spin: float) -> void:
	for i: int in 6:
		var a := Vector3(cos(TAU * i / 6), sin(TAU * i / 6), 0)
		var b := Vector3(cos(TAU * (i + 1) / 6), sin(TAU * (i + 1) / 6), 0)
		_quad(place, [a * front, a * back + Vector3(0, 0, -length), b * back + Vector3(0, 0, -length), b * front], (a + b).normalized(), picture, tint.darkened(0.12 * (i % 2)))
		_quad(place, [Vector3.ZERO, a * front, b * front, b * front], Vector3.BACK, picture, tint.darkened(0.2))


## A block from the bottom middle of its front face, without an underside.
func block(place: Transform3D, size: Vector3, front: Rect2, sides: Rect2, tint: Color, top := true) -> void:
	var x := size.x / 2.0
	var y := size.y
	var z := -size.z
	_quad(place, [Vector3(-x, 0, 0), Vector3(x, 0, 0), Vector3(x, y, 0), Vector3(-x, y, 0)], Vector3.BACK, front, Color.WHITE if front != sides else tint)
	_quad(place, [Vector3(x, 0, 0), Vector3(x, 0, z), Vector3(x, y, z), Vector3(x, y, 0)], Vector3.RIGHT, sides, tint)
	_quad(place, [Vector3(-x, 0, z), Vector3(-x, 0, 0), Vector3(-x, y, 0), Vector3(-x, y, z)], Vector3.LEFT, sides, tint)
	if top:
		_quad(place, [Vector3(-x, y, 0), Vector3(x, y, 0), Vector3(x, y, z), Vector3(-x, y, z)], Vector3.UP, sides, tint)
	_quad(place, [Vector3(x, 0, z), Vector3(-x, 0, z), Vector3(-x, y, z), Vector3(x, y, z)], Vector3.FORWARD, sides, tint)


## Four corners from the lower left, counted against the clock as seen.
func _quad(place: Transform3D, corners: Array[Vector3], normal: Vector3, picture: Rect2, tint: Color) -> void:
	var first := _points.size()
	var facing := (place.basis * normal).normalized()
	var spots: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i: int in 4:
		var point := place * corners[i]
		_points.append(point)
		_normals.append(facing)
		_uvs.append((picture.position + spots[i] * picture.size) / 2048.0)
		var light := 1.0
		if _in_shelf:
			var deep := clampf((FRONT - absf(point.z)) / 0.3, 0.0, 1.0)
			light = lerpf(1.0, 0.22, sqrt(deep))
			if normal != Vector3.BACK: # Tops and sides sit in the gaps.
				light *= 0.7
		_colors.append(Color(tint.r * light, tint.g * light, tint.b * light))
	var flip := (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) < 0.0
	for i: int in ([0, 1, 2, 0, 2, 3] if flip else [0, 2, 1, 0, 3, 2]):
		_corners.append(first + i)


## Joins the meshes directly under a node into one, with a surface for each
## material. For parts built in code that never move on their own.
static func join(root: Node3D, others: Array[Node] = []) -> MeshInstance3D:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in root.get_children():
		var part := node as MeshInstance3D
		if part == null or node in others:
			continue
		var paint := part.mesh.surface_get_material(0)
		if not tools.has(paint):
			tools[paint] = SurfaceTool.new()
			tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[paint].set_material(paint)
		var arrays := part.mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null: # Else a later part with corners shared would hide it.
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[paint].append_from(plain, 0, part.transform)
		root.remove_child(part)
		part.free()
	var joined := ArrayMesh.new()
	for paint: Material in tools:
		tools[paint].commit(joined)
	var result := MeshInstance3D.new()
	result.name = "Model"
	result.mesh = joined
	result.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(result)
	return result
