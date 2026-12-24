class_name HotelDollhouse
extends HotelStory
## The hotel as a dollhouse in its own suite. A lamp is lit in the room the
## player was in last. Look long enough and the light sets off to find them.

const WIDTH := 1.32
const DEEP := 0.24
const STOREY := 0.25
const BASE := 0.62
## Each storey from the bottom: rooms with their left edge and width in twentieths.
const PLAN: Array[Array] = [
	[["bar", 0, 3], ["scullery", 3, 2], ["kitchen", 5, 3], ["hall", 8, 5], ["laundry", 13, 2], ["exchange", 15, 2], ["office", 17, 1], ["dining", 18, 2]],
	[["library", 0, 4], ["barber", 4, 2], ["ballroom", 6, 4], ["gallery", 10, 5], ["backstage", 15, 1], ["cloakroom", 16, 1], ["card_room", 17, 3]],
	[["suite_sitting", 0, 3], ["room_2401", 3, 2], ["room_2402", 5, 2], ["room_2403", 7, 2], ["gallery_24", 9, 3], ["room_2404", 12, 2], ["room_2405", 14, 3], ["room_2406", 17, 3]],
	[["room_2513", 0, 3], ["room_2501", 3, 2], ["room_2502", 5, 2], ["room_2503", 7, 2], ["gallery_25", 9, 2], ["room_2504", 11, 2], ["room_2505", 13, 2], ["room_2506", 15, 2], ["room_2508", 17, 3]],
]
const NAMES := {"hall": "The hall", "gallery": "The mezzanine", "gallery_24": "The gallery on 24", "gallery_25": "The gallery on 25", "exchange": "The telephone exchange",
		"suite_sitting": "This room", "bar": "The bar", "scullery": "The scullery", "kitchen": "The kitchen", "laundry": "The laundry", "office": "The office", "dining": "The dining room",
		"library": "The library", "barber": "The barber shop", "ballroom": "The ballroom", "backstage": "Backstage", "cloakroom": "The cloakroom", "card_room": "The card room"}

var lit := ""

var _light: OmniLight3D
var _glow: MeshInstance3D
var _station: PropStation
var _walk: Array[String] = []
var _next_step := 0.0


func _ready() -> void:
	_glow = part(Blocks.box_mesh(Vector3.ONE, "#ffc878 g0.8"), Vector3.ZERO)
	_light = lamp(Vector3.ZERO, Color("ffc070"), 0.16, 0.34)
	_station = station("Look into the dollhouse", "", Vector3(WIDTH + 0.05, 1.15, 0.3), Vector3(0, 1.14, 0.0), Vector3(0, 1.3, 1.02), Vector3(0, 1.17, 0))
	_station.began.connect(_on_began)
	_station.finished.connect(func() -> void: set_process(false))
	set_process(false)
	begin_story()
	_light_up("hall")


## The middle of a room's back wall, and its size.
static func spot(id: String) -> Rect2:
	for storey: int in PLAN.size():
		for room: Array in PLAN[storey]:
			if room[0] == id:
				var unit := WIDTH / 20.0
				return Rect2(-WIDTH / 2.0 + float(room[1]) * unit, BASE + storey * STOREY, float(room[2]) * unit, STOREY)
	return Rect2()


static func name_of(id: String) -> String:
	return NAMES.get(id, "Room " + id.trim_prefix("room_"))


func _show_kept() -> void:
	_light_up(String(kept.get("lit", "hall")))


## Follows the player around the hotel, all but in here.
func _look() -> void:
	super()
	var hotel := Hotel.of(self)
	if hotel == null or inside:
		return
	var place := hotel.player_place()
	if place.contains("corridor"):
		place = "gallery_24" if place.begins_with("s2") else "gallery_25"
	elif place.contains("passage"):
		place = ["hall", "gallery", "gallery_24", "gallery_25"][int(place[1])]
	if place != lit and spot(place).size.x > 0.0:
		_light_up(place)


func _light_up(id: String) -> void:
	lit = id
	kept["lit"] = id
	var room := spot(id)
	var middle := room.get_center()
	_glow.position = Vector3(middle.x, middle.y, -DEEP / 2.0 + 0.012)
	_glow.scale = Vector3(room.size.x - 0.012, room.size.y - 0.014, 0.002)
	_light.position = Vector3(middle.x, middle.y + 0.05, 0.06)


func _on_began() -> void:
	Captions.say(self, "%s. The light is on." % name_of(lit))
	_walk = _way_home(lit)
	_next_step = 6.0
	set_process(true)


## The rooms a small light would pass through on its way to the suite.
func _way_home(from: String) -> Array[String]:
	var here := 0
	for storey: int in PLAN.size():
		for room: Array in PLAN[storey]:
			if room[0] == from:
				here = storey
	var landings: Array[String] = ["hall", "gallery", "gallery_24", "gallery_25"]
	var way: Array[String] = []
	while here != 2:
		way.append(landings[here])
		here += 1 if here < 2 else -1
	way.append(landings[2])
	way.append("suite_sitting")
	way.erase(from)
	return way


func _process(delta: float) -> void:
	_next_step -= delta
	if _next_step > 0.0 or _walk.is_empty():
		return
	_next_step = 2.6
	_light_up(_walk.pop_front())
	sound("switch", _light.position, -22.0, 1.6)
	if _walk.is_empty():
		Captions.say(self, "It has stopped outside a room with a dollhouse in it.", 5.0)
