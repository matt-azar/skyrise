extends HauntedAtticProp
## The studio's own ghost: a dress stand, two yards of cheesecloth and a cord.

var _ghost: Node3D
var _bob := 0.0
var _clock := 0.0


func _ready() -> void:
	_ghost = pivot(Vector3(0, 0.1, 0))
	var cloth := paint(Color(0.86, 0.84, 0.76, 0.82))
	cloth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(HotelCovered.drape(Vector3(0.44, 1.36, 0.36), cloth, 9), Vector3.ZERO, _ghost)
	var head := part(HotelCovered.drape(Vector3(0.2, 0.3, 0.22), cloth, 5), Vector3(0, 1.32, 0), _ghost)
	head.rotation.y = 0.4
	for side: float in [-1.0, 1.0]:
		var eye := sheet(Vector2(0.05, 0.06), paint(Color("14100e")), Vector3(side * 0.045, 1.51, 0.116), _ghost)
		eye.rotation.y = side * 0.25
	tube([Vector3(0, 1.74, 0), Vector3(0, 3.1, 0), Vector3(0.4, 3.1, 0.05), Vector3(0.42, 1.2, 0.12)], 0.004, "#a08a5e r0.95")
	ball(0.02, Vector3(0.42, 1.18, 0.12), "haunted_wood")
	handle("Pull the cord", Vector3(0.18, 0.7, 0.2), Vector3(0.42, 1.35, 0.12), func(_by: Player) -> void:
		_bob = 1.0
		set_process(true)
		sound("haunted_attic_sheet_drop", Vector3(0, 1.4, 0), -14.0, 1.5)
		sound("hotel_lib_squeak", Vector3(0, 2.9, 0), -18.0))
	remark("Look at the spirit", Vector3(0.5, 1.5, 0.44), Vector3(0, 0.9, 0), ["Cheesecloth, two yards. A label is sewn in the hem: Cousin Walter.", "There is a hatstand inside. It has heard some terrible things."])
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta
	_bob *= exp(-delta * 0.7)
	_ghost.position.y = 0.1 + maxf(_bob, 0.0) * 0.34 * absf(sin(_clock * 3.0))
	_ghost.rotation = Vector3(0, sin(_clock * 1.9) * 0.5 * _bob, sin(_clock * 4.1) * 0.13 * _bob)
	if _bob < 0.01:
		_ghost.position.y = 0.1
		set_process(false)
