class_name MoonAirlock
extends MoonSuitsProp
## The way out: a chamber with two hatches, of which only one opens at a time.
## A suit goes on on the way out and comes off on the way in. The origin is the
## middle of the chamber's floor, with the outer hatch at +Z. What lines the walls
## is the prop moon_suits_chamber.
##
## It can't keep anybody: a hatch waits while somebody stands in it, and there is
## a lever inside and a button on either side.

const LONG := 3.5 # From one hatch to the other.
const HATCH := Vector2(1.34, 2.29)
const IN := 0.25 # How far a hatch stands inside the end of the chamber.
const SLIDE := 1.30
const PUMP := 3.4 # Seconds to let the air out or in.
const MOVE := 1.3
const WHEEL := 1.02 # How high the wheel is.
const THROW := 0.045 # How far its bars draw back.
const TURN := TAU * 1.5
const RED := Color("ff3010")
const GREEN := Color("30e060")
const MODELS := "res://art/models/moon_shell/" # From tools/moon/models/airlock.py

## Which hatch is open: 0 the inner, 1 the outer.
var side := 0
var is_busy := false

var _leaves: Array[AnimatableBody3D] = []
var _homes: Array[Vector3] = []
var _lamps: Array[StandardMaterial3D] = []
var _wheels: Array[Node3D] = []
var _bars: Array[Array] = [] # Of each face: the two at the sides and the one at the foot.
var _model: PackedScene
var _needle: Node3D
var _lever: Interactable
var _arm: Node3D
var _glow: OmniLight3D
var _phase := 0 # 1 shutting, 2 pumping, 3 opening
var _part := 0.0


func _ready() -> void:
	_model = load(MODELS + "hatch.glb") as PackedScene
	_lever = handle("Cycle the airlock", Vector3(0.3, 0.8, 0.6), Vector3(1.4, 1.35, 0), func(_who: Player) -> void: cycle())
	for i: int in 2:
		_make_hatch(i)
	for i: int in 2: # A lamp over each hatch: green may be opened.
		var out := -1.0 if i == 0 else 1.0
		var face := pivot(Vector3(0, 2.485, out * (LONG / 2.0 - 0.212)))
		face.rotation.y = PI if i == 1 else 0.0
		_lamps.append(bead(Vector3(-0.165, 0, 0.004), 0.018, face))
		sign_words("STATION" if i == 0 else "OUTSIDE", 0.066, Vector3(0.03, 0, 0.003), PALE, "sign", face)
	# The lever and gauge on the east wall of the chamber. Their case is part of the chamber's model.
	var desk := pivot(Vector3(1.5, 0, 0))
	desk.rotation.y = -PI / 2.0
	for i: int in 9:
		var a := deg_to_rad(SWEEP / 2.0 - SWEEP * i / 8.0)
		var mark := box(Vector3(0.004, 0.022, 0.002), Vector3(-0.08 - sin(a) * 0.13, 1.55 + cos(a) * 0.13, 0.062), BLACK, desk)
		mark.rotation.z = a
	sign_words("0", 0.022, Vector3(-0.14, 1.45, 0.063), Color("c22a1a"), "sign", desk)
	sign_words("5", 0.022, Vector3(-0.02, 1.45, 0.063), Color("3f7a44"), "sign", desk)
	_needle = needle(Vector3(-0.08, 1.55, 0.054), 0.15, "PSI", desk)
	_arm = pivot(Vector3(0.18, 1.42, 0.05), desk)
	tube([Vector3.ZERO, Vector3(0, 0, 0.13)], 0.011, STEEL, _arm)
	ball(0.032, Vector3(0, 0, 0.14), ORANGE, _arm)
	tape("PULL TO CYCLE AIRLOCK", 0.02, Vector3(0, 1.17, 0.052), desk)
	_glow = lamp(Vector3(0, 2.2, 0), Color("ff7040"), 0.7, 3.2)
	_glow.hide()
	# Buttons to call it from either side.
	for i: int in 2:
		var out := -1.0 if i == 0 else 1.0
		var spot := Vector3(0.95, 1.25, -1.90 if i == 0 else 2.072) # The hull outside is thicker.
		var call_box := (load(MODELS + "call.glb") as PackedScene).instantiate() as Node3D
		call_box.position = spot
		call_box.rotation.y = 0.0 if i == 1 else PI
		add_child(call_box)
		Blocks.light_from_probes(call_box)
		handle("Open the airlock", Vector3(0.24, 0.3, 0.14), spot, func(_who: Player) -> void:
			if side != i:
				cycle()
			elif not is_busy:
				sound("moon_suits_click", spot, -10.0))
	set_physics_process(false)
	_show(float(side))


