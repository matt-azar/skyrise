extends RefCounted
## The tapes of the video store, from data/mall_video.json.

const Art := preload("res://game/props/mall/video/art.gd")
const Shop := preload("res://game/props/mall/video/shop.gd")
const COLUMNS := 12
const ROWS := 6
const SIZE := Vector3(0.105, 0.026, 0.158)
const OUT := Vector3(0.17, -0.2, -0.46)
const CLOSE := Vector3(0, 0, -0.25)

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json("res://data/mall_video.json")
	return _data


static func all() -> Array:
	return data().tapes


static func find(id: String) -> int:
	var list := all()
	for i: int in list.size():
		if list[i].id == id:
			return i
	return -1


static func tape(id: String) -> Dictionary:
	if id == "tuesday":
		return {"id": "tuesday", "title": "TUESDAY", "name": "Tuesday", "section": "none", "minutes": 0, "music": ""}
	return all()[find(id)]


static func of_section(section: String) -> Array[int]:
	var found: Array[int] = []
	var list := all()
	for i: int in list.size():
		if section.is_empty() or list[i].section == section:
			found.append(i)
	return found


static func section(id: String) -> Dictionary:
	for one: Dictionary in data().sections:
		if one.id == id:
			return one
	return {}


static func cell(number: int) -> Rect2:
	return Art.cell(number, COLUMNS, ROWS)


## A tape in its sleeve. `at` is how far it has been played, in seconds.
static func hold(id: String, at := 0.0) -> Held:
	var about := tape(id)
	var held := Held.new(StringName("tape:" + id), String(about.name) if id != "tuesday" else "Tape with no label", SIZE)
	held.data = {"tape": id, "at": at}
	var paint := "#141418 r0.35" if id == "tuesday" else "#" + String(Art.LOOKS[about.look][3]) + " r0.4"
	Blocks.add_mesh(held, "Case", Blocks.box_mesh(SIZE, paint), Vector3(0, SIZE.y / 2.0, 0))
	if id == "tuesday":
		Blocks.add_mesh(held, "Label", Blocks.box_mesh(Vector3(0.08, 0.001, 0.03), "#e8e2d0 r0.9"), Vector3(0, SIZE.y, -0.03))
		var hand := Label3D.new()
		hand.text = "tuesday"
		hand.font = Lettering.font("hand")
		hand.font_size = 64
		hand.pixel_size = 0.0004
		hand.modulate = Color("2a2a50")
		hand.outline_size = 0
		hand.rotation.x = -PI / 2.0
		hand.position = Vector3(0, SIZE.y + 0.0012, -0.03)
		held.add_child(hand)
	else:
		_print(held, about)
		held.verb = "Read the back"
		held.on_use = func(player: Player) -> void: _turn(held, player)
	_hold_out(held, false)
	return held


static func _hold_out(held: Held, back: bool) -> void:
	held.pose = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), CLOSE) if back \
			else Transform3D(Basis(Vector3.UP, -0.25) * Basis(Vector3.RIGHT, PI / 2.0 - 0.18), OUT)
	held.transform = held.pose


static func _turn(held: Held, player: Player) -> void:
	var back: bool = not held.data.get("back", false)
	held.data["back"] = back
	_hold_out(held, back)
	held.verb = "Lower it" if back else "Read the back"
	Sounds.play(player.camera, "page", Vector3(0, -0.1, -0.3), -16.0, 0.8)
	Hands.of(player).describe()


## The front and back of the sleeve, drawn once at a size fit for reading.
static func _print(held: Held, about: Dictionary) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1024, 768)
	viewport.disable_3d = true
	viewport.msaa_2d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var page := Node2D.new()
	page.draw.connect(func() -> void:
		Art.cover(page, about, Rect2(0, 0, 512, 768))
		_back(page, about, Rect2(512, 0, 512, 768)))
	viewport.add_child(page)
	held.add_child(viewport)
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = viewport.get_texture()
	ink.roughness = 0.35
	ink.emission_enabled = true
	ink.emission_texture = ink.albedo_texture
	ink.emission_energy_multiplier = 0.3
	var flat := Vector2(SIZE.x, SIZE.z)
	var front := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, SIZE.y + 0.0004, 0))
	var back := Transform3D(Basis(Vector3.RIGHT, Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0, -0.0004, 0))
	Blocks.add_mesh(held, "Print", Shop.cards([[Rect2(0, 0, 0.5, 1), flat, front], [Rect2(0.5, 0, 0.5, 1), flat, back]], ink), Vector3.ZERO)


static func _back(on: CanvasItem, about: Dictionary, a: Rect2) -> void:
	var p := Art.look(about.look)
	on.draw_rect(a, p[3])
	on.draw_rect(Rect2(a.position + Vector2(24, 24), Vector2(464, 6)), p[4])
	Art.headline(on, about.title, "bold", Rect2(a.position + Vector2(30, 42), Vector2(452, 84)), p[4], Color(0, 0, 0, 0), 2, 0.12)
	for i: int in 3: # Stills.
		var still := Rect2(a.position + Vector2(30 + i * 154, 146), Vector2(144, 108))
		on.draw_rect(still.grow(3), Color("f4ecd8"))
		Art.scene(on, about.scene, still, p, i * 2.3, Vector2(i - 1, 0) * 2.0)
		if i != 0:
			Art.star(on, about.star, still.position + Vector2(30 + i * 28, 68), 26.0 + i * 8, p, i * 0.7)
	on.draw_rect(Rect2(a.position + Vector2(0, 146), Vector2(26, 120)), p[3])
	on.draw_rect(Rect2(a.position + Vector2(486, 146), Vector2(26, 120)), p[3])
	on.draw_rect(Rect2(a.position + Vector2(26, 258), Vector2(462, 40)), p[3])
	Art.paragraph(on, about.blurb, "serif", 31, Rect2(a.position + Vector2(34, 280), Vector2(446, 250)), Color("f8efdc"), false)
	Art.write(on, about.tagline, "serif_bold", 26, a.position + Vector2(256, 560), p[4], 450)
	on.draw_rect(Rect2(a.position + Vector2(24, 590), Vector2(464, 3)), p[4])
	var facts := "%d  /  %d MIN.  /  COLOR%s" % [int(about.year), int(about.minutes), "" if about.section != "old" else ", BUT NOT MUCH"]
	Art.write(on, facts, "sign", 24, a.position + Vector2(256, 616), Color("f8efdc"), 450)
	on.draw_rect(Rect2(a.position + Vector2(30, 645), Vector2(170, 92)), Color.WHITE)
	var x := 40.0
	var bars: int = String(about.id).hash()
	while x < 188.0:
		var wide := 2.0 + (bars % 3) * 2.0
		on.draw_rect(Rect2(a.position + Vector2(x, 652), Vector2(wide, 64)), Color.BLACK)
		x += wide + 2.0 + (bars / 5 % 2) * 3.0
		bars = absi(bars * 31 + 7) % 1000003
	Art.write(on, "KINDLY REWIND VIDEO", "sign", 13, a.position + Vector2(115, 727), Color.BLACK, 150)
	Art.write(on, "PLEASE REWIND.", "bold", 40, a.position + Vector2(350, 672), p[4], 240)
	Art.write(on, "We can tell.", "hand", 40, a.position + Vector2(350, 715), Color("f8efdc"), 240)
