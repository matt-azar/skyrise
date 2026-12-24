class_name FreightGoods
## Things the player can carry here, and how to write them down for the save: a
## find from the lost and found, or a parcel. Anything else (a cup from upstairs)
## can be handled too, but is forgotten when the floor unloads.

const FIND := &"freight_find"
const PARCEL := &"freight_parcel"
const SLIP := &"freight_slip"
const KRAFT: Array[String] = ["#a98457", "#b28f62", "#9c784c"]


## Writes a held thing down, or returns an empty dictionary if it can't be.
static func pack(item: Held) -> Dictionary:
	if item != null and item.id in [FIND, PARCEL, SLIP, FreightClaim.ID]:
		var data := item.data.duplicate(true)
		data["is"] = String(item.id)
		return data
	return {}


static func unpack(data: Dictionary) -> Held:
	match String(data.get("is", "")):
		"freight_parcel":
			return parcel(data)
		"freight_slip":
			return slip(String(data.text), String(data.title))
		"freight_claim":
			return FreightClaim.held(String(data.number))
	return find(data)


## How heavy a thing is, in pounds.
static func pounds(item: Held) -> float:
	return float(item.data.get("pounds", maxf(0.1, item.size.x * item.size.y * item.size.z * 420.0)))


## What to call a thing in the middle of a sentence.
static func called(item: Held) -> String:
	return item.title.left(1).to_lower() + item.title.substr(1)


# ---- Finds ----

## A thing with its paper tag. `data` has `kind`, `tint` and `tag`, and maybe `place`
## (the shelf it came from).
static func find(data: Dictionary) -> Held:
	var kind := String(data.kind)
	var tint := String(data.tint)
	var bounds := FreightThings.build(kind, tint).bounds()
	var tag: Dictionary = data.tag
	var item := Held.new(FIND, String(tag.title), bounds.size.max(Vector3.ONE * 0.03))
	item.data = data.duplicate(true)
	item.data.erase("is")
	var body := MeshInstance3D.new()
	body.name = "Thing"
	body.mesh = FreightThings.mesh(kind, tint)
	body.position = Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
	item.add_child(body)
	var big := bounds.size[bounds.size.max_axis_index()]
	var away := clampf(big * 1.25, 0.42, 1.1)
	item.pose = Transform3D(Basis(Vector3.UP, -0.45), Vector3(0.13 + big * 0.18, -0.16 - bounds.size.y * 0.55, -away))
	item.mass = clampf(big * 2.0, 0.2, 4.0)
	var paper := tag_paper(tag)
	paper.name = "Tag"
	item.add_child(paper)
	var hang := Transform3D(item.pose.basis.inverse(), item.pose.affine_inverse() * Vector3(-0.17, -0.1, -0.4))
	paper.transform = hang
	item.set_meta(&"hang", hang)
	FreightTricks.give(item)
	return item


## A paper tag that can be read, facing +Z.
static func tag_paper(tag: Dictionary) -> Node3D:
	var paper := Node3D.new()
	var made := FreightMesh.new()
	made.look(0.0, 0.9).prism([[-0.05, -0.078], [0.05, -0.078], [0.05, 0.062], [0.032, 0.078], [-0.032, 0.078], [-0.05, 0.062]], 0.0012, Vector3.ZERO, String(tag.get("paper", "#d9c594")))
	made.ring(0.007, 0.0014, Vector3(0, 0.066, 0.001), "#8a5a34", Vector3(90, 0, 0), 8)
	made.tube([Vector3(0, 0.066, 0.001), Vector3(0.012, 0.1, -0.01), Vector3(0.05, 0.14, -0.05)], 0.0011, "#c9b98a", 3)
	var plate := MeshInstance3D.new()
	plate.mesh = made.mesh()
	paper.add_child(plate)
	_print(paper, "LOST PROPERTY   No. %s" % tag.number, "sign", 0.0062, Vector3(0, 0.05, 0.0012), "7a2a22")
	_print(paper, String(tag.title), "hand", 0.0105, Vector3(0, 0.034, 0.0012), "25356b")
	_print(paper, "FOUND", "sign", 0.0048, Vector3(0, 0.0165, 0.0012), "7a2a22")
	_print(paper, String(tag.place), "hand", 0.0095, Vector3(0, 0.0, 0.0012), "25356b")
	_print(paper, "ON", "sign", 0.0048, Vector3(0, -0.0185, 0.0012), "7a2a22")
	_print(paper, String(tag.date), "hand", 0.0095, Vector3(0, -0.029, 0.0012), "25356b")
	if not String(tag.get("note", "")).is_empty():
		_print(paper, String(tag.note), "hand", 0.0088, Vector3(0, -0.055, 0.0012), "25356b")
	return paper


