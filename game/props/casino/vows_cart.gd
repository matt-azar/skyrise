extends CasinoVowsProp
## A bellhop's cart. It rolls along the wall when pushed, from whichever end.

const REACH := Vector2(-1.6, 2.9) ## How far it may roll along x from where it was placed.
const DRAG := 0.9

var _speed := 0.0
var _home := Vector3.ZERO
var _wheels: Array[Node3D] = []
var _lid: Node3D
var _veil: Node3D
var _box: Interactable
var _opened := false
var _rings := 0


func _ready() -> void:
	remember()
	_home = position
	var still := pivot(Vector3.ZERO)
	rounded(Vector3(1.12, 0.05, 0.56), 0.02, Vector3(0, 0.2, 0), BRASS, still)
	rounded(Vector3(1.06, 0.02, 0.5), 0.005, Vector3(0, 0.232, 0), "#7c1e26 r1", still)
	for z: float in [-0.24, 0.24]:
		tube([Vector3(-0.52, 0.22, z), Vector3(-0.52, 1.3, z), Vector3(-0.42, 1.62, z * 0.7), Vector3(-0.2, 1.8, z * 0.25), Vector3(0, 1.84, 0)], 0.016, BRASS, still)
		tube([Vector3(0.52, 0.22, z), Vector3(0.52, 1.3, z), Vector3(0.42, 1.62, z * 0.7), Vector3(0.2, 1.8, z * 0.25), Vector3(0, 1.84, 0)], 0.016, BRASS, still)
	tube([Vector3(-0.5, 1.42, 0), Vector3(0.5, 1.42, 0)], 0.012, BRASS, still)
	ball(0.03, Vector3(0, 1.86, 0), BRASS, still)
	rounded(Vector3(0.62, 0.2, 0.4), 0.03, Vector3(-0.2, 0.345, 0), "#1a6a6b r0.6", still)
	rounded(Vector3(0.5, 0.16, 0.34), 0.03, Vector3(-0.17, 0.525, 0.01), "#ddceb0 r0.6", still)
	for x: float in [-0.36, -0.04]:
		box(Vector3(0.035, 0.205, 0.405), Vector3(x, 0.345, 0), "#5a2a18 r0.5", still)
		box(Vector3(0.03, 0.164, 0.345), Vector3(x + 0.03, 0.525, 0.01), "#5a2a18 r0.5", still)
	cylinder(0.17, 0.2, Vector3(0.33, 0.345, 0), "#eeb7a4 r0.7", still)
	cylinder(0.172, 0.02, Vector3(0.33, 0.35, 0), "#f1ebdd r0.7", still)
	cylinder(0.05, 0.012, Vector3(-0.17, 0.612, 0.05), BRASS, still)
	lathe([Vector2(0.045, 0), Vector2(0.04, 0.02), Vector2(0.02, 0.035), Vector2(0.006, 0.038), Vector2(0.006, 0.05), Vector2(0, 0.05)], Vector3(-0.17, 0.618, 0.05), "chrome", still)
	merge_parts(still)
	for x: float in [-0.46, 0.46]:
		for z: float in [-0.2, 0.2]:
			var wheel := pivot(Vector3(x, 0.085, z))
			cylinder(0.085, 0.035, Vector3.ZERO, INK, wheel).rotation.x = PI / 2.0
			for i: int in 3:
				box(Vector3(0.012, 0.13, 0.038), Vector3.ZERO, BRASS, wheel).rotation.z = i * PI / 3.0
			merge_parts(wheel)
			_wheels.append(wheel)
	Blocks.add_shape(self, "Cart", Vector3(1.12, 0.28, 0.56), Vector3(0, 0.14, 0))
	_lid = pivot(Vector3(0.33, 0.445, -0.17))
	cylinder(0.177, 0.05, Vector3(0, 0.02, 0.17), "#eeb7a4 r0.7", _lid)
	_veil = pivot(Vector3(0.33, 0.47, 0))
	pillbox(_veil)
	merge_parts(_veil)
	_veil.hide()
	for end: float in [-1.0, 1.0]:
		handle("Push the cart", Vector3(0.12, 0.9, 0.6), Vector3(end * 0.56, 1.0, 0), func(player: Player) -> void: push(player))
	handle("Ring for the bellhop", Vector3(0.2, 0.14, 0.2), Vector3(-0.17, 0.66, 0.05), func(_player: Player) -> void:
		sound("desk_bell", Vector3(-0.17, 0.65, 0), -6.0)
		_rings += 1
		Captions.say(self, ["Nobody comes. The cart looks willing, though.", "Still nobody. You could always push it yourself."][mini(_rings, 2) - 1], 3.5))
	_box = handle("Open the hatbox", Vector3(0.36, 0.3, 0.36), Vector3(0.33, 0.42, 0), _use_box)
	set_physics_process(false)


