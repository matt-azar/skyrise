class_name HauntedJewelCase
extends HauntedProp
## Mourning jewelry on velvet, under glass. The player's side is +Z.

const TRAY := 0.86
const SPACING := 0.135

var item := 0

var _station: PropStation
var _tween: Tween


func _ready() -> void:
	_station = station("Look in the case", "[A] [D]  Next piece      [Esc]  Leave", Vector3(0.96, 0.16, 0.5), Vector3(0, 0.92, 0), _eye(0), Vector3(_x(0), TRAY, 0))
	_station.field_of_view = 42.0
	_station.began.connect(_tell)
	_station.pressed.connect(_on_pressed)
	_build()
	Blocks.light_from_probes(self)


func _x(which: int) -> float:
	return (which - 2.5) * SPACING


func _eye(which: int) -> Vector3:
	return Vector3(_x(which), TRAY + 0.3, 0.15)


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right") or event.is_action_pressed(&"fire")) - int(event.is_action_pressed(&"left"))
	if step == 0:
		return
	item = posmod(item + step, 6)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_station.view, ^"position", _eye(item) - _station.position, 0.4)
	_tell()


func _tell() -> void:
	_station.view.position = _eye(item) - _station.position if _tween == null else _station.view.position
	Captions.say(self, String(HauntedParlorArt.words().jewels[item]), 6.0)


func _build() -> void:
	const GOLD := "#b98a3a r0.25 m1"
	const JET := "#0b0a0c r0.12"
	const HAIR := "#5a3a1e r0.5"
	# A brooch with plaited hair.
	var at := Vector3(_x(0), TRAY, 0)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.028, 0.005), Vector2(0.022, 0.008), Vector2(0.021, 0.004), Vector2(0, 0.004)]), Blocks.material(GOLD), 28, Vector2(1.0, 0.78)), at)
	for i: int in 7:
		var x := (i - 3) * 0.0055
		tube([at + Vector3(x - 0.004, 0.0055, -0.011), at + Vector3(x + 0.004, 0.0075, 0), at + Vector3(x - 0.004, 0.0055, 0.011)], 0.0016, HAIR)
	for i: int in 16:
		ball(0.0026, at + Vector3(cos(TAU * i / 16.0) * 0.029, 0.004, sin(TAU * i / 16.0) * 0.0228), "#e8e0d4 r0.25")
	# Jet beads in two loops.
	at = Vector3(_x(1), TRAY, 0)
	for ring: Array in [[0.045, 30], [0.031, 22]]:
		for i: int in int(ring[1]):
			var a := TAU * i / float(ring[1])
			ball(0.0038 if i % 5 else 0.0052, at + Vector3(cos(a) * float(ring[0]), 0.004, sin(a) * float(ring[0]) * 1.25), JET)
	# A ring, standing in the velvet.
	at = Vector3(_x(2), TRAY, 0)
	var band: Array[Vector3] = []
	for i: int in 21:
		band.append(at + Vector3(cos(TAU * i / 20.0) * 0.01, 0.007 + sin(TAU * i / 20.0) * 0.01, 0))
	tube(band, 0.0014, GOLD)
	rounded(Vector3(0.008, 0.004, 0.007), 0.0015, at + Vector3(0, 0.0185, 0), JET)
	# An open locket.
	at = Vector3(_x(3), TRAY, 0)
	for side: float in [-1.0, 1.0]:
		var half := at + Vector3(side * 0.0185, 0, 0)
		part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.017, 0), Vector2(0.018, 0.004), Vector2(0.015, 0.004), Vector2(0.0145, 0.002), Vector2(0, 0.002)]), Blocks.material(GOLD), 24, Vector2(1.0, 1.25)), half)
		cylinder(0.0142, 0.0006, half + Vector3(0, 0.0026, 0), "#cbbb98 r0.7")
		part(HauntedShapes.sphere(Vector3(0.009, 0.0012, 0.0115), Blocks.material("#7a5a40 r0.8"), 12), half + Vector3(side * -0.001, 0.003, -0.003))
		part(HauntedShapes.sphere(Vector3(0.018, 0.0012, 0.011), Blocks.material("#2a2028 r0.8"), 12), half + Vector3(0, 0.003, 0.0085))
	var chain: Array[Vector3] = []
	for i: int in 24:
		chain.append(at + Vector3(sin(i * 0.9) * 0.006 + (i - 12) * 0.002, 0.002, -0.028 - 0.022 * sin(PI * i / 23.0)))
	tube(chain, 0.0011, GOLD)
	# A bracelet of hair.
	at = Vector3(_x(4), TRAY, 0)
	for strand: int in 3:
		var loop_path: Array[Vector3] = []
		for i: int in 49:
			var a := TAU * i / 48.0
			var out := 0.032 + 0.003 * sin(a * 12.0 + strand * TAU / 3.0)
			loop_path.append(at + Vector3(cos(a) * out, 0.005 + 0.0025 * cos(a * 12.0 + strand * TAU / 3.0), sin(a) * out))
		tube(loop_path, 0.0027, HAIR)
	rounded(Vector3(0.018, 0.012, 0.012), 0.003, at + Vector3(0, 0.006, 0.032), GOLD)
	# A tear bottle.
	at = Vector3(_x(5), TRAY + 0.011, 0)
	var bottle := pivot(at)
	bottle.rotation = Vector3(PI / 2.0, 0.4, 0)
	lathe([Vector2(0, -0.03), Vector2(0.006, -0.03), Vector2(0.011, -0.014), Vector2(0.008, 0.012), Vector2(0.004, 0.02), Vector2(0.006, 0.026)], Vector3.ZERO, "#b8d4dc r0.05 a0.35", bottle)
	lathe([Vector2(0, -0.028), Vector2(0.005, -0.028), Vector2(0.0095, -0.014), Vector2(0.009, 0)], Vector3.ZERO, "#cfe6ee r0.05 a0.5", bottle)
	ball(0.006, Vector3(0, 0.029, 0), GOLD, bottle)
