extends Prop
## A penny press. Choose a design, wind the crank, and take the penny.

const TURNS := 3.0
const DESIGNS: Array[Array] = [
	["Triceratops", "I met the old one"], ["Ammonite", "Round and round since the Devonian"],
	["Moth", "Always the last light on"], ["Tower", "Levels 6 and 7. Going up"],
]

var design := 0

var _crank: Node3D
var _wheels: Array[Node3D] = []
var _pointer: Node3D
var _wound := 0.0
var _clicks := 0
var _station: PropStation
var _tray: Held
var _take: Interactable


func _ready() -> void:
	remember()
	_crank = pivot(Vector3(0.36, 1.0, 0.06))
	cylinder(0.03, 0.07, Vector3(-0.02, 0, 0), "museum_brass", _crank).rotation.z = PI / 2.0
	for spoke: int in 6:
		var way := Vector3(0, sin(TAU * spoke / 6.0), cos(TAU * spoke / 6.0))
		tube([Vector3.ZERO, way * 0.2], 0.009, "museum_brass", _crank)
	var ring: Array[Vector3] = []
	for i: int in 25:
		ring.append(Vector3(0, sin(TAU * i / 24.0), cos(TAU * i / 24.0)) * 0.21)
	tube(ring, 0.014, "#5a1a18 r0.35", _crank)
	cylinder(0.017, 0.1, Vector3(0.06, 0.19, 0), "museum_walnut", _crank).rotation.z = PI / 2.0
	for i: int in 2:
		var wheel := pivot(Vector3(0, 1.0 + (0.075 if i == 1 else -0.075), 0.02))
		var steel := cylinder(0.072, 0.3, Vector3.ZERO, "#8d8f90 r0.25 m0.9", wheel)
		steel.rotation.z = PI / 2.0
		for tooth: int in 14:
			var way := Vector3(0, sin(TAU * tooth / 14.0), cos(TAU * tooth / 14.0))
			box(Vector3(0.03, 0.02, 0.02), Vector3(0.17, 0, 0) + way * 0.074, "museum_brass", wheel).rotation.x = -TAU * tooth / 14.0
		_wheels.append(wheel)
	for i: int in DESIGNS.size():
		words(String(DESIGNS[i][0]), 0.021, Vector3(-0.195 + i * 0.13, 1.318, 0.177), Color("2a1c12"), "serif_bold")
	words("SOUVENIR PENNIES", 0.06, Vector3(0, 1.46, 0.125), Color("e6dcc0"), "deco")
	_pointer = pivot(Vector3(0, 1.272, 0.178))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.012, 0), Vector2(0.012, 0), Vector2(0, 0.022)]), 0.004, Blocks.material("#8c2a22")), Vector3.ZERO, _pointer)
	_station = station("Press a penny", "[A] [D]  Choose a design      Hold [E]  Wind", Vector3(0.62, 0.6, 0.3), Vector3(0, 1.12, 0.1), Vector3(0.05, 1.42, 0.85), Vector3(0.03, 1.12, 0))
	_station.pressed.connect(_on_pressed)
	_take = handle("Take penny", Vector3(0.24, 0.14, 0.16), Vector3(0, 0.72, 0.24), _take_penny)
	_take.enabled = false
	_point()


func capture() -> Variant:
	return design


func restore(state: Variant) -> void:
	design = clampi(int(state), 0, DESIGNS.size() - 1)
	_point()


func _process(delta: float) -> void:
	if _tray == null and _station.is_held():
		wind(delta * 0.75)


## Winds the crank by part of a turn.
func wind(turns: float) -> void:
	if _tray != null:
		return
	_wound += turns
	_crank.rotation.x += turns * TAU
	_wheels[0].rotation.x -= turns * TAU / 2.0
	_wheels[1].rotation.x += turns * TAU / 2.0
	var clicks := floori(_wound * 5.0)
	if clicks > _clicks:
		sound("museum_press_click", Vector3(0.2, 1.0, 0), -10.0, randf_range(0.92, 1.05))
	_clicks = clicks
	if _wound < TURNS:
		return
	_wound = 0.0
	_clicks = 0
	_tray = MuseumCoin.pressed(DESIGNS[design][0], DESIGNS[design][1])
	add_child(_tray)
	_tray.position = Vector3(0, 0.672, 0.24)
	Blocks.light_from_probes(_tray)
	sound("museum_coin_drop", Vector3(0, 0.7, 0.2), -6.0, 0.9)
	_take.enabled = true
	fact("museum/penny_press")
	_station.leave()


func _take_penny(player: Player) -> void:
	var penny := _tray
	_tray = null
	_take.enabled = false
	Hands.of(player).take(penny)


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0 and _wound < 0.05:
		design = posmod(design + step, DESIGNS.size())
		sound("click", Vector3(0, 1.3, 0.1), -12.0)
		_point()


func _point() -> void:
	_pointer.position.x = -0.195 + design * 0.13
