class_name TrickClapper
extends Prop
## A clapperboard on a crate. Every clap is another take, and it counts them.
##
## The crate comes from the prop's boxes. The slate faces +Z.

const FOOT := Vector3(0, 0.46, 0.05)
const WIDE := 0.34
const TALL := 0.23

var take := 1

var _slate: Node3D
var _stick: Node3D
var _number: Label3D
var _tween: Tween


func _ready() -> void:
	remember()
	_slate = pivot(FOOT)
	_slate.rotation.x = -0.26
	var board := TrickModel.new()
	board.rounded(Vector3(WIDE, TALL, 0.014), 0.004, Vector3(0, TALL / 2.0, 0), "#7b5a3a")
	board.box(Vector3(WIDE - 0.022, TALL - 0.022, 0.0155), Vector3(0, TALL / 2.0, 0), "#1f2422")
	for y: float in [0.077, 0.142]:
		board.box(Vector3(WIDE - 0.03, 0.0018, 0.016), Vector3(0, y, 0), "#a7aba2")
	board.box(Vector3(0.0018, 0.064, 0.016), Vector3(0.0, 0.044, 0), "#a7aba2")
	_stripes(board, TALL + 0.017)
	board.rod(0.024, 0.024, Vector3(-WIDE / 2.0 + 0.014, TALL + 0.034, 0), "#b78a48", Vector3(PI / 2.0, 0, 0), TrickModel.METAL)
	board.bar(Vector3(0, 0.17, -0.01), Vector3(0, 0.03, -0.09), 0.012, "#7b5a3a")
	board.put(_slate)
	_stick = pivot(Vector3(-WIDE / 2.0 + 0.014, TALL + 0.034, 0), _slate)
	var stick := TrickModel.new()
	_stripes(stick, 0.017, WIDE / 2.0 - 0.014)
	stick.put(_stick)
	_stick.rotation.z = 0.42
	const CHALK := Color(0.86, 0.87, 0.82)
	words("HALCYON  TRICK  DEPT.", 0.019, Vector3(0, 0.187, 0.009), CHALK, "deco", _slate)
	words("Mr. Buttons Goes to Town", 0.025, Vector3(0, 0.109, 0.009), CHALK, "hand", _slate)
	words("TAKE", 0.012, Vector3(0.045, 0.062, 0.009), CHALK, "deco", _slate)
	words("SCENE", 0.012, Vector3(-0.12, 0.062, 0.009), CHALK, "deco", _slate)
	words("1", 0.046, Vector3(-0.07, 0.036, 0.009), CHALK, "hand", _slate)
	_number = words("1", 0.046, Vector3(0.09, 0.036, 0.009), CHALK, "hand", _slate)
	handle("Clap", Vector3(0.44, 0.46, 0.3), FOOT + Vector3(0.02, 0.16, -0.02), func(_by: Player) -> void: clap())
	Blocks.light_from_probes(self)


func capture() -> int:
	return take


func restore(state: float) -> void:
	take = maxi(int(state), 1)
	_number.text = str(take)


func clap() -> void:
	if _tween != null and _tween.is_running():
		return
	_tween = create_tween()
	_tween.tween_property(_stick, "rotation:z", 0.75, 0.14).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_stick, "rotation:z", 0.0, 0.07).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: sound("foley_slapstick", FOOT + Vector3.UP * TALL, -5.0, 1.25))
	_tween.tween_interval(0.5)
	_tween.tween_callback(func() -> void:
		take = take % 99 + 1
		_number.text = str(take))
	_tween.tween_property(_stick, "rotation:z", 0.42, 0.5).set_trans(Tween.TRANS_SINE)


func _stripes(model: TrickModel, y: float, shift := 0.0) -> void:
	model.box(Vector3(WIDE, 0.032, 0.016), Vector3(shift, y, 0), "#e6dcc0")
	for i: int in 5:
		var x := shift - WIDE / 2.0 + 0.04 + i * 0.066
		var leaning: Array[Vector2] = [Vector2(-0.024, -0.0161), Vector2(0.006, -0.0161), Vector2(0.024, 0.0161), Vector2(-0.006, 0.0161)]
		model.add(Shapes.prism(PackedVector2Array(leaning), 0.0172, null), Transform3D(Basis.IDENTITY, Vector3(x, y, 0)), "#1c1a18")
