class_name CasinoSlots
## What the slot hall's machines share: their data, pay tables and the meter of the Comet.

const ART := "res://art/textures/casino_slots/"
const METER := 1962 ## Nobody has taken the meter since opening night.
const METER_AGAIN := 500
const STOPS := 20

static var _data: Dictionary = {}


## An entry of data/casino_slots.json: "mule", "comet", "wheel" and so on.
static func read(id: String) -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json("res://data/casino_slots.json")
	return _data[id]


## Coins paid for the symbols on the line, for each coin played.
static func pay(theme: Dictionary, line: Array[int]) -> int:
	var best := 0
	for rule: Array in theme.pays:
		if line.slice(0, int(rule[1])).all(func(symbol: int) -> bool: return symbol == int(rule[0])):
			best = maxi(best, int(rule[2]))
	return best


static func line_at(theme: Dictionary, stops: Array[int]) -> Array[int]:
	var line: Array[int] = []
	for reel: int in 3:
		line.append(int(theme.strips[reel][posmod(stops[reel], STOPS)]))
	return line


static func meter(from: Node) -> int:
	return int(Casino.book(from, "slots").get("meter", METER))


static func set_meter(from: Node, chips: int) -> void:
	Casino.book(from, "slots")["meter"] = mini(chips, 99999)


## Adds a pane of lit glass to a mesh. `part` is its share of the picture, from 0 to 1.
static func pane(tool: SurfaceTool, at: Transform3D, size: Vector2, part: Rect2, tint := Color.WHITE, extra := Vector2.ZERO) -> void:
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_uv(part.position + part.size * corner)
		tool.set_uv2(extra)
		tool.set_color(tint)
		tool.set_normal(at.basis.z.normalized())
		tool.add_vertex(at * Vector3((corner.x - 0.5) * size.x, (0.5 - corner.y) * size.y, 0))


## Paint for glass that is lit from behind.
static func lit(picture: String) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = load(ART + picture + ".png")
	paint.vertex_color_use_as_albedo = true
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return paint


## Coins that were just paid go into the cup, if the player carries one.
static func catch_coins(from: Node, coins: int) -> void:
	var cup := Hands.carried(from) as CasinoSlotsCup
	if cup != null:
		cup.add(coins)
