class_name HauntedLanternRack
extends HauntedProp
## A row of storm lanterns on hooks. Turn each one up or down. The middle one
## is a real light.

const COUNT := 5
const GAP := 0.3

var lit: Array[bool] = [false, true, true, false, false]

var _flames: Array[HauntedFlame] = []
var _uses: Array[Interactable] = []
var _swing: Array[Node3D] = []


func _ready() -> void:
	remember()
	for i: int in COUNT:
		var hang := pivot(Vector3((i - 2) * GAP, 0, 0.13))
		var paint: String = ["#5a1c18 r0.5 m0.3", "haunted_iron", "#28382c r0.5 m0.3"][i % 3]
		part(_frame(paint), Vector3.ZERO, hang)
		lathe([Vector2(0.03, 0), Vector2(0.046, 0.03), Vector2(0.046, 0.075), Vector2(0.03, 0.11)], Vector3(0, -0.225, 0), "#e8dcc0 r0.05 a0.2", hang)
		_flames.append(HauntedFlame.add_to(hang, Vector3(0, -0.215, 0), 1.5, 0.75 if i == 2 else 0.0, 5.0))
		_uses.append(handle("", Vector3(0.18, 0.4, 0.2), Vector3(0, -0.17, 0), _turn.bind(i), hang))
		_swing.append(hang)
	_show()


static func _frame(paint: String) -> ArrayMesh:
	var made := ArrayMesh.new()
	var iron := Blocks.material(paint)
	var pieces: Array[Mesh] = [
		HauntedShapes.lathe(PackedVector2Array([Vector2(0, -0.31), Vector2(0.062, -0.31), Vector2(0.068, -0.3), Vector2(0.066, -0.262), Vector2(0.04, -0.245), Vector2(0.034, -0.226), Vector2(0, -0.226)]), iron, 16),
		HauntedShapes.lathe(PackedVector2Array([Vector2(0.034, -0.115), Vector2(0.05, -0.108), Vector2(0.036, -0.085), Vector2(0.026, -0.06), Vector2(0.034, -0.05), Vector2(0, -0.035)]), iron, 16),
	]
	for side: float in [-1.0, 1.0]:
		pieces.append(HauntedShapes.tube(PackedVector3Array([Vector3(side * 0.06, -0.28, 0), Vector3(side * 0.073, -0.2, 0), Vector3(side * 0.066, -0.11, 0), Vector3(side * 0.03, -0.072, 0)]), 0.005, iron, 6))
		pieces.append(HauntedShapes.tube(PackedVector3Array([Vector3(side * 0.07, -0.13, 0), Vector3(side * 0.074, -0.05, 0), Vector3(side * 0.04, 0.0, 0), Vector3(0, 0.012, 0)]), 0.0025, iron, 5))
	for piece: Mesh in pieces:
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, piece.surface_get_arrays(0))
		made.surface_set_material(made.get_surface_count() - 1, iron)
	return made


func _turn(_by: Player, i: int) -> void:
	lit[i] = not lit[i]
	sound("haunted_gas_on" if lit[i] else "haunted_gas_off", _swing[i].position, -14.0, 1.3)
	var sway := create_tween()
	for amount: float in [0.12, -0.08, 0.05, 0.0]:
		sway.tween_property(_swing[i], ^"rotation:z", amount, 0.35).set_trans(Tween.TRANS_SINE)
	_show()


func _show() -> void:
	for i: int in COUNT:
		_flames[i].lit = lit[i]
		_uses[i].prompt = "Turn down the lantern" if lit[i] else "Light the lantern"


func capture() -> Variant:
	return Array(lit)


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), COUNT):
		lit[i] = bool((state as Array)[i])
	_show()
