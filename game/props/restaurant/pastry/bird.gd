extends Prop
## A mechanical bird in a gilt cage. It sings when it is wound, and looks at whoever wound it.

const PERCH := Vector3(0, 0.17, 0)
const SONG := 7.0

var _bird: Node3D
var _beak: Node3D
var _tail: Node3D
var _wings: Array[Node3D] = []
var _key: Node3D
var _left := 0.0
var _songs := 0


func _ready() -> void:
	const GOLD := "#b08a45 r0.34 m0.85"
	lathe([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.125, 0.012), Vector2(0.115, 0.03), Vector2(0.12, 0.045), Vector2(0.105, 0.055), Vector2(0, 0.055)], Vector3.ZERO, "#6b3a22 r0.4")
	for i: int in 14:
		var way := TAU * i / 14.0
		var out := Vector3(cos(way), 0, sin(way))
		tube([out * 0.1 + Vector3.UP * 0.055, out * 0.105 + Vector3.UP * 0.17, out * 0.094 + Vector3.UP * 0.25, out * 0.055 + Vector3.UP * 0.31, Vector3.UP * 0.34], 0.0018, GOLD)
	ball(0.012, Vector3(0, 0.345, 0), GOLD)
	tube([Vector3(0, 0.355, 0), Vector3(0.016, 0.37, 0), Vector3(0, 0.386, 0), Vector3(-0.016, 0.37, 0), Vector3(0, 0.355, 0)], 0.0025, GOLD)
	tube([Vector3(-0.09, 0.15, 0), Vector3(0.09, 0.15, 0)], 0.004, GOLD)
	_bird = pivot(PERCH)
	const BLUE := "#1f6f78 r0.35 m0.2"
	part(Shapes.sphere(Vector3(0.04, 0.046, 0.066), Blocks.material(BLUE), 16), Vector3.ZERO, _bird).rotation.x = -0.5
	part(Shapes.sphere(Vector3(0.03, 0.034, 0.03), Blocks.material("#c9702e r0.5"), 12), Vector3(0, -0.002, 0.015), _bird)
	var head := pivot(Vector3(0, 0.032, 0.02), _bird)
	ball(0.0155, Vector3.ZERO, BLUE, head)
	for side: float in [-1.0, 1.0]:
		ball(0.0026, Vector3(side * 0.011, 0.004, 0.009), "#0c0b0a r0.1", head)
		var wing := pivot(Vector3(side * 0.018, 0.006, 0.002), _bird)
		part(Shapes.sphere(Vector3(0.007, 0.03, 0.056), Blocks.material("#2c8f8c r0.35 m0.3"), 12), Vector3(side * 0.003, -0.006, -0.012), wing)
		_wings.append(wing)
	_beak = pivot(Vector3(0, 0, 0.013), head)
	var bill := lathe([Vector2(0.0045, 0), Vector2(0.002, 0.008), Vector2(0, 0.012)], Vector3.ZERO, "#b8924a r0.3 m0.85", _beak)
	bill.rotation.x = PI / 2.0
	_tail = pivot(Vector3(0, -0.012, -0.028), _bird)
	part(Shapes.sphere(Vector3(0.014, 0.005, 0.06), Blocks.material("#2c8f8c r0.35 m0.3"), 10), Vector3(0, 0, -0.022), _tail)
	_key = pivot(Vector3(0, 0.028, 0.122))
	cylinder(0.003, 0.03, Vector3.ZERO, GOLD, _key).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		tube([Vector3(0, 0, 0.014), Vector3(side * 0.014, 0.009, 0.014), Vector3(side * 0.022, 0, 0.014), Vector3(side * 0.014, -0.009, 0.014), Vector3(0, 0, 0.014)], 0.002, GOLD, _key)
	handle("Wind the bird", Vector3(0.26, 0.38, 0.26), Vector3(0, 0.19, 0), func(player: Player) -> void: wind(player))
	Blocks.light_from_probes(self)
	set_process(false)


func wind(player: Player) -> void:
	if _left > 0.0:
		Captions.say(self, "Let it finish.")
		return
	sound("penthouse_bedroom_clock_wind", _key.position, -12.0, 1.3)
	create_tween().tween_property(_key, "rotation:z", _key.rotation.z + TAU, 0.8)
	var seen := to_local(player.global_position)
	create_tween().tween_property(_bird, "rotation:y", clampf(atan2(seen.x, seen.z), -1.2, 1.2), 0.8).set_trans(Tween.TRANS_SINE)
	_left = SONG
	_songs += 1
	await get_tree().create_timer(0.8, false).timeout
	sound("restaurant_pastry_bird", PERCH, -6.0)
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		set_process(false)
		_beak.rotation.x = 0.0
		_tail.rotation.x = 0.0
		for wing: Node3D in _wings:
			wing.rotation.z = 0.0
		if _songs == 3:
			Captions.say(self, "It bows. That was never in the works.")
		return
	var clock := SONG - _left
	_beak.rotation.x = 0.35 * maxf(sin(clock * 21.0), 0.0)
	_tail.rotation.x = 0.3 * sin(clock * 9.0)
	_bird.position.y = PERCH.y + 0.003 * absf(sin(clock * 9.0))
	var flap := maxf(sin(clock * 2.0) - 0.6, 0.0) * 2.0
	for i: int in 2:
		_wings[i].rotation.z = (1.0 if i == 1 else -1.0) * flap * (0.6 + 0.4 * sin(clock * 30.0))
