class_name CathedralTranseptCandles
extends Prop
## Candles that can be put out and lit again. The floor's baked light does not follow them.

## [x, height, z, how tall] of each, in meters.
@export var candles: Array = [[0.0, 1.0, 0.0, 0.2]]
@export var burning := true

var _flames: MultiMesh
var _use: Interactable


func _ready() -> void:
	remember()
	var stick := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.05, 0.012), Vector2(0.018, 0.03), Vector2(0.012, 0.06), Vector2(0.02, 0.085), Vector2(0.011, 0.11), Vector2(0.012, 0.17), Vector2(0.034, 0.185), Vector2(0.034, 0.192), Vector2(0, 0.192)]), Blocks.material("cathedral_transept_brass"), 14)
	var wax := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0125, 0), Vector2(0.0115, 0.97), Vector2(0.008, 1.0), Vector2(0, 0.985)]), Blocks.material(CathedralTransept.WAX), 10)
	var sticks := CathedralTransept.many(stick, candles.size(), self)
	var waxes := CathedralTransept.many(wax, candles.size(), self)
	_flames = CathedralTransept.many(Shapes.sphere(Vector3(0.015, 0.045, 0.015), Blocks.material(CathedralTransept.FLAME), 10), candles.size(), self)
	var low := Vector3.INF
	var high := -Vector3.INF
	for i: int in candles.size():
		var at := Vector3(candles[i][0], candles[i][1], candles[i][2])
		sticks.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		waxes.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, float(candles[i][3]), 1)), at + Vector3.UP * 0.19))
		low = low.min(at)
		high = high.max(at + Vector3.UP * 0.4)
		_use = handle("", Vector3(0.14, 0.44, 0.14), at + Vector3.UP * 0.22, func(_player: Player) -> void: set_burning(not burning))
		_use.add_to_group(&"transept_wicks")
	_show()


func set_burning(now: bool) -> void:
	burning = now
	var at := Vector3(candles[0][0], candles[0][1], candles[0][2])
	sound("cathedral_transept_match" if burning else "cathedral_transept_puff", at, -8.0)
	_show()


func _show() -> void:
	for i: int in candles.size():
		_flames.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(candles[i][0], float(candles[i][1]) + 0.19 + float(candles[i][3]) + 0.026, candles[i][2])) if burning else CathedralTransept.gone())
	for node: Node in get_children():
		if node.is_in_group(&"transept_wicks"):
			(node as Interactable).prompt = "Put out the candles" if burning else "Light the candles"


func capture() -> Dictionary:
	return {"burning": burning}


func restore(state: Dictionary) -> void:
	burning = bool(state.get("burning", burning))
	_show()
