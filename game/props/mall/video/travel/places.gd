extends RefCounted
## Where the travel agency can send people, and the tickets it prints.

const Art := preload("res://game/props/mall/video/art.gd")
const COLUMNS := 5
const ROWS := 3

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json("res://data/mall_travel.json")
	return _data


static func all() -> Array:
	return data().places


static func find(id: String) -> Dictionary:
	for place: Dictionary in all():
		if place.id == id:
			return place
	return {}


## The place that suits three answers best. The last answer of the last
## question has only one place that suits.
static func choose(far: int, air: int, want: int) -> Dictionary:
	if want == 3:
		return find("skyrise")
	var best: Dictionary = {}
	var most := -1.0
	for place: Dictionary in all():
		if place.id == "skyrise":
			continue
		var points := (3.0 if int(place.far) == far else 0.0) + (2.2 if int(place.air) == air else 0.0) + (2.6 if int(place.want) == want else 0.0)
		if points > most:
			most = points
			best = place
	return best


## Everything is on it, but the way back.
static func ticket(id: String, shop: Node) -> Held:
	var place := find(id)
	var held := Held.new(StringName("ticket:" + id), "Ticket to " + String(place.name).capitalize(), Vector3(0.19, 0.004, 0.08))
	held.pose = Transform3D(Basis(Vector3.UP, -0.16) * Basis(Vector3.RIGHT, 1.35), Vector3(0.12, -0.14, -0.32))
	held.data = {"place": id, "flown": false}
	Blocks.add_mesh(held, "Card", Blocks.box_mesh(Vector3(0.19, 0.0012, 0.08), "#f6ecd4 r0.6"), Vector3(0, 0.001, 0))
	var seat := "%d%s" % [randi_range(2, 31), ["A", "F"].pick_random()] if id != "skyrise" else "YOURS"
	shop.call(&"canvas", Vector2i(760, 320), Vector2(0.19, 0.08), Vector3(0, 0.0018, 0), func(on: CanvasItem) -> void:
		var p := Art.look(place.look)
		on.draw_rect(Rect2(0, 0, 760, 320), Color("f6ecd4"))
		Art.scene(on, place.scene, Rect2(0, 0, 210, 320), p, 1.0)
		on.draw_rect(Rect2(210, 0, 20, 320), Color("f6ecd4"))
		on.draw_rect(Rect2(230, 0, 530, 62), Color("1f8a86"))
		Art.write(on, "ELSEWHERE TRAVEL", "bold", 48, Vector2(495, 32), Color("fff4dc"), 480)
		Art.write(on, place.name, "bold", 66, Vector2(495, 108), Color("4a2246"), 490)
		var facts := [["FROM", "HERE"], ["GATE", String(place.gate)], ["SEAT", seat], ["TIME", String(place.hours)]]
		for i: int in 4:
			Art.write(on, facts[i][0], "sign", 22, Vector2(296 + i * 128, 168), Color("8a7a70"))
			Art.write(on, facts[i][1], "sign", 38, Vector2(296 + i * 128, 204), Color("2a2030"), 118)
		Art.write(on, "RETURN: " + ("NOT NEEDED" if id == "skyrise" else "ASK AT THE OTHER END"), "typed", 26, Vector2(495, 256), Color("a03028"), 480)
		on.draw_dashed_line(Vector2(622, 278), Vector2(622, 320), Color("8a7a70"), 2.0, 6.0)
		Art.write(on, "Try it first in our window seat.", "serif", 24, Vector2(420, 296), Color("4a3a3c"), 370), 0.25, held)
	(held.get_node(^"Sheet") as Node3D).rotation.x = -PI / 2.0
	return held
