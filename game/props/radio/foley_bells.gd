extends RadioFoley
## A bell tree for good ideas, and a ship's bell for fog.

const BELLS := 14
const BRASS := "#c19a4c r0.25 m0.95"

var _cups: Array[Node3D] = []
var _ship: Node3D


func effects() -> PackedStringArray:
	return ["bells:run", "bells:strike"]


func _ready() -> void:
	for i: int in BELLS:
		var size := lerpf(0.105, 0.035, float(i) / (BELLS - 1))
		var cup := pivot(Vector3(-0.16, 0.92 + i * 0.056, 0))
		var outline: Array[Vector2] = [Vector2(size, 0), Vector2(size * 0.985, size * 0.18), Vector2(size * 0.8, size * 0.45), Vector2(size * 0.4, size * 0.62), Vector2(0.006, size * 0.66)]
		var inside: Array[Vector2] = [Vector2(0.006, size * 0.6), Vector2(size * 0.38, size * 0.56), Vector2(size * 0.76, size * 0.4), Vector2(size * 0.94, size * 0.16), Vector2(size, 0)]
		lathe(outline, Vector3.ZERO, BRASS, cup)
		lathe(inside, Vector3.ZERO, "#8a6a30 r0.4 m0.9", cup)
		fuse(cup)
		_cups.append(cup)
	_ship = pivot(Vector3(0.2, 1.5, 0))
	var bell: Array[Vector2] = [Vector2(0.105, -0.2), Vector2(0.112, -0.196), Vector2(0.096, -0.165), Vector2(0.078, -0.1), Vector2(0.068, -0.05), Vector2(0.045, -0.026), Vector2(0.012, -0.02), Vector2(0.012, 0.0), Vector2(0, 0.0)]
	var hollow: Array[Vector2] = [Vector2(0, -0.045), Vector2(0.05, -0.05), Vector2(0.07, -0.12), Vector2(0.105, -0.2)]
	lathe(bell, Vector3.ZERO, BRASS, _ship)
	lathe(hollow, Vector3.ZERO, "#6f5526 r0.5 m0.9", _ship)
	cylinder(0.004, 0.14, Vector3(0, -0.13, 0), "steel", _ship)
	ball(0.016, Vector3(0, -0.2, 0), "metal_dark", _ship)
	tube([Vector3(0, -0.21, 0), Vector3(0.004, -0.27, 0), Vector3(-0.004, -0.33, 0), Vector3(0, -0.38, 0)], 0.007, "#d8c8a0 r1", _ship)
	ball(0.014, Vector3(0, -0.385, 0), "#d8c8a0 r1", _ship)
	fuse(_ship)
	words("CONSTANCE", 0.024, Vector3(0, -0.125, 0.088), Color("4a3614"), "serif_bold", _ship)
	handle("Run the bell tree", Vector3(0.28, 0.95, 0.28), Vector3(-0.16, 1.3, 0), func(_player: Player) -> void: try_out("bells:run"))
	handle("Ring the ship's bell", Vector3(0.28, 0.5, 0.28), Vector3(0.2, 1.3, 0), func(_player: Player) -> void: try_out("bells:strike"))
	add_card(Vector3(-0.02, 1.775, 0.0))


func perform(effect: String) -> void:
	super(effect)
	if effect == "bells:strike":
		sound("radio_ship_bell", _ship.position, 1.0)
		_swing(_ship, 0.0, 0.34, 0.24)
		return
	sound("radio_bell_tree", Vector3(-0.16, 1.3, 0), 0.0, randf_range(0.98, 1.03))
	for i: int in BELLS:
		_swing(_cups[i], i * 0.09, 0.2, 0.09)


func _swing(bell: Node3D, at: float, size: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(at + 0.001)
	for i: int in 6:
		tween.tween_property(bell, "rotation:z", size * (-1.0 if i % 2 else 1.0) / (1.0 + i), seconds).set_trans(Tween.TRANS_SINE)
	tween.tween_property(bell, "rotation:z", 0.0, seconds).set_trans(Tween.TRANS_SINE)
