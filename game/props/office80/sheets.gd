class_name Office80Sheets
## Helpers for the machines that handle OfficePaper sheets. A sheet may hold two
## things that plain documents do not: "strikes" from a typewriter and a
## "picture" from the copier. "copy" counts how many times it has been copied.

const NEAR := 3.5


## Like OfficePaper.make, and also shows strikes, pictures and copier dirt.
static func hold(sheet: Dictionary) -> Held:
	var held := OfficePaper.make(sheet)
	if not is_special(sheet):
		return held
	var plain := held.get_child(0)
	held.remove_child(plain)
	plain.free()
	var station := Sheet.new()
	station._data = sheet
	held.add_child(station)
	held.on_use = func(player: Player) -> void: station.use(player)
	return held


static func is_special(sheet: Dictionary) -> bool:
	return sheet.has("strikes") or sheet.has("picture") or int(sheet.get("copy", 0)) > 0


static func page_material(holder: Node, sheet: Dictionary, page := 0) -> StandardMaterial3D:
	if not is_special(sheet):
		return OfficePaper.page_material(holder, sheet, page)
	var drawing := SubViewport.new()
	drawing.size = DocumentPage.pixels(sheet)
	drawing.disable_3d = true
	drawing.render_target_update_mode = SubViewport.UPDATE_ONCE
	drawing.add_child(_content(sheet, page, drawing.size))
	if int(sheet.get("copy", 0)) > 0:
		drawing.add_child(Dirt.new(sheet, drawing.size))
	holder.add_child(drawing)
	return material_of(drawing.get_texture())