func _make_hatch(i: int) -> void:
	var at := Vector3(0, 0, -LONG / 2.0 + IN if i == 0 else LONG / 2.0 - IN)
	var leaf := AnimatableBody3D.new()
	leaf.sync_to_physics = false
	leaf.position = at
	add_child(leaf)
	Blocks.add_shape(leaf, "Shape", Vector3(HATCH.x, HATCH.y, 0.09), Vector3(0, HATCH.y / 2.0, 0))
	var parts := _model.instantiate() as Node3D
	for id: String in ["leaf", "glass"]:
		_take(parts, id, leaf)
	for face: float in [1.0, -1.0]:
		var skin := pivot(Vector3.ZERO, leaf)
		skin.rotation.y = 0.0 if face > 0.0 else PI
		sign_words("INNER HATCH" if i == 0 else "OUTER HATCH", 0.095, Vector3(0, 2.048, 0.0525), PALE, "sign", skin)
		var hub := pivot(Vector3(0, WHEEL, 0.112), skin)
		_take(parts, "wheel", hub)
		_wheels.append(hub)
		var bars: Array[Node3D] = []
		for k: int in 3:
			var bar := pivot(Vector3(0, WHEEL, 0.058), skin)
			_take(parts, "bar" if k < 2 else "foot", bar)
			if k == 1:
				bar.rotation.z = PI
			bars.append(bar)
		_bars.append(bars)
	parts.free()
	var plate := handle("Open the hatch", Vector3(HATCH.x - 0.1, 1.9, 0.2), Vector3(0, 1.0, 0), func(_who: Player) -> void:
		if side != i:
			cycle(), leaf)
	plate.name = "Hatch%d" % i
	_leaves.append(leaf)
	_homes.append(at)


## Puts a copy of one part of the hatch's model on a parent.
func _take(parts: Node3D, id: String, parent: Node3D) -> void:
	var from := parts.get_node(id) as MeshInstance3D
	var copy := MeshInstance3D.new()
	copy.mesh = from.mesh
	copy.transform = from.transform
	copy.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(copy)


## Turns the wheels of a hatch, which draws its bars in. 0 is locked and 1 is free.
func _unlock(which: int, share: float) -> void:
	for i: int in 2:
		_wheels[which * 2 + i].rotation.z = share * TURN
		var bars := _bars[which * 2 + i]
		(bars[0] as Node3D).position.x = -THROW * share
		(bars[1] as Node3D).position.x = THROW * share
		(bars[2] as Node3D).position.y = WHEEL + THROW * share


## Shuts the open hatch, changes the air and opens the other.
func cycle() -> void:
	if is_busy:
		return
	is_busy = true
	_phase = 1
	_part = 0.0
	for look: StandardMaterial3D in _lamps:
		light_up(look, RED)
	_glow.show()
	sound("moon_suits_breaker", Vector3(1.4, 1.3, 0), -8.0)
	sound("moon_suits_buzz", Vector3(0, 2.2, 0), -18.0)
	turn_to(_arm, "rotation:x", 0.7 if side == 0 else -0.7, 0.25)
	sound("moon_suits_hatch", _homes[side] + Vector3.UP, -5.0)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	var base := MoonBase.of(self)
	var to := 1 - side
	match _phase:
		1:
			if _is_in_the_way(side):
				return
			_part = minf(_part + delta / MOVE, 1.0)
			_slide(side, 1.0 - smoothstep(0.0, 1.0, _part))
			if _part >= 1.0:
				_phase = 2
				_part = 0.0
				sound("moon_suits_hiss", Vector3(0, 1.6, 0), -4.0, 1.0 if to == 1 else 1.15)
				if base != null:
					# Whoever is on the other side of the hatch keeps what they have on.
					if _is_in_here(base.player()):
						base.set_suited(to == 1)
					elif to == 0 and not base.is_outside():
						base.set_suited(false)
					base.tell(&"airlock", {"out": to == 1})
		2:
			_part = minf(_part + delta / PUMP, 1.0)
			point(_needle, _part if to == 0 else 1.0 - _part)
			_unlock(side, 1.0 - smoothstep(0.0, 0.35, _part))
			_unlock(to, smoothstep(0.5, 1.0, _part))
			if _part >= 1.0:
				_phase = 3
				_part = 0.0
				light_up(_lamps[to], GREEN)
				sound("moon_suits_hatch", _homes[to] + Vector3.UP, -5.0, 1.08)
		3:
			_part = minf(_part + delta / MOVE, 1.0)
			_slide(to, smoothstep(0.0, 1.0, _part))
			if _part >= 1.0:
				_phase = 0
				side = to
				is_busy = false
				_glow.hide()
				set_physics_process(false)
				if side == 1:
					MoonBase.enter(self, "outside")


## Puts it straight in a state, for tests and pictures. 0 is open to the base.
func set_side(to: int) -> void:
	side = to
	is_busy = false
	_phase = 0
	_glow.hide()
	set_physics_process(false)
	_arm.rotation.x = 0.7 if to == 1 else -0.7
	_show(float(to))


func _is_in_here(who: Player) -> bool:
	if who == null:
		return false
	var at := to_local(who.global_position)
	return absf(at.x) < 1.7 and absf(at.z) < LONG / 2.0 + 0.1 and absf(at.y) < 3.0


## Somebody standing where the hatch goes.
func _is_in_the_way(which: int) -> bool:
	var who := get_tree().get_first_node_in_group(&"player") as Player
	if who == null:
		return false
	var at := to_local(who.global_position) - _homes[which]
	return absf(at.z) < Player.RADIUS + 0.09 and at.x > -1.02 and at.x < 1.7 and absf(at.y) < 2.4


func _slide(which: int, open: float) -> void:
	_leaves[which].position = _homes[which] + Vector3(SLIDE * open, 0, 0)


func _show(out: float) -> void:
	_slide(0, 1.0 - out)
	_slide(1, out)
	for i: int in 2:
		_unlock(i, 1.0 if side == i else 0.0)
		light_up(_lamps[i], GREEN if side == i else RED)
	point(_needle, 1.0 - out)
