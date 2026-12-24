class_name HauntedJosiahsCoffin
extends HauntedProp
## Josiah's coffin on its bier. When the rest of his service is done he comes to
## see the lid closed, and that lays him to rest.

const HEIGHT := 0.58
const PEW := Vector3(1.7, -0.42, 2.35)
const BESIDE := Vector3(0.9, 0, 1.15)
## A lid that meets the coffin faster than this was not closed softly.
const SOFT := 0.42

var ghost: HauntedGhost
var coffin: HauntedCoffin
var is_closing := false

var _voice: Voice
var _handle: Interactable
var _station: PropStation
var _open := 1.0
var _speed := 0.0
var _hat: Node3D
var _is_here := false


func _ready() -> void:
	coffin = HauntedCoffin.create("josiah")
	coffin.position = Vector3(0, HEIGHT, 0)
	coffin.rotation.y = -PI / 2.0 # His head is to the east, and the lid opens away from the pews.
	add_child(coffin)
	_hat = pivot(Vector3(0.35, HEIGHT + 0.08, 0.02))
	lathe([Vector2(0, 0), Vector2(0.15, 0.004), Vector2(0.165, 0.014), Vector2(0.09, 0.012), Vector2(0.086, 0.16), Vector2(0.094, 0.19), Vector2(0, 0.194)], Vector3.ZERO, "#0c0b0d r0.35", _hat)
	lathe([Vector2(0.0885, 0.016), Vector2(0.09, 0.02), Vector2(0.09, 0.05), Vector2(0.088, 0.054)], Vector3.ZERO, "#2a1420 r0.6", _hat)
	var letter := Document.new()
	letter.name = "Document"
	letter.text = "haunted_trade/letter_father"
	letter.position = Vector3(-0.12, HEIGHT + 0.092, 0.02)
	letter.rotation.y = 0.25
	add_child(letter)
	_handle = handle("Close the lid", Vector3(2.0, 0.08, 0.72), Vector3(0.36, 0, 0), _on_lid, coffin.lid)
	_handle.rotation.y = PI / 2.0
	_station = station("", "Hold [Space]. Let go before it falls.", Vector3.ONE * 0.05, Vector3(0, 0.9, 0), Vector3(-0.35, 1.72, 1.25), Vector3(0.05, 0.85, -0.05))
	_station.collision_layer = 0 # Started by the lid.
	_station.finished.connect(func() -> void: is_closing = false)
	ghost = HauntedGhost.add_to(self, "josiah", PEW, PI)
	_voice = Voice.add_to(self, Vector3(0, 1.5, 1.0), 2.0)
	_voice.earshot = 16.0
	coffin.open_to(_open)
	set_process(false)
	HauntedService.when_restored(self, _on_restored)
	var house := HauntedHouse.of(self)
	if house != null:
		house.news.connect(_on_news)
	var watch := Timer.new()
	watch.wait_time = 1.0
	watch.autostart = true
	watch.timeout.connect(_look_in)
	add_child(watch)


func is_at_rest() -> bool:
	var house := HauntedHouse.of(self)
	return house != null and house.is_rested("josiah")


func _on_restored() -> void:
	if is_at_rest():
		_open = 0.0
		coffin.open_to(0.0)
		_name_lid()


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"service" and not is_at_rest():
		var done: Dictionary = HauntedHouse.of(self).memory.get("service", {})
		if done.size() == 1:
			_speak_later("josiah_begin", 1.2)
		elif about.step == "bell" and not HauntedService.is_ready(self):
			_speak_later("josiah_bell", 3.0)
	elif what == &"eulogy" and about.part == 2 and not is_at_rest():
		sound("haunted_trade_pew_1", PEW + Vector3.UP, -8.0)


