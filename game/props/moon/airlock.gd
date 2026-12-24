class_name MoonAirlock
extends Prop
## The way out: a chamber with two hatches, of which only one opens at a time.
## A suit goes on on the way out and comes off on the way in. The origin is the
## middle of the chamber's floor, with the outer hatch at +Z.

const LONG := 3.5 # From one hatch to the other.
const HATCH := Vector2(1.2, 2.2)
const SLIDE := 1.28
const PUMP := 3.4 # Seconds to let the air out or in.
const PANEL := "#e4e6e0 r0.45"
const ORANGE := "#d2571e r0.5"
const STEEL := "#9aa0a4 r0.4 m0.7"

## Which hatch is open: 0 the inner, 1 the outer.
var side := 0
var is_busy := false

var _leaves: Array[AnimatableBody3D] = []
var _homes: Array[Vector3] = []
var _lamps: Array[StandardMaterial3D] = []
var _needle: Node3D
var _lever: Interactable
var _outer: Interactable


func _ready() -> void:
	for i: int in 2:
		var at := Vector3(0, 0, -LONG / 2.0 + 0.16 if i == 0 else LONG / 2.0 - 0.16)
		var leaf := AnimatableBody3D.new()
		leaf.sync_to_physics = false
		leaf.position = at
		add_child(leaf)
		Blocks.add_shape(leaf, "Shape", Vector3(HATCH.x + 0.1, HATCH.y + 0.05, 0.09), Vector3(0, HATCH.y / 2.0, 0))
		rounded(Vector3(HATCH.x + 0.1, HATCH.y + 0.05, 0.08), 0.03, Vector3(0, HATCH.y / 2.0 , 0), PANEL, leaf)
		for y: float in [0.55, 1.1]:
			box(Vector3(HATCH.x - 0.1, 0.05, 0.1), Vector3(0, y - 0.025, 0), STEEL, leaf)
		box(Vector3(HATCH.x + 0.1, 0.16, 0.084), Vector3(0, 1.92, 0), ORANGE, leaf)
		var wheel := pivot(Vector3(0, 1.45, 0), leaf)
		cylinder(0.11, 0.1, Vector3.ZERO, STEEL, wheel).rotation.x = PI / 2.0
		_leaves.append(leaf)
		_homes.append(at)
	var glow := StandardMaterial3D.new()
	for i: int in 2: # A lamp over each hatch: green may be opened.
		var look := glow.duplicate() as StandardMaterial3D
		look.emission_enabled = true
		_lamps.append(look)
		for face: float in [-1.0, 1.0]:
			var bulb := ball(0.045, _homes[i] + Vector3(0, HATCH.y + 0.16, face * 0.15), PANEL)
			bulb.material_override = look
	# The lever and gauge on the east wall of the chamber.
	rounded(Vector3(0.1, 0.62, 0.5), 0.02, Vector3(1.5, 1.35, 0), PANEL)
	var dial := pivot(Vector3(1.44, 1.52, 0))
	dial.rotation.y = -PI / 2.0
	cylinder(0.12, 0.02, Vector3.ZERO, "#f2f0e4 r0.5", dial).rotation.x = PI / 2.0
	words("AIR", 0.035, Vector3(0, -0.05, 0.014), Color("222222"), "sign", dial)
	_needle = pivot(Vector3(0, 0, 0.018), dial)
	box(Vector3(0.008, 0.1, 0.004), Vector3(0, 0.04, 0), "#c22a1a r0.5", _needle)
	box(Vector3(0.05, 0.05, 0.2), Vector3(1.42, 1.2, 0), ORANGE)
	_lever = handle("Cycle the airlock", Vector3(0.3, 0.7, 0.6), Vector3(1.4, 1.35, 0), func(_who: Player) -> void: cycle())
	# Buttons to call it from either side.
	for i: int in 2:
		var out := -0.42 if i == 0 else 0.42
		var spot := Vector3(0.95, 1.25, _homes[i].z + out)
		rounded(Vector3(0.14, 0.2, 0.05), 0.012, spot, PANEL)
		cylinder(0.035, 0.03, spot + Vector3(0, 0, signf(out) * 0.03), ORANGE).rotation.x = PI / 2.0
		var call_it := handle("Open the airlock", Vector3(0.24, 0.3, 0.14), spot, func(_who: Player) -> void:
			if side != i:
				cycle())
		if i == 1:
			_outer = call_it
	_show(0.0 if side == 0 else 1.0)


## Shuts the open hatch, changes the air and opens the other.
func cycle() -> void:
	if is_busy:
		return
	is_busy = true
	var base := MoonBase.of(self)
	var to := 1 - side
	for look: StandardMaterial3D in _lamps:
		_light(look, Color("ff3010"))
	sound("elevator_doors", Vector3(0, 1.2, 0), -4.0, 0.8)
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(open: float) -> void: _slide(side, open), 1.0, 0.0, 1.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		sound("elevator_ding", Vector3(0, 2, 0), -14.0, 0.6)
		if base != null and (to == 0 or _is_in_here(base.player())):
			base.set_suited(to == 1)
			base.tell(&"airlock", {"out": to == 1}))
	tween.tween_method(func(air: float) -> void: _needle.rotation.z = lerpf(2.0, -2.0, air), float(to), float(1 - to), PUMP)
	tween.tween_method(func(open: float) -> void: _slide(to, open), 0.0, 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		side = to
		is_busy = false
		_light(_lamps[side], Color("30e060"))
		if side == 1:
			MoonBase.enter(self, "outside"))


## Puts it straight in a state, for tests and pictures. 0 is open to the base.
func set_side(to: int) -> void:
	side = to
	_show(float(to))


func _is_in_here(who: Player) -> bool:
	if who == null:
		return false
	var at := to_local(who.global_position)
	return absf(at.x) < 1.7 and absf(at.z) < LONG / 2.0 + 0.2


func _slide(which: int, open: float) -> void:
	_leaves[which].position = _homes[which] + Vector3(SLIDE * open, 0, 0)


func _show(out: float) -> void:
	_slide(0, 1.0 - out)
	_slide(1, out)
	_light(_lamps[0], Color("30e060") if side == 0 else Color("ff3010"))
	_light(_lamps[1], Color("30e060") if side == 1 else Color("ff3010"))
	_needle.rotation.z = lerpf(2.0, -2.0, 1.0 - out)


func _light(look: StandardMaterial3D, color: Color) -> void:
	look.albedo_color = color
	look.emission = color
	look.emission_energy_multiplier = 1.6
