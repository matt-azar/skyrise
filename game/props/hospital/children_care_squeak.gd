class_name HospitalChildrenCareSqueak
extends HospitalChildrenCare
## The elephant's squeak has gone. A small stethoscope hears it, faintly, somewhere in him.

const SPOTS: Dictionary[String, Vector3] = {
	"In his trunk, halfway up. He had been saving it.": Vector3(0, 0.175, 0.155),
	"In his left foot. He has been standing on it all week.": Vector3(-0.088, 0.055, 0.18),
	"In his tummy, behind the biscuit.": Vector3(0.01, 0.075, 0.095),
	"In his right ear. No wonder nobody else could hear it.": Vector3(0.12, 0.26, 0.0),
	"In his left hand. He was holding it the whole time.": Vector3(-0.13, 0.075, 0.095)}
const NEAR := 0.055

var hidden_in := ""
var at := Vector3(0, 0.1, 0.1)
var way_out := Vector3.BACK

var _piece: Node3D
var _tubes: Array[MeshInstance3D] = []
var _wait := 0.5
var _pushed := 0.0
var _is_free := true


func begin() -> void:
	hidden_in = SPOTS.keys().pick_random()
	_piece = Node3D.new()
	add_child(_piece)
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.016, 0), Vector2(0.018, 0.003), Vector2(0.016, 0.009), Vector2(0.006, 0.013), Vector2(0.004, 0.024), Vector2(0, 0.024)]
	var bell := part(Shapes.lathe(PackedVector2Array(outline), Blocks.material("#c9cccc r0.22 m0.9")), Vector3.ZERO, _piece)
	bell.rotation.x = PI / 2.0
	for i: int in 6:
		_tubes.append(bar(0.0032, "#5a1a14 r0.5"))
	_hold()


func hint() -> String:
	return "Mouse or [W] [A] [S] [D]  Listen      Click or [E]  Press there"


func aimed(from: Vector3, way: Vector3) -> void:
	var hit := touch(from, way)
	if not hit.is_empty():
		at = hit.position
		way_out = hit.normal
		_hold()


func press(down: bool, _by_hand: bool) -> void:
	if down and _is_free:
		press_at(at)


## Presses the patient, who squeaks if it is the right place.
func press_at(where: Vector3) -> void:
	_is_free = false
	at = where
	var found := where.distance_to(SPOTS[hidden_in]) < NEAR
	var tween := create_tween()
	tween.tween_property(toy, "scale", Vector3(1.05, 0.94, 1.05), 0.1)
	tween.tween_callback(func() -> void:
		if found:
			sound(P + "squeak", where, 2.0)
		else:
			sound(P + "puff", where, -6.0, randf_range(0.9, 1.1)))
	tween.tween_property(toy, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	if found:
		for side: String in ["ear_l", "ear_r"]:
			var ear := toy.parts[side]
			var flap := create_tween()
			for turn: float in [0.7, -0.2, 0.5, 0.0]:
				flap.tween_property(ear, "rotation:y", turn * (-1.0 if side == "ear_l" else 1.0), 0.16)
	await tween.finished
	if found:
		_piece.hide()
		for tube: MeshInstance3D in _tubes:
			tube.hide()
		sound(P + "squeak", where, 0.0, 1.12)
		finish(hidden_in)
	else:
		say(["Only stuffing.", "Something rustles. Not that.", "Nothing. He says you are warm, though." if where.distance_to(SPOTS[hidden_in]) < 0.13 else "Nothing. He says you are cold."].pick_random())
		_is_free = true


func tick(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not _is_free:
		return
	var far := at.distance_to(SPOTS[hidden_in])
	_wait = lerpf(0.38, 1.5, clampf(far / 0.3, 0.0, 1.0))
	sound(P + "squeak_far", at, lerpf(0.0, -26.0, clampf(far / 0.26, 0.0, 1.0)), lerpf(1.1, 0.85, clampf(far / 0.3, 0.0, 1.0)))


func _hold() -> void:
	_piece.transform = Transform3D(Basis(Quaternion(Vector3.BACK, way_out)), at)
	var from := at + way_out * 0.024
	var to := Vector3(0.3, 0.2, 0.55) # Off to the listener's ears.
	var last := from
	for i: int in _tubes.size():
		var t := float(i + 1) / _tubes.size()
		var next := from.lerp(to, t) + Vector3(0, -0.1 * sin(t * PI), 0) + way_out * 0.05 * sin(t * PI)
		stretch(_tubes[i], last, next)
		last = next
