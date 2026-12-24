extends Prop
## The radiator. Its valve starts the steam, and the pipes knock in time.

const KNOCKS: Array[float] = [0.5, 0.5, 0.33, 0.17, 0.5, 1.5]

var on := false

var _steam: AudioStreamPlayer3D
var _wheel: Node3D
var _valve: Interactable


func _ready() -> void:
	remember()
	_wheel = pivot(Vector3(-0.47, 0.2, 0.0))
	for turn: float in [0.0, PI / 2.0]:
		box(Vector3(0.012, 0.07, 0.012), Vector3.ZERO, "#0e0d10 r0.2", _wheel).rotation.x = turn
	_steam = loop("loop_greenhouse_radiator", Vector3(0, 0.4, 0), -12.0, 7.0)
	_valve = handle("", Vector3(0.2, 0.4, 0.24), Vector3(-0.55, 0.25, 0.02), func(_by: Player) -> void:
		_put(not on)
		sound("hotel_tap_squeak", _wheel.position, -12.0, 0.7)
		if on:
			_knock())
	_put(false)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	_put(bool(state))


func _put(now: bool) -> void:
	on = now
	_valve.prompt = "Turn off the heat" if now else "Turn on the heat"
	create_tween().tween_property(_wheel, ^"rotation:x", 3.0 if now else 0.0, 0.4)
	if now:
		_steam.play()
	else:
		_steam.stop()


func _knock() -> void:
	for wait: float in KNOCKS:
		await get_tree().create_timer(wait, false).timeout
		if not is_inside_tree() or not on:
			return
		sound("jazz_gallery_knock", Vector3(0.3, 0.3, 0), -12.0, randf_range(0.96, 1.04))
