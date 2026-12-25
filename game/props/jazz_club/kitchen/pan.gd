class_name LullKitchenPan
extends Node3D
## Something that stands on one ring of Mrs. Tibbs's range. The range calls `cook` while
## its fire has anything to say, and keeps its `state`.

var range_: LullKitchenRange
## 0 is cold and 1 is as hot as it should be.
var heat := 0.0
var warms_in := 11.0
var cools_in := 45.0


func settle(on: LullKitchenRange, at: Vector3) -> void:
	range_ = on
	position = at
	on.add_child(self)
	_build()


func _build() -> void:
	pass


func cook(delta: float, lit: bool) -> void:
	heat = minf(heat + delta / warms_in, 1.0) if lit else maxf(heat - delta / cools_in, 0.0)
	_cook(delta, lit)


func _cook(_delta: float, _lit: bool) -> void:
	pass


## Puts prompts right for what the player carries.
func refresh(_held: Held) -> void:
	pass


## The player went away.
func left_alone() -> void:
	pass


func state() -> Dictionary:
	return {}


func set_state(_was: Dictionary) -> void:
	pass


## Whether it is worth cooking while the fire under it is out.
func is_warm() -> bool:
	return heat > 0.0


func show_mesh(key: String, maker: Callable, at := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	return PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_" + key, maker), at, parent)


func noise(id: String, volume := -10.0, pitch := 1.0) -> void:
	range_.sound(id, position, volume, pitch)


## Sets a sound that repeats to a loudness from 0 to 1.
static func set_loudness(loop: AudioStreamPlayer3D, loud: float, most_db: float) -> void:
	if loud < 0.02:
		if loop.playing:
			loop.stop()
		return
	loop.volume_db = most_db + linear_to_db(loud)
	if not loop.playing:
		loop.play()