static func material_of(texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.roughness = 0.7
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.albedo_texture = texture
	material.emission_enabled = true
	material.emission_energy_multiplier = 0.12
	material.emission_texture = texture
	return material


## A sheet lying face up. Free it and its drawing goes too.
static func lying(sheet: Dictionary, parent: Node3D, at := Vector3.ZERO, page := 0) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = OfficePaper.size_of(sheet)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.rotation.x = -PI / 2.0
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	mesh.material = page_material(node, sheet, page)
	return node


static func _content(sheet: Dictionary, page: int, size: Vector2i) -> Control:
	var content: Control
	if sheet.has("picture"):
		var picture := TextureRect.new()
		picture.texture = load(String(sheet.picture)) as Texture2D
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		content = picture
	elif sheet.has("strikes") and page == 0:
		content = Office80TypedPage.new(Office80TypedSheet.from_sheet(sheet), sheet)
	else:
		content = DocumentPage.new(sheet, page)
	if sheet.has("picture") or sheet.has("strikes") and page == 0:
		_add_stamps(content, sheet, page, size)
	content.size = size
	content.pivot_offset = Vector2(size) / 2.0
	content.rotation_degrees = float(sheet.get("tilt", 0.0))
	return content


## Stamps go over pictures and strikes, which have no blocks to sit among.
static func _add_stamps(content: Control, sheet: Dictionary, page: int, size: Vector2i) -> void:
	var y := size.y * 0.8
	if sheet.has("strikes"):
		y = minf(y, DocumentPage.MARGIN + (Office80TypedSheet.from_sheet(sheet).last_line() + 1.5) * Office80TypedSheet.pitch())
	for block: Dictionary in sheet.pages[page]:
		if not block.has("stamp"):
			continue
		var label := Label.new()
		label.text = block.stamp
		label.position = Vector2(size.x * 0.42 + fmod(y * 3.0, 90.0), y)
		label.rotation = -0.09 + fmod(y, 7.0) * 0.02
		label.modulate.a = 0.78
		Lettering.apply(label, "bold", 58, Color(String(block.get("color", "b0302a"))))
		if sheet.has("picture"):
			var under := StyleBoxFlat.new()
			under.bg_color = Color("d8d5ca")
			under.set_content_margin_all(8)
			label.add_theme_stylebox_override("normal", under)
		content.add_child(label)
		y += 84.0


## The sheet as a copier gives it back: gray paper, black ink, a little crooked and
## worse each time. `light` runs from -2 to 2, darkest first.
static func copy_of(sheet: Dictionary, light := 0) -> Dictionary:
	var copy := sheet.duplicate(true)
	var times := int(sheet.get("copy", 0)) + 1
	copy["copy"] = times
	copy["tilt"] = float(sheet.get("tilt", 0.0)) + [-1.1, 0.8, 1.6, -0.7][hash(times * 31 + int(sheet.get("seed", 0))) % 4]
	copy["seed"] = randi() % 100000
	copy["light"] = light
	if not String(sheet.get("name", "sheet")).begins_with("copy"):
		copy["name"] = "copy of " + String(sheet.get("name", "sheet"))
	if sheet.has("picture"):
		return copy
	copy["paper"] = ["a9a69d", "c2bfb6", "d5d2c9", "e6e4dd", "f3f2ee"][light + 2]
	copy["ink"] = ["0b0b0b", "121212", "1c1c1c", "45443f", "8d8b84"][light + 2]
	copy["accent"] = copy.ink
	var worn := clampf((times - 1) * 0.035 + maxf(0.0, light - 1) * 0.02, 0.0, 0.5)
	for page: Array in copy.pages:
		for block: Dictionary in page:
			for part: String in ["title", "text", "small"]:
				if block.has(part):
					block[part] = _wear(block[part], worn)
			if block.has("stamp") or block.has("hand"):
				block["color"] = copy.ink
	if copy.has("strikes"):
		copy["strikes"] = (copy.strikes as Array).filter(func(_one: Array) -> bool: return randf() >= worn)
	return copy


## Letters lost to a tired drum.
static func _wear(text: String, worn: float) -> String:
	if worn <= 0.0:
		return text
	var out := ""
	for letter: String in text:
		out += " ." [randi() % 2] if letter != " " and letter != "\n" and randf() < worn else letter
	return out


## Everything a sheet says, in order.
static func words_of(sheet: Dictionary) -> PackedStringArray:
	var found := PackedStringArray()
	for page: Array in sheet.get("pages", []):
		for block: Dictionary in page:
			for part: String in ["title", "text", "small", "hand", "stamp"]:
				if block.has(part) and not String(block[part]).strip_edges().is_empty():
					found.append(String(block[part]))
			for row: Array in block.get("columns", []):
				found.append("  ".join(PackedStringArray(row)))
	return found


## Specks, a dark edge and streaks.
class Dirt extends Control:
	var _sheet: Dictionary

	func _init(sheet: Dictionary, new_size: Vector2) -> void:
		_sheet = sheet
		size = new_size

	func _draw() -> void:
		var dice := RandomNumberGenerator.new()
		dice.seed = int(_sheet.get("seed", 1))
		var times := int(_sheet.copy)
		var strength := clampf(1.0 - 0.25 * float(_sheet.get("light", 0)), 0.4, 1.5)
		for i: int in 60 + 90 * mini(times, 6):
			var gray := Color(0.05, 0.05, 0.05, dice.randf_range(0.15, 0.6) * strength)
			draw_circle(Vector2(dice.randf() * size.x, dice.randf() * size.y), dice.randf_range(0.4, 1.7), gray)
		for i: int in 2 + times:
			var x := dice.randf() * size.x
			draw_line(Vector2(x, 0), Vector2(x + dice.randf_range(-2, 2), size.y), Color(0.05, 0.05, 0.05, 0.07 * strength), dice.randf_range(1, 4))
		# Where the original did not reach the edge of the glass.
		var lean := tan(deg_to_rad(float(_sheet.get("tilt", 0.0)))) * size.y
		var wide := 7.0 + absf(lean) * 0.5
		var ends := Vector2(wide - lean / 2.0, wide + lean / 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(maxf(ends.x, 1), 0), Vector2(maxf(ends.y, 1), size.y), Vector2(0, size.y)]),
				Color(0.07, 0.07, 0.07, 0.85))
		for i: int in 40:
			var y := size.y * i / 40.0
			draw_circle(Vector2(lerpf(ends.x, ends.y, i / 40.0) + dice.randf_range(-2, 3), y), dice.randf_range(1, 4), Color(0.07, 0.07, 0.07, 0.5))


## An OfficePaper that knows about strikes, pictures and copies.
class Sheet extends OfficePaper:
	func _draw_page() -> void:
		if _sheet != null:
			_sheet.queue_free()
		var before := get_child_count()
		(_paper.mesh as QuadMesh).material = Office80Sheets.page_material(self, _data, _page)
		_sheet = get_child(before) as SubViewport
