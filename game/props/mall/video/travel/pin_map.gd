extends "res://game/props/mall/video/shop.gd"
## A map of the world and a dish of pins. Put one where you have been, or say
## you have.

const SIZE := Vector2(2.7, 1.35)
const MOST := 40
const PAINTS: Array[String] = ["#e8385c r0.3", "#f0b040 r0.3", "#1f8a86 r0.3", "#f4ecd8 r0.3", "#5638a8 r0.3"]

var pins: Array = []

var _land: Image
var _stuck: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	boxes([[Vector3(SIZE.x + 0.1, SIZE.y + 0.1, 0.025), Vector3(0, 0, 0.0125), "walnut"]])
	part(cards([[Rect2(0, 0, 1, 1), SIZE, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0265))]], paper("travel_map", 0.12, 0.7)), Vector3.ZERO)
	_land = (load(SHEETS + "travel_map.webp") as Texture2D).get_image()
	if _land != null and _land.is_compressed():
		_land.decompress()
	_handle = handle("Stick in a pin", Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 0, 0.05), func(_player: Player) -> void:
		var at := pointed(0.027)
		if at == Vector2.INF or absf(at.x) > SIZE.x / 2.0 or absf(at.y) > SIZE.y / 2.0:
			at = Vector2(randf_range(-1.2, 1.2), randf_range(-0.5, 0.5))
		stick(at))


func capture() -> Variant:
	return pins


func restore(state: Variant) -> void:
	if state is Array:
		for pin: Variant in state:
			_add(Vector2(float(pin[0]), float(pin[1])))


func stick(at: Vector2) -> void:
	_add(at)
	sound("mall_v_pin", Vector3(at.x, at.y, 0.03), -6.0, randf_range(0.9, 1.1))
	var east := at.x / SIZE.x * 360.0
	var north := at.y / SIZE.y * 180.0
	Captions.say(self, remark(east, north))


func remark(east: float, north: float) -> String:
	if _is_sea(east, north):
		return ["That is water. People do go.", "Nothing there but whales and weather.", "The middle of the sea. Pack light."][pins.size() % 3]
	if absf(east + 74.0) < 5.0 and absf(north - 40.7) < 5.0:
		return "You are here."
	if north < -62.0:
		return "Very clean. Very far. Nobody to ask for directions."
	if north > 72.0:
		return "North of that is only more of it."
	if east < -30.0:
		return ["A short trip. You could walk it, given a year.", "A good place for pie."][pins.size() % 2] if north > 12.0 else "They will be a season ahead of you."
	if east < 55.0:
		return ["The chairs outside face the street there.", "Somebody there is just waking up."][pins.size() % 2] if north > 34.0 else "Bigger than it looks on this map. Everything there is."
	return ["It is already tomorrow over there.", "A long flight. Two dinners."][pins.size() % 2]


func _is_sea(east: float, north: float) -> bool:
	if _land == null or _land.is_empty():
		return false
	var spot := Vector2i(int((east / 360.0 + 0.5) * _land.get_width()), int((0.5 - north / 180.0) * _land.get_height())).clamp(Vector2i.ZERO, _land.get_size() - Vector2i.ONE)
	var color := _land.get_pixelv(spot)
	return color.b > color.r # The sea is teal and the land is not.


func _add(at: Vector2) -> void:
	var pin := pivot(Vector3(at.x, at.y, 0.027))
	pin.rotation = Vector3(-0.25, 0.2, 0)
	cylinder(0.0016, 0.026, Vector3(0, 0, 0.012), "chrome", pin).rotation.x = PI / 2.0
	ball(0.0085, Vector3(0, 0, 0.028), PAINTS[pins.size() % PAINTS.size()], pin)
	pins.append([at.x, at.y])
	_stuck.append(pin)
	if pins.size() > MOST:
		pins.pop_front()
		(_stuck.pop_front() as Node3D).queue_free()
