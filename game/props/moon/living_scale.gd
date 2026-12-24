extends Prop
## Dr. Achterberg's scale, with one dial for here and one for home. Stand on it.
## The base and post are in the data.

const DIAL := Vector3(0, 1.34, -0.2)
const POUNDS := 170.0

var _needles: Array[Node3D] = []
var _shown := 0.0
var _speed := 0.0
var _load := 0.0
var _clock := 0.0
var _told := false
var _plate: MeshInstance3D


func _ready() -> void:
	_plate = rounded(Vector3(0.36, 0.03, 0.36), 0.012, Vector3(0, 0.085, 0.06), "#2a2d2e r0.9")
	for i: int in 2:
		var at := DIAL + Vector3(-0.115 + i * 0.23, 0, 0)
		cylinder(0.105, 0.05, at, "#e9ebe5 r0.4").rotation.x = PI / 2.0
		cylinder(0.094, 0.002, at + Vector3(0, 0, 0.0255), "#f4f0e2 r0.6").rotation.x = PI / 2.0
		for tick: int in 11:
			var angle := lerpf(2.3, -2.3, tick / 10.0)
			var mark := box(Vector3(0.0025, 0.012, 0.001), at + Vector3(-sin(angle), cos(angle), 0) * 0.083 + Vector3(0, 0, 0.027), "#22262a r0.6")
			mark.rotation.z = angle
			if tick % 2 == 0:
				words(str(tick * (5 if i == 0 else 30)), 0.013, at + Vector3(-sin(angle), cos(angle), 0) * 0.064 + Vector3(0, 0, 0.0275), Color("22262a"), "sign")
		words("HERE" if i == 0 else "HOME", 0.018, at + Vector3(0, -0.035, 0.0275), Color("a8481c"), "sign")
		words("LB.", 0.011, at + Vector3(0, -0.055, 0.0275), Color("22262a"), "sign")
		var needle := pivot(at + Vector3(0, 0, 0.029))
		box(Vector3(0.003, 0.075, 0.001), Vector3(0, 0.03, 0), "#d2571e r0.4", needle)
		cylinder(0.008, 0.004, Vector3.ZERO, "#2a2d2e r0.4", needle).rotation.x = PI / 2.0
		_needles.append(needle)
	MoonLivingKit.Squash.parts(self, [_plate])
	var feet := Area3D.new()
	feet.collision_layer = 0
	feet.collision_mask = 4 # The player's.
	feet.position = Vector3(0, 0.5, 0.06)
	add_child(feet)
	Blocks.add_shape(feet, "Shape", Vector3(0.3, 0.8, 0.3), Vector3.ZERO)
	feet.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			_load = POUNDS
			_speed += 260.0
			set_process(true)
			if not _told:
				_told = true
				Captions.say(self, "%d pounds. The other dial remembers." % roundi(POUNDS / 6.0)))
	feet.body_exited.connect(func(body: Node3D) -> void:
		if body is Player:
			_load = 0.0
			set_process(true))
	_point()
	set_process(false)


func _process(delta: float) -> void:
	_speed += ((_load - _shown) * 26.0 - _speed * 3.2) * delta
	_shown = maxf(_shown + _speed * delta, 0.0)
	_plate.position.y = 0.085 - _shown / POUNDS * 0.012
	_point()
	if absf(_load - _shown) < 0.3 and absf(_speed) < 0.5:
		set_process(false)


func _point() -> void:
	_needles[0].rotation.z = lerpf(2.3, -2.3, clampf(_shown / 6.0 / 50.0, 0.0, 1.0))
	_needles[1].rotation.z = lerpf(2.3, -2.3, clampf(_shown / 300.0, 0.0, 1.0))


## What the dial for here says, for tests.
func pounds_here() -> float:
	return _shown / 6.0
