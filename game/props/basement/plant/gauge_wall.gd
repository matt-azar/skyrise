extends Prop
## A gauge for every floor that takes steam or water from here, and one for a
## floor that isn't there. It reads the steadiest of all.

const NAMES: Array[String] = ["LOBBY", "3 KITCHENS", "4 TANKS", "8 LANES", "12 ARCADE", "22 HOTEL", "26 OFFICES", "30 OFFICES", "58 GLASS",
	"80 PENTHOUSE", "B1 GARAGE", "B3 FREIGHT", "B6 VAULT", "B7 SUBWAY", "B8 WATER", "MAIN", "RETURN", "B10"]
const ODD := 17

var _dials: Array[PlantDial] = []
var _goals: Array[float] = []
var _works: PlantWorks


func _ready() -> void:
	_works = PlantWorks.of(self)
	var made := BowlingAssembly.new()
	made.box(Vector3(6.6, 2.5, 0.06), Vector3(0, 1.6, 0.03), "plant_marble")
	for y: float in [0.33, 2.87]:
		made.box(Vector3(6.8, 0.07, 0.12), Vector3(0, y, 0.05), PlantKit.BRASS)
	for x: float in [-3.35, 3.35]:
		made.box(Vector3(0.1, 2.6, 0.12), Vector3(x, 1.6, 0.05), PlantKit.GREEN)
	made.text("PRESSURE BY FLOOR", 0.16, Vector3(0, 2.7, 0.064), "#1a1814 r0.6", "deco")
	for i: int in NAMES.size():
		var at := Vector3((i % 6 - 2.5) * 1.04, 2.24 - i / 6 * 0.76, 0.06)
		_dials.append(PlantKit.dial(self, at, 0.25, "LB", [0, 40, 80, 120], Vector2(0.4, 0.7)))
		_goals.append(0.42 + 0.27 * fposmod(i * 0.377, 1.0))
		made.box(Vector3(0.62, 0.09, 0.012), at + Vector3(0, -0.36, 0.004), "#151716 r0.42" if i != ODD else "#6d4e23 r0.6 m0.5")
		made.text(NAMES[i], 0.052, at + Vector3(0, -0.36, 0.012), "#e8dcb4 r0.5" if i != ODD else "#17130d r0.8", "sign" if i != ODD else "hand")
	part(made.build(), Vector3.ZERO)
	handle("Tap the glass", Vector3(5.2, 2.2, 0.1), Vector3(-0.55, 1.6, 0.1), func(_player: Player) -> void:
		sound("plant_gauge_tap", Vector3(0, 1.6, 0.1), -4.0)
		for dial: PlantDial in _dials.slice(0, ODD):
			dial.show_value(dial.value + randf_range(-0.05, 0.05)))
	handle("Tap the glass", Vector3(0.7, 0.8, 0.14), Vector3(2.6, 0.7, 0.12), func(_player: Player) -> void:
		sound("plant_gauge_tap", Vector3(2.6, 0.7, 0.1), -4.0, 0.8)
		Captions.say(self, "Forty-one pounds. The needle doesn't even tremble."))


func _process(delta: float) -> void:
	if not PlantKit.is_near(self, 20.0):
		return
	for i: int in _dials.size():
		if i == ODD:
			_dials[i].show_value(41.0 / 120.0)
		else:
			_dials[i].follow(_goals[i] * lerpf(0.5, 1.2, _works.pressure), delta, 0.01)
