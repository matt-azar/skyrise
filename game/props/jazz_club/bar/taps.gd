extends "res://game/props/bowling/bar_taps.gd"
## Three beers on draft, or in a raid three things that only look like beer. The plates under the pulls turn over.

const BEER: Array[Dictionary] = [
	{"name": "Midnight Porter", "tint": "#26120b", "stops": 2.0, "taste": "Coffee, coal and a slow left hand."},
	{"name": "Lull Lager", "tint": "#dda12c", "stops": 0.32, "taste": "Cold and plain. It keeps time."},
	{"name": "Copper Ale", "tint": "#a8481c", "stops": 0.55, "taste": "Bread and pennies, in the best way."},
]
const SOFT: Array[Dictionary] = [
	{"name": "Root Beer", "tint": "#2e140a", "stops": 1.9, "taste": "It is only root beer. You look around anyway."},
	{"name": "Ginger Beer", "tint": "#e6cf94", "stops": 0.4, "taste": "Hot at the back. The ladies approve."},
	{"name": "Birch Beer", "tint": "#a04a2c", "stops": 0.5, "taste": "A walk in the woods, with bubbles."},
]

var _plates: Array[Label3D] = []


func _init() -> void:
	beers = BEER


func _ready() -> void:
	super()
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_pour_soft)
		_pour_soft(club.hiding)


func _pour_soft(soft: bool) -> void:
	if station_view.in_use():
		station_view.leave()
	beers = SOFT if soft else BEER
	station_view.prompt = "Pour a glass" if soft else "Pour a beer"
	for i: int in _plates.size():
		_plates[i].text = beers[i].name
		_plates[i].modulate = Color("7a2c20") if soft else Color("f0dcb8")
		(_plates[i].get_parent().get_child(0) as MeshInstance3D).visible = not soft
		(_plates[i].get_parent().get_child(1) as MeshInstance3D).visible = soft


## Black lacquer handles with copper bands, one stop taller than the last.
func _carve(lever: Node3D, beer: Dictionary) -> void:
	var tall := 0.17 + 0.015 * (1 - absi(_levers.size() - 1))
	lathe([Vector2(0, 0.045), Vector2(0.013, 0.046), Vector2(0.016, 0.055), Vector2(0.012, 0.07), Vector2(0.018, tall - 0.02), Vector2(0.02, tall), Vector2(0.014, tall + 0.014), Vector2(0, tall + 0.018)], Vector3.ZERO, "#0e0d10 r0.2", lever)
	for y: float in [0.052, tall - 0.026, tall - 0.012]:
		lathe([Vector2(0.0155, y - 0.003), Vector2(0.0212, y), Vector2(0.0155, y + 0.003)], Vector3.ZERO, "#c77a55 r0.3 m0.9", lever)
	BarMesh.merge(lever)
	var plate := pivot(Vector3(lever.position.x, 0.012, 0.166))
	plate.rotation.x = -0.75
	rounded(Vector3(0.136, 0.024, 0.004), 0.0015, Vector3.ZERO, "#14203f r0.4", plate)
	rounded(Vector3(0.136, 0.024, 0.004), 0.0015, Vector3.ZERO, "#f1e7cf r0.5", plate)
	_plates.append(words(beer.name, 0.0135, Vector3(0, 0, 0.0026), Color("f0dcb8"), "deco", plate))


func _hand_over(player: Player, title: String, taste: String) -> void:
	var glass := _glass
	LullBarDrinks.serve(player, {"glass": glass, "id": "beer" if beers == BEER else "soft", "name": title, "taste": taste,
			"tastes": {"bubbly": 0.6, "warm": 0.2, "bitter": 0.2, "cold": 1.0, "ounces": glass.total()}, "sips": 0})
