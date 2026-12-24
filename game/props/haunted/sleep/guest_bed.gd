class_name HauntedGuestBed
extends HauntedSleepBed
## The guest bed, always freshly turned down. Close your eyes in it and it is
## three in the morning. Somebody comes along the hall and tries the door.
##
## Getting up ends it at any time. On a quiet night there is only a knock.

signal night_over

const GROUP := &"haunted_sleep_guest_bed"
const ROOM := "guest"
const STEPS := 9
## The hall outside, from the plan's middle, and the door.
const FROM := Vector3(-3.2, 0, 8.6)
const DOOR := Vector3(4.0, 0, 8.6)

var asleep := false
var nights := 0
var _mint := false

var _shade: HauntedSleepShade
var _close: Interactable
var _candy: Node3D
var _eat: Interactable
var _glow: Node3D
var _glow_lamp: OmniLight3D
var _voice: Voice
var _put_out: Array[Node] = []
var _run := 0


func _ready() -> void:
	add_to_group(GROUP)
	turned_down = true
	super()
	_shade = HauntedSleepShade.over(self, Color(0.004, 0.008, 0.03))
	_close = handle("Close your eyes", Vector3(width + 1.2, 1.5, 0.05), Vector3(0, top + 1.0, 0.75), func(player: Player) -> void: sleep(player))
	allow(_close, false)
	_candy = pivot(Vector3(0.16, top + 0.165, -LONG / 2.0 + 0.24))
	rounded(Vector3(0.036, 0.01, 0.036), 0.003, Vector3(0, 0.006, 0), "#1c1014 r0.35", _candy)
	rounded(Vector3(0.012, 0.004, 0.028), 0.001, Vector3(0, 0.012, 0), "haunted_silver", _candy)
	_eat = handle("Eat the mint", Vector3(0.12, 0.08, 0.12), _candy.position, func(_player: Player) -> void:
		_set_mint(false)
		sound("crunch", _candy.position, -14.0, 1.2)
		Captions.say(self, "Peppermint, and a little earth."))
	_set_mint(true)
	_voice = Voice.add_to(self)
	HauntedHouse.behind_back(self, 7.0, Vector3(0, top, 0), _make_up)
	FloorManager.when_complete(_find_door)


func capture() -> Variant:
	return {"up": up, "nights": nights}


func restore(state: Variant) -> void:
	super((state as Dictionary).up)
	nights = (state as Dictionary).nights


## Turned down again, with a mint, by nobody who was seen.
func _make_up() -> void:
	if is_lain_in() or asleep:
		return
	if not is_equal_approx(up, 0.62):
		draw_up(0.62, 0.0)
	_set_mint(true)


func _set_mint(now: bool) -> void:
	_mint = now
	_candy.visible = now
	allow(_eat, now)


## Light under the door, made once the floor is known.
func _find_door() -> void:
	_glow = pivot(Vector3.ZERO)
	_glow.global_position = _world(DOOR) + Vector3(0.0, 0.006, 0)
	_glow.global_rotation = Vector3.ZERO
	box(Vector3(0.12, 0.003, 0.88), Vector3.ZERO, "#ffb870 g2.2", _glow)
	_glow_lamp = lamp(Vector3(0.25, 0.08, 0), Color(1, 0.68, 0.36), 0.9, 1.7, _glow)
	_glow.hide()


## A place on this storey, given on the floor's plan.
func _world(plan: Vector3) -> Vector3:
	var home := house()
	var root := (home.get_parent() as Node3D).global_position if home != null else Vector3.ZERO
	return Vector3(root.x + plan.x, global_position.y + plan.y, root.z + plan.z)


func way_in() -> Door:
	for one: Node in get_tree().get_nodes_in_group(FloorManager.PERSIST):
		if one is Door and (one as Door).global_position.distance_to(_world(DOOR)) < 0.6:
			return one as Door
	return null


func _on_lie_down(_player: Player) -> void:
	_set_mint(false)
	allow(_close, not asleep)
	draw_up(0.9, 1.6)


func _on_rise() -> void:
	allow(_close, false)
	if asleep:
		_wake_up()


