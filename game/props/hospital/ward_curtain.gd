extends Prop
## Curtains on a rail round a bed, drawn by hand. The origin is the bed's.

const RAIL := 2.35
const FROM := 0.42
const HEAD := -1.02 ## Where the rail starts, near the wall.
const FOOT := 1.32
const SECONDS := 1.7
const STEEL := "#b9bcbc r0.28 m0.85"

@export var left := -0.66
@export var right := 0.66
## Leaves one side out, where a wall is: "left", "right" or "".
@export var without := ""

var is_drawn := false

var _runs: Array[Node3D] = []
var _bundles: Array[Node3D] = [] ## The same cloth, pushed back to the wall.
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	var rails: Array = []
	var way: Array[Vector3] = []
	if without != "left":
		way.append_array([Vector3(left, RAIL, HEAD), Vector3(left, RAIL, FOOT - 0.15), Vector3(left + 0.05, RAIL, FOOT - 0.04), Vector3(left + 0.15, RAIL, FOOT)] as Array[Vector3])
		_run(Vector3(left, 0, HEAD), -PI / 2.0, FOOT - HEAD - 0.12)
	else:
		way.append(Vector3(left - 0.1, RAIL, FOOT))
	if without != "right":
		way.append_array([Vector3(right - 0.15, RAIL, FOOT), Vector3(right - 0.05, RAIL, FOOT - 0.04), Vector3(right, RAIL, FOOT - 0.15), Vector3(right, RAIL, HEAD)] as Array[Vector3])
		_run(Vector3(right, 0, HEAD), -PI / 2.0, FOOT - HEAD - 0.12)
	else:
		way.append(Vector3(right + 0.1, RAIL, FOOT))
	var from_left := without != "left"
	_run(Vector3(left + 0.12 if from_left else right - 0.12, 0, FOOT), 0.0 if from_left else PI, right - left - 0.2)
	for corner: Vector3 in [Vector3(left if from_left else right, RAIL, FOOT - 0.2), Vector3(right if without != "right" else left, RAIL, FOOT - 0.2 if without.is_empty() else FOOT)]:
		rails.append(HotelParts.cylinder(0.014, 3.5 - RAIL, corner.x, RAIL, corner.z, STEEL))
	tube(way, 0.013, STEEL)
	part(HotelParts.merge(rails), Vector3.ZERO)
	_handle = handle("", Vector3(0.2, 1.7, 0.4), Vector3(left if from_left else right, 1.25, HEAD + 0.2), func(_player: Player) -> void: draw(not is_drawn))
	Blocks.light_from_probes(self)
	_pose(0.0)
	_show()


## A length of cloth from `at`, along +X before it is turned.
func _run(at: Vector3, turn: float, long: float) -> void:
	var hung := pivot(at)
	hung.rotation.y = turn
	part(HospitalWardCloth.hanging(long, RAIL - FROM - 0.02), Vector3(0, RAIL - 0.02, 0), hung)
	_runs.append(hung)
	if at.z < 0.0:
		var bundle := part(HospitalWardCloth.gathered(RAIL - FROM), at + Vector3(0, RAIL - 0.02, 0.12))
		bundle.rotation.y = PI / 2.0
		_bundles.append(bundle)


func capture() -> Variant:
	return is_drawn


func restore(state: Variant) -> void:
	is_drawn = bool(state)
	_pose(1.0 if is_drawn else 0.0)
	_show()


func draw(now: bool) -> void:
	if now == is_drawn:
		return
	is_drawn = now
	sound("hotel_curtain", Vector3(0, 2.2, 0.5), -10.0, randf_range(1.05, 1.15))
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_pose, 0.0 if now else 1.0, 1.0 if now else 0.0, SECONDS).set_trans(Tween.TRANS_SINE)
	_show()


func _pose(amount: float) -> void:
	# The run across the foot goes round the corner first.
	for hung: Node3D in _runs:
		var side := hung.position.z < 0.0
		var share := clampf(amount * 1.6, 0.0, 1.0) if side else clampf(amount * 1.6 - 0.6, 0.0, 1.0)
		hung.scale.x = maxf(0.05, share)
		hung.visible = share > 0.06
	for bundle: Node3D in _bundles:
		bundle.visible = amount <= 0.05


func _show() -> void:
	_handle.prompt = "Open the curtains" if is_drawn else "Draw the curtains"
