class_name CathedralRoofHoist
extends Prop
## A chain hoist on a beam, with a numbered stone on its hook. Pulling one side of the hand chain
## lifts it and the other side lets it down. The origin is on the floor below the hook.

const BEAM := 3.12
const LOW := 0.0
const HIGH := 1.25

var up := 0.0

var _stone: Node3D
var _chain: MeshInstance3D
var _wheel: Node3D
var _hand: MeshInstance3D
var _goal := 0.0


func _ready() -> void:
	remember()
	var block := BowlingAssembly.new()
	block.box(Vector3(0.05, 0.16, 0.05), Vector3(0, BEAM - 0.03, 0), CathedralRoof.IRON)
	block.rounded(Vector3(0.2, 0.22, 0.13), 0.03, Vector3(0, BEAM - 0.2, 0), "#7d1d2a r0.5 m0.3")
	block.text("1 TON", 0.05, Vector3(0, BEAM - 0.2, 0.066), "#dccfae r0.8", "serif_bold")
	part(block.build(), Vector3.ZERO)
	_wheel = pivot(Vector3(0, BEAM - 0.2, -0.1))
	var wheel := BowlingAssembly.new()
	wheel.lathe([Vector2(0.06, -0.012), Vector2(0.13, -0.014), Vector2(0.118, 0.0), Vector2(0.13, 0.014), Vector2(0.06, 0.012)], Vector3.ZERO, CathedralRoof.IRON, Vector3(90, 0, 0), 18)
	for i: int in 3:
		wheel.box(Vector3(0.24, 0.018, 0.01), Vector3.ZERO, CathedralRoof.IRON, Vector3(0, 0, 60 * i))
	part(wheel.build(), Vector3.ZERO, _wheel)
	var links := CathedralRoof.rope_mesh(0.011, CathedralRoof.IRON)
	_chain = part(links, Vector3.ZERO)
	_hand = part(Shapes.tube(PackedVector3Array([Vector3(-0.125, 0, 0), Vector3(-0.125, -1.6, 0), Vector3(-0.07, -1.72, 0), Vector3(0.07, -1.72, 0), Vector3(0.125, -1.6, 0), Vector3(0.125, 0, 0)]), 0.007, Blocks.material(CathedralRoof.IRON), 6), Vector3(0, BEAM - 0.2, -0.1))
	_stone = pivot(Vector3.ZERO)
	var stone := BowlingAssembly.new()
	stone.rounded(Vector3(0.62, 0.4, 0.42), 0.015, Vector3(0, 0.2, 0), CathedralRoof.STONE)
	stone.text("7,316", 0.12, Vector3(0, 0.2, 0.2115), "#5a2620 r0.95", "serif_bold", Vector3(0, 0, 180)) # Upside down. It often is.
	stone.box(Vector3(0.05, 0.1, 0.02), Vector3(0, 0.43, 0), CathedralRoof.IRON)
	stone.tube([Vector3(-0.045, 0.47, 0), Vector3(0, 0.53, 0), Vector3(0.045, 0.47, 0), Vector3(0, 0.45, 0), Vector3(-0.045, 0.47, 0)], 0.01, CathedralRoof.IRON, 6)
	part(stone.build(), Vector3.ZERO, _stone)
	handle("Haul on the chain", Vector3(0.14, 1.2, 0.2), Vector3(-0.15, 1.75, -0.1), func(_player: Player) -> void: _pull(0.25))
	handle("Let the chain run back", Vector3(0.14, 1.2, 0.2), Vector3(0.15, 1.75, -0.1), func(_player: Player) -> void: _pull(-0.25))
	_place()


func capture() -> Variant:
	return _goal


func restore(state: Variant) -> void:
	_goal = clampf(float(state), LOW, HIGH)
	up = _goal
	_place()


func _pull(by: float) -> void:
	if (by > 0.0 and _goal >= HIGH) or (by < 0.0 and _goal <= LOW):
		sound("cathedral_roof_chain", Vector3(0, 1.6, 0), -16.0, 1.5)
		return
	_goal = clampf(_goal + by, LOW, HIGH)
	sound("cathedral_roof_chain", Vector3(0, BEAM - 0.3, 0), -7.0, 1.0 if by > 0.0 else 0.85)
	create_tween().tween_method(func(to: float) -> void:
		up = to
		_place(), up, _goal, 0.55).set_trans(Tween.TRANS_SINE)


func _place() -> void:
	_stone.position.y = up
	_wheel.rotation.z = up * 9.0
	CathedralRoof.stretch(_chain, Vector3(0, up + 0.5, 0), Vector3(0, BEAM - 0.3, 0))
