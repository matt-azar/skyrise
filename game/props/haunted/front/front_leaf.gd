class_name HauntedFrontLeaf
extends Prop
## Something hinged at its origin that swings about the upright: a shutter or a
## leaf of the gate. Leaves with the same `pair` move together.

## Degrees from where it is placed to its other position.
@export var swing := 90.0
@export var title := "shutters"
@export var pair := ""
@export var noise := "haunted_front_shutter"
## Placed open, so the other position is shut.
@export var starts_open := true
## Degrees it stirs by itself.
@export var loose := 0.0
@export var size := Vector3(0.55, 2.4, 0.05)

var moved := false

var _rest := 0.0
var _now := 0.0
var _handle: Interactable
var _tween: Tween
var _own := randf() * 40.0
var _next := 3.0


func _ready() -> void:
	remember()
	_rest = rotation.y
	if not pair.is_empty():
		add_to_group(_group())
	_handle = handle("", size, Vector3(size.x / 2.0, size.y / 2.0, 0), func(_by: Player) -> void:
		var goal := not moved
		if pair.is_empty():
			go(goal)
		else:
			get_tree().call_group(_group(), &"go", goal))
	_say()
	set_process(loose > 0.0)


func go(goal: bool, instant := false) -> void:
	moved = goal
	_say()
	if _tween != null:
		_tween.kill()
	var turn := deg_to_rad(swing) if moved else 0.0
	if instant:
		_turn(turn)
		return
	sound(noise, Vector3(size.x / 2.0, 1.2, 0), -11.0, randf_range(0.92, 1.08))
	collision_layer = 0 # It passes through whoever stands in the way.
	_tween = create_tween()
	_tween.tween_method(_turn, _now, turn, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_settle)


func capture() -> Variant:
	return moved


func restore(state: Variant) -> void:
	go(bool(state), true)


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.distance(global_position) > 12.0 or (_tween != null and _tween.is_running()):
		return
	var t := Time.get_ticks_msec() / 1000.0 + _own
	rotation.y = _rest + _now + deg_to_rad(loose) * (sin(t * 0.5) * 0.6 + sin(t * 1.27) * 0.4) * signf(swing) * (-1.0 if moved else 1.0)
	_next -= delta
	if _next < 0.0:
		_next = randf_range(40.0, 120.0)
		sound("haunted_front_creak", Vector3(0, 1.4, 0), -20.0, randf_range(0.8, 1.2))


func _group() -> StringName:
	return StringName("haunted_leaf_" + pair)


func _turn(turn: float) -> void:
	_now = turn
	rotation.y = _rest + turn


func _settle() -> void:
	var house := HauntedHouse.of(self)
	while is_inside_tree() and house != null and house.player() != null:
		var near := to_local(house.player().global_position)
		if near.x < -0.4 or near.x > size.x + 0.4 or absf(near.z) > 0.42:
			break
		await get_tree().create_timer(0.3).timeout
		if _tween.is_running():
			return
	collision_layer = 1


func _say() -> void:
	_handle.prompt = ("Close the " if moved != starts_open else "Open the ") + title