## The little white hat with the veil, which the chapel's stands also wear.
func pillbox(at: Node3D) -> void:
	lathe([Vector2(0.085, 0), Vector2(0.09, 0.01), Vector2(0.088, 0.055), Vector2(0.075, 0.066), Vector2(0, 0.07)], Vector3.ZERO, "#f6f0e2 r0.8", at)
	part(folded([Vector2(0.16, -0.14), Vector2(0.13, -0.05), Vector2(0.092, 0.03)], Vector2.ONE, 9, 0.12, cloth("#ffffff r0.9 a0.35")), Vector3.ZERO, at)


func capture() -> Variant:
	return [position.x - _home.x, _opened, _rings]


func restore(state: Variant) -> void:
	position.x = _home.x + clampf(float(state[0]), REACH.x, REACH.y)
	_rings = int(state[2])
	_open(bool(state[1]), true)
	_box.prompt = "Close the hatbox" if _opened else "Open the hatbox"


func push(player: Player) -> void:
	var from := to_local(player.global_position).x
	var gone := position.x - _home.x
	_speed = 1.9 if from < 0.0 else -1.9
	if (_speed > 0.0 and gone > REACH.y - 0.05) or (_speed < 0.0 and gone < REACH.x + 0.05):
		_speed = -_speed # Up against the wall: it comes back past you.
	sound("mall_squeak_1", Vector3(0, 0.1, 0), -16.0, 0.9)
	set_physics_process(true)
	fact("casino_vows_cart")


func _physics_process(delta: float) -> void:
	var before := position.x
	var goal := clampf(position.x + _speed * delta, _home.x + REACH.x, _home.x + REACH.y)
	var hit := move_and_collide(global_basis.x * (goal - position.x))
	position.y = _home.y
	position.z = _home.z
	for wheel: Node3D in _wheels:
		wheel.rotation.z -= (position.x - before) / 0.085
	if hit != null or is_equal_approx(position.x, _home.x + REACH.x) or is_equal_approx(position.x, _home.x + REACH.y):
		if absf(_speed) > 0.5:
			sound("clink", Vector3(0, 0.4, 0), -12.0, 0.7)
		_speed *= -0.2
	_speed = move_toward(_speed, 0.0, DRAG * delta)
	if absf(_speed) < 0.02:
		_speed = 0.0
		set_physics_process(false)


func _use_box(player: Player) -> void:
	if not _opened:
		_open(true)
		Captions.say(self, "A veil. Somebody got as far as the elevator." if not Hands.has(self, "casino_vows_veil") else "Tissue paper, folded around nothing.", 4.0)
		_box.prompt = "Take the veil" if _veil.visible else "Close the hatbox"
	elif _veil.visible:
		_veil.hide()
		_box.prompt = "Close the hatbox"
		sound("bowling_bar_cloth", _veil.position, -8.0)
		var held := carried(&"casino_vows_veil", "Hat with a veil", Vector3(0.2, 0.12, 0.2), func(at: Held) -> void: pillbox(at))
		Hands.of(player).take(held)
	else:
		_open(false)


func _open(now: bool, instant := false) -> void:
	_opened = now
	_veil.visible = now and not Hands.has(self, "casino_vows_veil")
	if instant:
		_lid.rotation.x = -1.9 if now else 0.0
		return
	sound("office80_box_lid", _lid.position, -8.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_lid, "rotation:x", -1.9 if now else 0.0, 0.4)
	_box.prompt = "Take the veil" if _veil.visible else ("Close the hatbox" if now else "Open the hatbox")