func _speak_later(line: String, seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	_voice.speak("haunted_trade/" + line)


## Comes when everything but the lid is done and somebody is near to see it.
func _look_in() -> void:
	var house := HauntedHouse.of(self)
	if _is_here or house == null or is_at_rest() or not HauntedService.is_ready(self) or house.distance(global_position) > 9.0 \
			or (house.player().station != null and house.player().station != _station):
		return
	_is_here = true
	_arrive()


func _arrive() -> void:
	var house := HauntedHouse.of(self)
	house.gutter(global_position + Vector3.UP, 9.0, 2.0)
	_burn_blue(true)
	sound("haunted_trade_pew_0", PEW + Vector3.UP, -6.0)
	ghost.position = PEW
	ghost.rotation = Vector3(0, PI, 0)
	ghost.appear(2.5)
	await get_tree().create_timer(2.6).timeout
	_voice.speak("haunted_trade/josiah_front")
	await get_tree().create_timer(5.2).timeout
	if is_at_rest():
		return
	ghost.watches = true
	await ghost.glide(BESIDE, 4.0).finished
	await _bow()
	if not is_at_rest():
		_voice.speak("haunted_trade/josiah_good")


func _bow() -> void:
	ghost.watches = false
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(ghost, ^"rotation:x", 0.5, 1.1)
	tween.tween_interval(0.5)
	tween.tween_property(ghost, ^"rotation:x", 0.0, 1.2)
	await tween.finished
	ghost.watches = not is_at_rest()


func _burn_blue(cold: bool) -> void:
	for flame: Node in get_tree().get_nodes_in_group(HauntedHouse.FLAMES):
		if (flame as Node3D).global_position.distance_to(global_position) < 4.5:
			(flame as HauntedFlame).cold = cold


func _on_lid(by: Player) -> void:
	if is_at_rest() or HauntedHouse.of(self) == null:
		_swing(0.0 if _open > 0.5 else 1.0)
	elif not HauntedService.is_ready(self):
		sound("haunted_trade_lid_open", Vector3(0, 0.9, 0), -16.0, 1.3)
		Captions.say(self, "The lid will not go down yet. The card says it is last.")
	else:
		is_closing = true
		_speed = 0.0
		_station.use(by)
		sound("haunted_trade_lid_open", Vector3(0, 0.9, 0), -10.0, 0.8)
		set_process(true)


## Holding pushes, and the lid gathers speed as it goes.
func _process(delta: float) -> void:
	if not is_closing:
		set_process(false)
		return
	push_lid(_station.is_held(), delta)


func push_lid(held: bool, delta: float) -> void:
	_speed = maxf(_speed + (0.34 if held else -0.8) * delta, 0.0)
	_open = maxf(_open - _speed * delta, 0.0)
	coffin.open_to(_open)
	if _open <= 0.0:
		_close(_speed < SOFT)


func _close(softly: bool) -> void:
	is_closing = false
	set_process(false)
	sound("haunted_trade_lid_close", Vector3(0, 0.95, 0), -6.0 if softly else 3.0, 1.0 if softly else 1.15)
	HauntedService.finish(self, "lid")
	_name_lid()
	_station.leave()
	var house := HauntedHouse.of(self)
	if house == null:
		return
	house.rest("josiah")
	await get_tree().create_timer(1.6).timeout
	_voice.speak("haunted_trade/" + ("josiah_thanks" if softly else "josiah_slam"))
	await _bow()
	ghost.fade(4.0)
	await get_tree().create_timer(3.0).timeout
	_burn_blue(false)
	sound("haunted_trade_pew_2", PEW + Vector3.UP, -10.0)


func _swing(to: float) -> void:
	_open = to
	_hat.visible = not is_at_rest()
	sound("haunted_trade_lid_open" if to > 0.5 else "haunted_trade_lid_close", Vector3(0, 0.9, 0), -8.0)
	create_tween().tween_method(coffin.open_to, 1.0 - to, to, 1.3).set_trans(Tween.TRANS_SINE)
	_name_lid()


func _name_lid() -> void:
	_handle.prompt = "Close the lid" if _open > 0.5 else "Open the lid"
