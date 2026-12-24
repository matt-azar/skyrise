class_name PenthouseWorkbench
extends Prop
## Where the tiny furniture is made. One chair is half done and can be finished,
## a step at a time, and set in the dollhouse. The drawer holds the figures.

const STEPS: Array[String] = ["Glue the legs on", "Fit the back", "Cover the seat in green", "Set it in the dollhouse", ""]
const SOUNDS: Array[String] = ["penthouse_mini_tap", "penthouse_mini_tap", "page", "penthouse_mini_tap"]

var is_open := false

var _drawer: Node3D
var _pull: Interactable
var _work: Node3D
var _next: Interactable


func _ready() -> void:
	remember()
	_drawer = pivot(Vector3(-0.42, 0.7, 0.0))
	box(Vector3(0.6, 0.012, 0.42), Vector3(0, -0.045, 0.06), "pent_walnut", _drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, 0.08, 0.42), Vector3(side * 0.294, -0.01, 0.06), "pent_walnut", _drawer)
	box(Vector3(0.6, 0.08, 0.012), Vector3(0, -0.01, -0.144), "pent_walnut", _drawer)
	rounded(Vector3(0.64, 0.12, 0.024), 0.005, Vector3(0, 0, 0.283), "pent_walnut", _drawer)
	tube([Vector3(-0.06, 0, 0.295), Vector3(-0.055, 0, 0.32), Vector3(0.055, 0, 0.32), Vector3(0.06, 0, 0.295)], 0.005, "pent_brass", _drawer)
	box(Vector3(0.56, 0.006, 0.38), Vector3(0, -0.036, 0.06), "pent_velvet", _drawer)
	# Five places in the felt. The fifth is empty, and green rubs off on the cloth.
	for i: int in 5:
		var at := Vector3(-0.2 + i * 0.1, -0.026, 0.08)
		cylinder(0.022, 0.003, at + Vector3(0, -0.006, 0), "#0c1f1a r1", _drawer)
		if i < 4:
			var figure := lathe([Vector2(0, 0), Vector2(0.015, 0), Vector2(0.012, 0.005), Vector2(0.007, 0.034), Vector2(0.011, 0.066), Vector2(0.004, 0.075)], at + Vector3(0, 0.005, 0.045), "#b8aa8c r0.6" if i < 3 else "pent_brass", _drawer)
			figure.rotation.x = -PI / 2.0
			ball(0.009, at + Vector3(0, 0.006, -0.04), "#b8aa8c r0.6" if i < 3 else "pent_brass", _drawer)
	_pull = handle("", Vector3(0.62, 0.14, 0.08), Vector3(0, 0, 0.32), func(_player: Player) -> void:
		_slide(not is_open)
		sound("door_open" if is_open else "door_close", _drawer.position, -16.0, 1.6)
		if is_open:
			Captions.say(self, "Four figures. Room for five.", 2.5), _drawer)
	_work = pivot(Vector3(0.06, 0.872, 0.14))
	_next = handle("", Vector3(0.26, 0.2, 0.24), Vector3(0.06, 0.95, 0.14), _work_on)
	_slide(false, true)
	Blocks.light_from_probes(self)
	_show()


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_slide(bool(state), true)
	_show()


func _slide(now: bool, instant := false) -> void:
	is_open = now
	_pull.prompt = "Close the drawer" if now else "Open the drawer"
	var z := 0.3 if now else 0.0
	if instant:
		_drawer.position.z = z
	else:
		create_tween().tween_property(_drawer, "position:z", z, 0.4).set_trans(Tween.TRANS_SINE)


static func done() -> int:
	return int(Facts.value(PenthouseModelKit.STEPS, 0))


func _work_on(_player: Player) -> void:
	var step := done()
	if step >= 4:
		return
	Facts.put(PenthouseModelKit.STEPS, step + 1)
	sound(SOUNDS[step], _work.position, -8.0, 1.2)
	if step == 3:
		get_tree().call_group(PenthouseDollhouse.GROUP, &"add_chair")
		Captions.say(self, "One more chair in the dining room. That makes three.", 3.5)
	_show()


func _show() -> void:
	for old: Node in _work.get_children():
		old.queue_free()
	var step := done()
	_next.prompt = STEPS[step]
	_next.enabled = step < 4
	if step < 4:
		tiny_chair(self, _work, step + 1, 1.8) # A larger one than it will look over there.
		Blocks.light_from_probes(_work)


## A dining chair at 1:16, up to a stage: 1 the seat and loose parts, 2 with
## legs, 3 with its back, 4 covered.
static func tiny_chair(maker: Prop, root: Node3D, stage: int, size: float) -> void:
	var unit := size / 16.0
	var seat := 0.45 * unit if stage > 1 else 0.02 * unit
	maker.rounded(Vector3(0.46, 0.05, 0.46) * unit, 0.01 * unit, Vector3(0, seat, 0), "pent_walnut", root)
	for i: int in 4:
		var x := (-0.19 if i % 2 == 0 else 0.19) * unit
		var z := (-0.19 if i < 2 else 0.19) * unit
		var leg := maker.box(Vector3(0.045, 0.44, 0.045) * unit, Vector3(x, 0.22 * unit, z), "pent_walnut", root)
		if stage == 1: # Still lying in a row.
			leg.rotation.x = PI / 2.0
			leg.position = Vector3((0.4 + i * 0.09) * unit, 0.02 * unit, 0)
	var back := maker.pivot(Vector3(0, seat, -0.2 * unit), root)
	if stage < 3:
		back.position = Vector3(-0.55 * unit, 0.02 * unit, 0.25 * unit)
		back.rotation.x = -PI / 2.0
	for i: int in 3:
		maker.rounded(Vector3(0.46 - i * 0.1, 0.18, 0.04) * unit, 0.008 * unit, Vector3(0, (0.12 + i * 0.17) * unit, 0), "pent_walnut", back)
	if stage > 3:
		maker.rounded(Vector3(0.42, 0.06, 0.42) * unit, 0.02 * unit, Vector3(0, seat + 0.045 * unit, 0), "pent_velvet", root)
		maker.rounded(Vector3(0.34, 0.24, 0.03) * unit, 0.012 * unit, Vector3(0, 0.17 * unit, 0.03 * unit), "pent_velvet", back)
