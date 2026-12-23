extends Prop
## A lit exhibit sign for one animal or for a whole tank: white on sea green.
## The wall sign's origin is the middle of its back. aq_sign_lectern stands up.

const DOTS := Vector2(700, 880) # Upright. A lectern's is WIDE dots across.
const WIDE := 1000.0
const BACK := Color("0f3a38")
const BRASS := Color("d9b46a")

## An id from data/aquarium/species.json.
@export var species := ""
## Or one from data/aquarium/tanks.json.
@export var tank_id := ""


func _ready() -> void:
	var size := _size()
	var quad := QuadMesh.new()
	quad.size = size
	var paper := ShopPrint.paper(0.75, 0.35)
	paper.albedo_color = Color("6a8a86") # Dimmer in room light, so the glow does the work.
	quad.material = paper
	var face := part(quad, _at().origin)
	face.basis = _at().basis
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var across := DOTS.x if size.y > size.x else WIDE
	var dots := Vector2(across, roundf(across * size.y / size.x))
	ShopPrint.onto(paper, ShopPrint.page(dots, BACK, _draw_animal if not species.is_empty() else _draw_tank), self)


func _size() -> Vector2:
	return Vector2(0.48, 0.6)


func _at() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0365))


func _draw_animal(on: Control) -> void:
	var facts: Dictionary = SeaLife.species().get(species, {})
	if facts.is_empty():
		push_error("No animal called " + species)
		return
	var wide := on.size.x
	var tall := on.size.y
	var nameless := String(facts.name).is_empty()
	on.draw_rect(Rect2(26, 26, wide - 52, tall - 52), Color(BRASS, 0.7), false, 3.0)
	ShopPrint.write(on, str(int(facts.number)), Vector2(56, 44), 46, BRASS, "deco")
	var depth := String(SeaLife._file("signs").depths.get(species, ""))
	var long := ShopPrint.font("sign").get_string_size(depth, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
	ShopPrint.write(on, depth, Vector2(wide - 56 - long, 52), 36, BRASS)
	if nameless:
		return
	if wide > tall:
		SeaPictures.draw(on, species, Rect2(50, 190, 380, 380), Color("bfe0d6"))
		var down := 150.0
		down += ShopPrint.write(on, facts.name, Vector2(470, down), 70, Color.WHITE, "sign", false, wide - 520)
		down += ShopPrint.write(on, facts.latin, Vector2(470, down), 40, Color("9fcfc4"), "serif", false, wide - 520) + 18.0
		on.draw_rect(Rect2(470, down, 90, 4), BRASS)
		ShopPrint.write(on, facts.blurb, Vector2(470, down + 22), 46, Color.WHITE, "sign_light", false, wide - 530)
		return
	var room := tall - 500.0
	SeaPictures.draw(on, species, Rect2(wide / 2.0 - room / 2.0 - 10, 88, room + 20, room), Color("bfe0d6"))
	var y := 100.0 + room
	var points := 68 if String(facts.name).length() < 17 else 56
	y += ShopPrint.write(on, facts.name, Vector2(56, y), points, Color.WHITE, "sign", false, wide - 100)
	y += ShopPrint.write(on, facts.latin, Vector2(56, y - 2), 36, Color("9fcfc4"), "serif", false, wide - 100) + 18.0
	on.draw_rect(Rect2(56, y, 90, 4), BRASS)
	ShopPrint.write(on, facts.blurb, Vector2(56, y + 20), 42, Color.WHITE, "sign_light", false, wide - 108)


func _draw_tank(on: Control) -> void:
	var tank: Dictionary = SeaLife.tanks().get(tank_id, {})
	if tank.is_empty():
		push_error("No tank called " + tank_id)
		return
	var facts: Dictionary = SeaLife._file("signs").tanks.get(tank_id, {})
	var wide := on.size.x
	var tall := on.size.y
	on.draw_rect(Rect2(26, 26, wide - 52, tall - 52), Color(BRASS, 0.7), false, 3.0)
	var y := 48.0
	y += ShopPrint.write(on, tank.name, Vector2(56, y), 66, Color.WHITE, "sign", false, wide - 100)
	if facts.has("depth") and not String(facts.depth).is_empty():
		y += ShopPrint.write(on, facts.depth, Vector2(56, y), 36, BRASS)
	y += 12.0
	on.draw_rect(Rect2(56, y, 90, 4), BRASS)
	y += 18.0
	var halved := wide > tall # Words on the left, animals on the right.
	y += ShopPrint.write(on, String(facts.get("blurb", "")), Vector2(56, y), 38, Color.WHITE, "sign_light", false, (wide / 2.0 if halved else wide) - 108) + 20.0
	var here: Array[String] = []
	for id: String in SeaLife.species():
		if SeaLife.species()[id].tank == tank_id and not String(SeaLife.species()[id].name).is_empty():
			here.append(id)
	if here.is_empty():
		return
	var left := 56.0
	if halved:
		left = wide / 2.0
		y = 150.0
	var row := minf((tall - 56.0 - y) / here.size(), 120.0)
	for id: String in here:
		SeaPictures.draw(on, id, Rect2(left, y + 4, 150, row - 8), Color("bfe0d6"))
		var about: Dictionary = SeaLife.species()[id]
		ShopPrint.write(on, "%d  %s" % [int(about.number), about.name], Vector2(left + 170, y + row / 2.0 - 24), 36 if halved else 40, Color.WHITE)
		y += row
