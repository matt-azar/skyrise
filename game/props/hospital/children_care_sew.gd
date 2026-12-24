class_name HospitalChildrenCareSew
extends HospitalChildrenCare
## The rabbit has split a seam. Nine stitches, left and right by turns, and one long pull.

const STITCHES := 9

var sewn := 0
var is_pulled := false

var _needle: Node3D
var _thread: MeshInstance3D
var _dot: MeshInstance3D
var _is_moving := false
var _time := 0.0


func begin() -> void:
	_needle = Node3D.new()
	add_child(_needle)
	var steel := part(Blocks.cylinder_mesh(Vector3(0.003, 0.075, 0.003), "#d5d8da r0.2 m0.9"), Vector3(0.022, 0.012, 0.028), _needle)
	steel.basis = Basis(Quaternion(Vector3.UP, Vector3(0.55, 0.3, 0.7).normalized()))
	_thread = bar(0.0011, "#22459c r0.9")
	_dot = part(Shapes.sphere(Vector3.ONE * 0.009, Blocks.material("#ffcf5a r0.4 g1.2"), 12))
	_place_dot()


func hint() -> String:
	return "Click or [E]  Pull it tight" if sewn >= STITCHES else "Click where the light is, or press [E]  Next stitch"


func aimed(from: Vector3, way: Vector3) -> void:
	var hit := touch(from, way)
	if not hit.is_empty() and not _is_moving:
		_hold_needle(hit.position)


func press(down: bool, by_hand: bool) -> void:
	if not down or is_pulled or _is_moving:
		return
	if sewn >= STITCHES:
		pull_tight()
	elif not by_hand or Vector2(aim.x - _spot(sewn).x, aim.y - _spot(sewn).y).length() < 0.045:
		put_stitch()
	else:
		sound(P + "puff", aim, -12.0, 1.3)
		say(["She laughs. That tickles.", "Not there. That is only rabbit."][randi() % 2])


func put_stitch() -> void:
	_is_moving = true
	var tween := create_tween()
	tween.tween_method(_hold_needle, _spot(sewn), _spot(sewn) - Vector3(signf(_spot(sewn).x) * 0.03, 0, -0.012), 0.16)
	sound(P + "thread", _spot(sewn), -6.0, 0.92 + sewn * 0.03)
	await tween.finished
	toy.stitch(sewn, 0.0)
	sewn += 1
	var plump := 1.0 - 0.5 * float(sewn) / STITCHES
	toy.parts["stuffing"].scale = Vector3(plump, 1.0, plump)
	_is_moving = false
	_place_dot()
	renew_hint()


func pull_tight() -> void:
	is_pulled = true
	_dot.hide()
	sound(P + "zip", _spot(4), -4.0)
	var tween := create_tween()
	tween.tween_method(_tighten, 0.0, 1.0, 0.8).set_trans(Tween.TRANS_BACK)
	await tween.finished
	_needle.hide()
	_thread.hide()
	sound(P + "snip", _spot(8), -6.0)
	finish(String(HospitalChildrenToy.about("rabbit").fits))


func tick(delta: float) -> void:
	_time += delta
	_dot.scale = Vector3.ONE * (1.0 + 0.25 * sin(_time * 6.0))


func _tighten(amount: float) -> void:
	for old: Node in toy._extras.get_children():
		old.free()
	for i: int in STITCHES:
		toy.stitch(i, amount)
	toy.parts["stuffing"].scale = Vector3.ONE * maxf(0.5 * (1.0 - amount), 0.001)


func _hold_needle(at: Vector3) -> void:
	_needle.position = at
	stretch(_thread, _spot(maxi(sewn - 1, 0)), at + Vector3(0.042, 0.025, 0.056))


func _spot(i: int) -> Vector3:
	var y := lerpf(HospitalChildrenToy.SEAM_FROM, HospitalChildrenToy.SEAM_TO, minf(i, STITCHES - 1) / 8.0)
	return Vector3(0.019 if i % 2 else -0.019, y, 0.08 + 0.019 * sin(clampf((0.17 - y) / 0.14, 0.0, 1.0) * PI * 0.62))


func _place_dot() -> void:
	_dot.visible = sewn < STITCHES
	_dot.position = _spot(sewn)
	_hold_needle(_spot(sewn) + Vector3(0, 0, 0.02))