func sleep(player: Player) -> void:
	if asleep:
		return
	asleep = true
	_run += 1
	var run := _run
	allow(_close, false)
	player.frozen = true
	_shade.to(1.6, 1.8)
	if not await pause(2.4):
		return
	_darken()
	var way := way_in()
	if way != null and way.is_open:
		way.close(true)
	for i: int in 3:
		sound(A + "strike", to_local(_world(Vector3(-8, 1.3, 7.8))), -14.0, 1.0)
		if not await pause(1.3):
			return
	Captions.say(self, "Three o'clock.")
	_shade.to(0.62, 3.0)
	player.frozen = false
	if await _go_on(run, 4.0):
		await _visit(run, way)
	if run == _run and asleep:
		_wake_up()


func _visit(run: int, way: Door) -> void:
	_glow.show()
	_glow_lamp.light_energy = 0.0
	create_tween().tween_property(_glow_lamp, "light_energy", 0.9, STEPS * 0.8)
	for i: int in STEPS:
		var at := FROM.lerp(DOOR - Vector3(0.6, 0, 0), float(i) / (STEPS - 1))
		sound(A + "step", to_local(_world(at)), lerpf(-14.0, -1.0, float(i) / STEPS), randf_range(0.93, 1.03))
		if not await _go_on(run, 0.82):
			return
	if not await _go_on(run, 2.2):
		return
	if is_restless():
		sound(A + "knob", to_local(_world(DOOR + Vector3(0, 0.9, 0))), 0.0)
		_turn_knob(way)
		if not await _go_on(run, 5.5):
			return
		sound(A + "sigh", to_local(_world(DOOR + Vector3(-0.3, 1.4, 0))), -8.0, 0.8)
		if not await _go_on(run, 3.0):
			return
	else:
		sound("hotel_knock", to_local(_world(DOOR + Vector3(0, 1.4, 0))), -14.0)
		if not await _go_on(run, 1.4):
			return
		_voice.global_position = _world(DOOR + Vector3(-0.3, 1.5, 0))
		_voice.speak(VOICES + "checking")
		if not await _go_on(run, 4.0):
			return
	create_tween().tween_property(_glow_lamp, "light_energy", 0.0, 5.0)
	for i: int in STEPS:
		if i == 4:
			_glow.hide()
			if is_restless(): # The steps are leaving. The chair is not.
				get_tree().call_group(HauntedRockingChair.GROUP, &"rock", 0.24)
		sound(A + "step", to_local(_world(DOOR.lerp(FROM, float(i) / STEPS))), lerpf(-2.0, -18.0, float(i) / STEPS), randf_range(0.93, 1.03))
		if not await _go_on(run, 0.86):
			return
	await _go_on(run, 5.0)


## Waits. False once the player is up or the floor is gone.
func _go_on(run: int, seconds: float) -> bool:
	return await pause(seconds) and run == _run and asleep


func _wake_up() -> void:
	asleep = false
	_run += 1
	nights += 1
	_glow.hide()
	_shade.to(0.0, 3.5)
	for one: Node in _put_out:
		if is_instance_valid(one):
			one.call(&"set_lit", true)
	_put_out.clear()
	Captions.say(self, "The gas is lit again. The guest book is open at a new page.")
	if house() != null:
		house().memory["sleep_nights"] = nights
		house().tell(&"slept", {"room": ROOM})
	night_over.emit()


func _darken() -> void:
	var home := house()
	if home == null:
		return
	for flame: Node in get_tree().get_nodes_in_group(HauntedHouse.FLAMES):
		var holder := flame.get_parent()
		if (flame as HauntedFlame).lit and holder.has_method(&"set_lit") and home.place_of((flame as Node3D).global_position) == ROOM:
			holder.call(&"set_lit", false)
			_put_out.append(holder)


## Turns the brass knobs the house gives its doors, a quarter and back.
func _turn_knob(way: Door) -> void:
	if way == null:
		return
	for knob: Node in way.find_children("Knob*", "MeshInstance3D", true, false):
		var brass := knob as MeshInstance3D
		var turn := create_tween().set_trans(Tween.TRANS_SINE)
		for angle: float in [0.9, 0.9, 0.2, 1.1, 0.0]:
			turn.tween_property(brass, "rotation:z", angle, 0.55)
	var leaf := way.get_child(0) as Node3D
	var shove := create_tween().set_trans(Tween.TRANS_SINE)
	for angle: float in [0.0, 0.014, 0.0, 0.018, 0.0]:
		shove.tween_property(leaf, "rotation:y", angle, 0.5)


func _exit_tree() -> void:
	var player := visitor() if is_inside_tree() else null
	if asleep and player != null:
		player.frozen = false
