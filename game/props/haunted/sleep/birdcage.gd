extends HauntedSleep
## A canary's cage on a stand, under a cloth. There has been no canary since
## 1926. The swing is not aware of this.

var covered := true

var _cover: Node3D
var _swing: Node3D
var _use: Interactable
var _sway := 0.0
var _until := 4.0


func _ready() -> void:
	remember()
	var cage := pivot(Vector3(0, 1.12, 0))
	for i: int in 18:
		var way := Vector3(sin(TAU * i / 18.0), 0, cos(TAU * i / 18.0))
		tube([way * 0.17, way * 0.17 + Vector3.UP * 0.26, way * 0.14 + Vector3.UP * 0.35, way * 0.07 + Vector3.UP * 0.41, Vector3.UP * 0.43] as Array[Vector3], 0.0016, "haunted_brass", cage)
	for y: float in [0.0, 0.14, 0.26]:
		tube(HauntedSleepChest._ring(0.17, Vector3(0, y, 0), true), 0.003, "haunted_brass", cage)
	lathe([Vector2(0, 0), Vector2(0.18, 0), Vector2(0.185, 0.03), Vector2(0.178, 0.03), Vector2(0.172, 0.008), Vector2(0, 0.008)] as Array[Vector2], Vector3(0, -0.01, 0), "haunted_brass", cage)
	fuse(cage)
	_swing = pivot(Vector3(0, 1.5, 0))
	tube([Vector3(-0.045, 0, 0), Vector3(-0.045, -0.17, 0), Vector3(0.045, -0.17, 0), Vector3(0.045, 0, 0)] as Array[Vector3], 0.0022, "haunted_brass", _swing)
	_cover = pivot(Vector3(0, 1.08, 0))
	part(folded([Vector2(0.215, 0), Vector2(0.2, 0.2), Vector2(0.185, 0.33), Vector2(0.13, 0.43), Vector2(0.02, 0.48)] as Array[Vector2], Vector2.ONE, 11, 0.07, cloth("haunted_velvet_green")), Vector3.ZERO, _cover)
	_use = handle("", Vector3(0.4, 0.5, 0.4), Vector3(0, 1.32, 0), func(_player: Player) -> void:
		_set_covered(not covered)
		sound("hotel_sheet", Vector3(0, 1.3, 0), -14.0, 1.2)
		_sway = 0.0 if covered else 0.6
		Captions.say(self, "Quiet, now." if covered else "Seed, water, a swing. No canary."))
	_set_covered(true)
	tend(7.0)


func capture() -> Variant:
	return covered


func restore(state: Variant) -> void:
	_set_covered(bool(state))


func _set_covered(now: bool) -> void:
	covered = now
	_cover.visible = now
	_use.prompt = "Uncover the birdcage" if now else "Cover the birdcage"


func _process(delta: float) -> void:
	_until -= delta
	if _until <= 0.0:
		_until = randf_range(9.0, 24.0)
		if not covered:
			_sway = 0.6 # Something has landed on it.
			sound(A + "chirp", Vector3(0, 1.4, 0), -12.0, randf_range(0.96, 1.05))
	_sway = lerpf(_sway, 0.0, delta * 0.28)
	_swing.rotation.x = sin(Time.get_ticks_msec() / 1000.0 * 5.2) * _sway
