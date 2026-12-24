class_name HospitalChildrenCareGlue
extends HospitalChildrenCare
## The owl's wing came off. Three dabs of glue, and then somebody has to hold it.

const DABS: Array[Vector3] = [Vector3(0.082, 0.185, 0.035), Vector3(0.094, 0.15, 0.03), Vector3(0.096, 0.11, 0.024)]
const HOLD_SECONDS := 5.0

var dabs := 0
var held := 0.0

var _is_held := false
var _wing := 1.0 # 1 is on the table.
var _brush: Node3D
var _dot: MeshInstance3D
var _count := 0
var _time := 0.0


func begin() -> void:
	toy.rotation.y = -0.6
	var pot: Array[Vector2] = [Vector2(0, 0), Vector2(0.028, 0), Vector2(0.03, 0.004), Vector2(0.03, 0.034), Vector2(0.024, 0.042), Vector2(0.024, 0.05), Vector2(0.02, 0.05), Vector2(0.02, 0.036), Vector2(0, 0.036)]
	part(Shapes.lathe(PackedVector2Array(pot), Blocks.material("#7a3a14 r0.15")), Vector3(0.24, 0, 0.1))
	var label := table.words("GLUE", 0.014, Vector3(0.24, 0.02, 0.1305), Color("f3e8cc"), "sign", self)
	label.visibility_range_end = 4.0
	_brush = Node3D.new()
	add_child(_brush)
	part(Blocks.cylinder_mesh(Vector3(0.007, 0.12, 0.007), "#c8924e r0.5"), Vector3(0, 0.085, 0), _brush)
	part(Blocks.cylinder_mesh(Vector3(0.01, 0.026, 0.01), "#e8dfc4 r0.9"), Vector3(0, 0.013, 0), _brush)
	_dot = part(Shapes.sphere(Vector3.ONE * 0.011, Blocks.material("#ffcf5a r0.4 g1.2"), 12))
	_place(DABS[0] + Vector3(0, 0, 0.05))
	_show_dot()


func hint() -> String:
	return "Click where the light is, or press [E]  Dab on glue" if dabs < DABS.size() else "Hold the button or [E]  Hold the wing on"


func aimed(from: Vector3, way: Vector3) -> void:
	var hit := touch(from, way)
	_place(hit.position if not hit.is_empty() else aim)


func press(down: bool, by_hand: bool) -> void:
	_is_held = down
	if not down or dabs >= DABS.size():
		return
	var there := toy.transform * DABS[dabs]
	if not by_hand or Vector2(aim.x - there.x, aim.y - there.y).length() < 0.06:
		dab()
	else:
		say("Not there. He uses that part.")


func dab() -> void:
	var there := toy.transform * DABS[dabs]
	_place(there)
	var blob := part(Shapes.sphere(Vector3(0.02, 0.026, 0.02), Blocks.material("#f6eed8 r0.12"), 10), there)
	blob.name = "Dab"
	sound(P + "dab", there, -8.0, 0.9 + dabs * 0.1)
	dabs += 1
	_is_held = false
	_show_dot()
	if dabs == DABS.size():
		_brush.hide()
	renew_hint()


func tick(delta: float) -> void:
	_time += delta
	_dot.scale = Vector3.ONE * (1.0 + 0.25 * sin(_time * 6.0))
	if dabs < DABS.size() or is_done:
		return
	if _is_held:
		_wing = move_toward(_wing, 0.0, delta * 2.6)
		if _wing <= 0.0:
			held += delta
			if int(held) + 1 > _count and _count < 5:
				_count = int(held) + 1
				sound(P + "tock", Vector3(0, 0.2, 0), -10.0, 0.9 + _count * 0.05)
				say(["One.", "Two.", "Three. He is counting too.", "Four.", "Five."][_count - 1])
	elif _wing < 1.0:
		if _wing <= 0.0:
			say("It slides. So does he. Once more, and hold on.")
			held = 0.0
			_count = 0
			sound(P + "puff", Vector3.ZERO, -8.0)
		_wing = move_toward(_wing, 1.0, delta * 1.6)
	toy.drop_wing(smoothstep(0.0, 1.0, _wing))
	if held >= HOLD_SECONDS:
		_harden()


func _harden() -> void:
	is_done = true
	for blob: Node in find_children("Dab*", "", false, false):
		blob.queue_free()
	sound(P + "hoot", Vector3(0, 0.25, 0.05), -2.0)
	var flap := create_tween()
	for turn: float in [0.9, 0.0, 0.9, 0.0]:
		flap.tween_property(toy.parts["wing_r"], "rotation:z", turn, 0.16)
		flap.parallel().tween_property(toy.parts["wing_l"], "rotation:z", -turn, 0.16)
	await flap.finished
	is_done = false
	finish(String(HospitalChildrenToy.about("owl").fits))


func _show_dot() -> void:
	_dot.visible = dabs < DABS.size()
	if _dot.visible:
		_dot.position = toy.transform * DABS[dabs]


func _place(at: Vector3) -> void:
	_brush.transform = Transform3D(Basis(Quaternion(Vector3.UP, Vector3(0.5, 0.6, 0.6).normalized())), at + Vector3(0, 0, 0.004))
