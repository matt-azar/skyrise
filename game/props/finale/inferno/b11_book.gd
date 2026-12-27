class_name B11Book
extends Prop
## The book that the two were reading. The wind turns a leaf of it to and fro. It opens at the
## day they read in it, and afterward it lies still.

const LINE := 127
const LIES := Vector3(0.005, 0, -0.258)

var is_read := false

var _leaf: Node3D
var _time := 0.0
var _over := 0.0


func prepare() -> void:
	FinalePoem.warm()


func _ready() -> void:
	var paper := FinaleFigures.stone(Color("#7f786c"), 0.8, 0.0, 0.05)
	paper.set_shader_parameter(&"seen", Vector2(0.3, 0.8))
	# The column under it broke off aslant, higher to one side, and the book lies as the stone does.
	var lying := pivot(Vector3.ZERO)
	lying.rotation = LIES
	part(B11Wind.thing("book"), Vector3.ZERO, lying).material_override = paper
	_leaf = pivot(Vector3(0, 0.055, 0), lying)
	part(B11Wind.thing("leaf"), Vector3.ZERO, _leaf).material_override = paper
	handle("Read", Vector3(0.75, 0.3, 0.6), Vector3(0, 0.1, 0), _read)
	remember()


func capture() -> Dictionary:
	return {"read": is_read}


func restore(state: Dictionary) -> void:
	is_read = state.get("read", false)


func _read(who: Player) -> void:
	is_read = true
	sound("page", Vector3(0, 0.1, 0), -4.0)
	FinalePoem.open(who, "inferno", 5, LINE)


func _process(delta: float) -> void:
	_time += delta
	# It rises, trembles, and falls over or back.
	var turn := 0.5 + 0.5 * sin(_time * 0.8 + 1.7 * sin(_time * 0.37))
	turn = smoothstep(0.15, 0.85, turn) + 0.03 * sin(_time * 17.0) * sin(_time * 0.8)
	_over = lerpf(_over, 0.0 if is_read else turn, 1.0 - exp(-3.0 * delta))
	_leaf.rotation.z = lerpf(0.06, PI - 0.06, _over)
