class_name MobyWorksBench
extends Prop
## The carpenter's vice-bench, lashed athwartships against the rear of the try-works
## (chapter 107). A belaying pin too large for its hole is in the vice. File it and fit it.
##
## The bench runs along X here, and the carpenter's side is +Z.

const PIN := Vector3(0.82, 1.03, 0.07)
const HOLE := Vector3(0.3, 0.9, 0.06)
const STROKES := 6

var strokes := 0
var fitted := false

var _pin: Node3D
var _file: Node3D
var _work: Interactable
var _hole: Interactable
var _screw: Node3D
var _dust: MeshInstance3D
var _busy := false
var _dress := 1.25


func _ready() -> void:
	remember()
	_pin = pivot(PIN)
	part(MobyWorksThings.pin_mesh(), Vector3.ZERO, _pin)
	_file = pivot(Vector3(0.55, 0.885, 0.16))
	var file := MobyWorksMold.new()
	file.box(Vector3(0.2, 0.006, 0.022), Vector3(0.06, 0, 0), "#55585a r0.45 m0.8")
	file.rod(0.013, 0.1, Vector3(-0.09, 0, 0), "#7b5a35 r0.6", Vector3(0, 0, 90), 8)
	part(file.mesh(), Vector3.ZERO, _file)
	_dust = part(Shapes.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(0.03, 0.012), Vector2(0, 0.02)]), Blocks.material("#b39a70 r0.95"), 14), Vector3(0.84, 0.881, 0.18))
	_screw = pivot(Vector3(-0.72, 0.62, 0.36))
	var screw := MobyWorksMold.new()
	screw.rod(0.028, 0.2, Vector3(0, 0, -0.02), "#7d6444 r0.6", Vector3(90, 0, 0), 12)
	screw.rod(0.045, 0.06, Vector3(0, 0, 0.09), "#5a4329 r0.6", Vector3(90, 0, 0), 12)
	screw.rod(0.012, 0.36, Vector3(0, 0, 0.09), "#7d6444 r0.55", Vector3(0, 0, 25), 8)
	part(screw.mesh(), Vector3.ZERO, _screw)
	_work = handle("File the belaying pin", Vector3(0.44, 0.34, 0.4), Vector3(0.82, 1.03, 0.08), _on_file)
	_hole = handle("Fit the pin in its hole", Vector3(0.3, 0.16, 0.22), HOLE + Vector3(0, 0.03, 0), _on_hole)
	handle("Try the vice's grip", Vector3(0.44, 0.5, 0.24), Vector3(-0.72, 0.7, 0.36), _on_grip)
	_show()


func _on_file(player: Player) -> void:
	if _busy:
		return
	if strokes >= STROKES:
		var hands := Hands.of(player)
		if fitted or hands.item != null and hands.item.id == &"belaying_pin":
			return
		sound("moby_works_vice", PIN, -4.0)
		hands.take(MobyWorksThings.make("belaying_pin"))
		_show()
		return
	_busy = true
	strokes += 1
	var home := _file.transform
	var at := PIN + Vector3(-0.05, 0.022, 0.0)
	var rub := create_tween()
	rub.tween_property(_file, "transform", Transform3D(Basis.IDENTITY, at + Vector3(-0.09, 0, 0)), 0.18)
	rub.tween_callback(sound.bind("moby_works_file", PIN, 0.0, randf_range(0.95, 1.05)))
	for i: int in 2:
		rub.tween_property(_file, "position", at + Vector3(0.03, 0, -0.04), 0.26).set_trans(Tween.TRANS_SINE)
		rub.tween_property(_file, "position", at + Vector3(-0.09, 0, 0.03), 0.22).set_trans(Tween.TRANS_SINE)
	rub.tween_property(_file, "transform", home, 0.2)
	rub.tween_callback(func() -> void:
		_busy = false
		_show()
		if strokes == STROKES:
			Captions.say(self, "That should go. Take it out and try it."))


func _on_hole(player: Player) -> void:
	if fitted:
		sound("moby_works_wedge", HOLE, -8.0, 1.3)
		Captions.say(self, "Snug. It will outlast the ship.")
	elif Hands.has(self, "belaying_pin"):
		Hands.of(player).discard()
		fitted = true
		sound("moby_works_wedge", HOLE)
		Captions.say(self, "In to the shoulder, first time.")
		_show()
	elif strokes < STROKES:
		Captions.say(self, "“A belaying pin is found too large to be easily inserted into its hole...” It is in the vice.")
	else:
		Captions.say(self, "One hole, and no pin.")


func _on_grip(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("moby_works_vice", _screw.position)
	Captions.say(self, "“This is a cogent vice thou hast here, carpenter; let me feel its grip once. So, so; it does pinch some.”")
	var squeeze := create_tween()
	squeeze.tween_property(_screw, "rotation:z", _screw.rotation.z - PI * 1.5, 0.9)
	squeeze.parallel().tween_property(_screw, "position:z", 0.335, 0.9)
	squeeze.tween_interval(1.6)
	squeeze.tween_property(_screw, "rotation:z", _screw.rotation.z, 0.8)
	squeeze.parallel().tween_property(_screw, "position:z", 0.36, 0.8)
	squeeze.tween_callback(func() -> void: _busy = false)


func _show() -> void:
	var thick := lerpf(_dress, 1.0, strokes / float(STROKES))
	if fitted:
		_pin.transform = Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), HOLE + Vector3(0, 0.015, 0))
	else:
		_pin.transform = Transform3D(Basis.from_euler(Vector3(0, PI / 2.0, 0)).scaled_local(Vector3(thick, thick, 1)), PIN)
	_pin.visible = fitted or not Hands.has(self, "belaying_pin")
	_work.enabled = not fitted
	_work.prompt = "File the belaying pin" if strokes < STROKES else "Take the pin out of the vice"
	_hole.prompt = "Fit the pin in its hole" if not fitted else "Try the pin"
	_dust.scale = Vector3.ONE * (0.4 + 0.1 * strokes)


func capture() -> Dictionary:
	return {"strokes": strokes, "fitted": fitted}


func restore(state: Dictionary) -> void:
	strokes = int(state.get("strokes", strokes))
	fitted = bool(state.get("fitted", fitted))
	_show()