static func _print(paper: Node3D, text: String, font: String, height: float, at: Vector3, color: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 48
	label.pixel_size = height / 48.0
	label.outline_size = 0
	label.width = 0.09 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = -10.0
	label.modulate = Color(color)
	label.position = at
	label.visibility_range_end = 4.0
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	paper.add_child(label)


# ---- Parcels ----

## A new parcel. `to` is who it is for, in one or two lines.
static func new_parcel(to: String, size: Vector3, look := 0, weight := 3.0) -> Dictionary:
	return {"is": String(PARCEL), "to": to, "size": [size.x, size.y, size.z], "look": look, "pounds": weight,
			"tape": true, "string": look % 2 == 0, "stamps": [], "inside": {}}


static func parcel(data: Dictionary) -> Held:
	var size := Vector3(data.size[0], data.size[1], data.size[2])
	var item := Held.new(PARCEL, "Parcel", size)
	item.data = data.duplicate(true)
	item.data.erase("is")
	item.mass = clampf(float(data.pounds) * 0.3, 0.5, 6.0)
	item.pose = Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, 0.5), Vector3(0.05, -0.24 - size.y, -0.42 - size.z / 2.0))
	item.verb = "Open"
	item.on_use = func(player: Player) -> void: _open(player, item)
	dress(item)
	return item


## Draws a parcel again after something was stuck on it.
static func dress(item: Held) -> void:
	for old: Node in item.get_children():
		item.remove_child(old)
		old.queue_free()
	var data := item.data
	var size := item.size
	var m := FreightMesh.new()
	m.look(0.0, 0.9).box(size, Vector3.ZERO, KRAFT[int(data.look) % KRAFT.size()])
	if data.get("tape", false):
		m.look(0.0, 0.5).box(Vector3(size.x + 0.002, size.y + 0.002, 0.045), Vector3(0, -0.0005, 0), "#c9a868")
	if data.get("string", false):
		m.look(0.0, 0.9).box(Vector3(0.005, size.y + 0.008, size.z + 0.008), Vector3(size.x * 0.27, -0.002, 0), "#e2d6b8")
		m.box(Vector3(0.005, size.y + 0.008, size.z + 0.008), Vector3(-size.x * 0.27, -0.002, 0), "#e2d6b8")
	if not String(data.to).is_empty():
		m.look(0.0, 0.85).box(Vector3(minf(0.17, size.x * 0.7), 0.002, minf(0.1, size.z * 0.55)), Vector3(-size.x * 0.05, size.y + 0.0015, size.z * 0.06), "#ece4cf")
	if data.has("postage"):
		m.box(Vector3(0.075, 0.002, 0.03), Vector3(size.x / 2.0 - 0.055, size.y + 0.002, -size.z / 2.0 + 0.035), "#ece4cf")
	var body := MeshInstance3D.new()
	body.mesh = m.mesh()
	item.add_child(body)
	if not String(data.to).is_empty():
		_flat(item, String(data.to), "hand", 0.016, Vector3(-size.x * 0.05, size.y + 0.0035, size.z * 0.06), "25356b", 0.0, minf(0.16, size.x * 0.68))
	if data.has("postage"):
		_flat(item, String(data.postage), "typed", 0.0085, Vector3(size.x / 2.0 - 0.055, size.y + 0.004, -size.z / 2.0 + 0.035), "8a2a24", 0.0, 0.075)
	var angle := 0.18
	for stamp: String in data.stamps:
		_flat(item, stamp, "bold", 0.024, Vector3(-size.x * 0.12, size.y + 0.0035, -size.z * 0.3), "a03028", angle, 0.4)
		angle = -angle


static func _flat(item: Held, text: String, font: String, height: float, at: Vector3, color: String, turn: float, wide: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 48
	label.pixel_size = height / 48.0
	label.outline_size = 0
	label.width = wide / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = -8.0
	label.modulate = Color(color)
	label.transform = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -PI / 2.0), at)
	label.visibility_range_end = 7.0
	item.add_child(label)


static func _open(player: Player, item: Held) -> void:
	var inside: Dictionary = item.data.get("inside", {})
	Sounds.play(player, "freight_tear", Vector3(0, 1.3, 0), -8.0)
	var hands := Hands.of(player)
	hands.discard()
	if inside.is_empty():
		Captions.say(player, "Shredded paper, and nothing else.")
	else:
		hands.take(unpack(inside))
		Captions.say(player, "Inside: " + hands.item.title.to_lower() + ".")


# ---- Slips ----

## A slip of paper with a few words by hand.
static func slip(text: String, title := "Slip of paper") -> Held:
	var item := Held.new(SLIP, title, Vector3(0.13, 0.004, 0.16))
	item.data = {"text": text, "title": title, "pounds": 0.01}
	item.pose = Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0.12, -0.14, -0.38))
	var paper := Node3D.new()
	paper.name = "Paper"
	item.add_child(paper)
	var m := FreightMesh.new()
	m.look(0.0, 0.9).box(Vector3(0.13, 0.16, 0.001), Vector3(0, -0.08, 0), "#e9e1c8")
	var plate := MeshInstance3D.new()
	plate.mesh = m.mesh()
	paper.add_child(plate)
	_print(paper, text, "hand", 0.0115, Vector3(0, 0, 0.0014), "25356b")
	var label := paper.get_child(1) as Label3D
	label.width = 0.115 / label.pixel_size
	item.verb = "Read"
	item.on_use = func(player: Player) -> void:
		var close: bool = not item.get_meta(&"reading", false)
		item.set_meta(&"reading", close)
		var near := item.pose.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0, -0.01, -0.24))
		paper.create_tween().tween_property(paper, "transform", near if close else Transform3D.IDENTITY, 0.22)
		Sounds.play(player, "page", Vector3(0, 1.4, 0), -14.0)
	return item
