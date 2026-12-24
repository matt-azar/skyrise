class_name BowlingBallReturn
extends Prop
## Where balls come back up, between two lanes. House balls wait on its rack,
## and a blower on the hood dries your hands. It faces +Z, away from the pins.

const GROUP := &"bowling_ball_returns"
const HOUSE_BALLS: Array[int] = [8, 10, 12, 14, 16]
const MOUTH := Vector3(0, 0.62, -0.3)

## Once in a long while, a ball nobody threw comes up while nobody looks.
@export var haunted := false

var balls: Array[int] = [] # In each place on the rack, or 0.

var _shown: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _coming: Array[Dictionary] = []
var _ribbons: Array[Node3D] = []
var _blower: AudioStreamPlayer3D
var _rumble: AudioStreamPlayer3D
var _blowing := 0.0
var _clock := 0.0
var _haunt_in := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	for i: int in 8:
		balls.append(0)
		_shown.append(null)
		var grip := handle("", Vector3.ONE * 0.2, _place(i), _pick_up.bind(i))
		_handles.append(grip)
	for i: int in HOUSE_BALLS.size():
		_set_ball(i, HOUSE_BALLS[i])
	var put := handle("Put the ball back", Vector3(0.62, 0.16, 1.05), Vector3(0, 0.42, 0.2), _put_back)
	put.name = "PutBack"
	_build_dryer()
	_rumble = loop("loop_bowling_return", Vector3(0, 0.3, -0.5), -10.0, 18.0)
	_blower = loop("loop_bowling_dryer", Vector3(0, 0.95, -0.4), -10.0, 14.0)
	_haunt_in = randf_range(200.0, 500.0)
	set_process(haunted)


func capture() -> Variant:
	# A ball on its way back counts as back.
	var all := balls.duplicate()
	for one: Dictionary in _coming:
		var free := all.find(0)
		if free >= 0:
			all[free] = one.pounds
	return all


func restore(state: Variant) -> void:
	var saved := BowlingScore.whole(state)
	for i: int in mini(saved.size(), balls.size()):
		_set_ball(i, saved[i])


## Takes a ball of this weight off the rack, if there is one.
func take_out(pounds: int) -> void:
	var at := balls.find(pounds)
	if at >= 0:
		_set_ball(at, 0)


## Sends a ball up after `wait` seconds.
func deliver(pounds: int, wait: float) -> void:
	_coming.append({"pounds": pounds, "wait": wait, "node": null, "to": -1, "along": 0.0})
	set_process(true)


func _place(i: int) -> Vector3:
	return Vector3(-0.122 if i % 2 == 0 else 0.122, 0.645, 0.56 - (i / 2) * 0.226)


func _set_ball(i: int, pounds: int) -> void:
	balls[i] = pounds
	if _shown[i] != null:
		_shown[i].queue_free()
		_shown[i] = null
	_handles[i].enabled = pounds > 0
	_handles[i].collision_layer = Interactable.LAYER if pounds > 0 else 0
	if pounds > 0:
		_handles[i].prompt = "Take the %d lb ball" % pounds
		_shown[i] = _make_ball(pounds, i)
		_shown[i].position = _place(i)


func _make_ball(pounds: int, luck: int) -> Node3D:
	var skin := BowlingBall.look(pounds)
	skin.rotation = Vector3(0.35 + 0.3 * sin(luck * 2.1), luck * 1.3, 0.2 * cos(luck * 3.7))
	add_child(skin)
	return skin


func _pick_up(player: Player, i: int) -> void:
	if balls[i] == 0:
		return
	var pounds := balls[i]
	var old := Hands.of(player).item
	_set_ball(i, 0)
	if BowlingBall.weight(old) > 0: # Swap, rather than dropping one on a foot.
		_set_ball(i, BowlingBall.weight(old))
		Hands.of(player).discard()
	Hands.of(player).take(BowlingBall.new(pounds))
	sound("bowling_clack", _place(i), -10.0, randf_range(0.9, 1.1))


func _put_back(player: Player) -> void:
	var pounds := BowlingBall.weight(Hands.of(player).item)
	var free := balls.find(0)
	if pounds > 0 and free >= 0:
		Hands.of(player).discard()
		_set_ball(free, pounds)
		sound("bowling_clack", _place(free), -8.0)


func _build_dryer() -> void:
	var at := Vector3(0, 0.965, -0.36)
	for i: int in 5:
		box(Vector3(0.15, 0.007, 0.012), at + Vector3(0, -0.032 + i * 0.016, 0.022), "#2a2826 r0.5")
	words("DRY HANDS", 0.022, at + Vector3(0, 0.085, 0.043), Color("efe2c6"), "sign")
	for x: float in [-0.045, 0.045]:
		var ribbon := pivot(at + Vector3(x, 0.03, 0.032))
		box(Vector3(0.014, 0.1, 0.0015), Vector3(0, -0.05, 0), "#d4622a r0.6" if x < 0 else "#d9a030 r0.6", ribbon)
		_ribbons.append(ribbon)
	handle("Dry your hands", Vector3(0.36, 0.24, 0.16), at + Vector3(0, 0, 0.02), func(_player: Player) -> void:
		_blowing = 0.0 if _blowing > 0.5 else 6.0
		sound("click", at, -6.0)
		_blower.play()
		set_process(true))


func _process(delta: float) -> void:
	_clock += delta
	if _blowing > 0.0:
		_blowing = maxf(_blowing - delta, 0.0)
		_blower.pitch_scale = 0.55 + 0.45 * clampf(_blowing * 1.5, 0.0, 1.0)
		if _blowing <= 0.0:
			_blower.stop()
	var lift := clampf(_blowing * 1.5, 0.0, 1.0)
	for i: int in _ribbons.size():
		_ribbons[i].rotation.x = -lift * (1.25 + 0.2 * sin(_clock * 31.0 + i * 2.0))
		_ribbons[i].rotation.z = lift * 0.25 * sin(_clock * 23.0 + i * 4.0)
	for one: Dictionary in _coming.duplicate():
		_bring(one, delta)
	if haunted:
		_haunt_in -= delta
		if _haunt_in <= 0.0:
			_haunt()
	if _blowing <= 0.0 and _coming.is_empty() and not haunted:
		set_process(false)


func _bring(one: Dictionary, delta: float) -> void:
	one.wait -= delta
	if one.wait < 1.6 and not _rumble.playing:
		_rumble.play()
	if one.wait > 0.0:
		return
	if one.node == null:
		one.to = balls.find(0)
		if one.to < 0: # The rack is full, so it stays below.
			_coming.erase(one)
			_rumble.stop()
			return
		balls[one.to] = -1 # Kept for it.
		one.node = _make_ball(one.pounds, one.to)
		(one.node as Node3D).position = MOUTH - Vector3(0, 0.12, 0.1)
		sound("bowling_return", MOUTH, -6.0)
	var to := _place(one.to)
	one.along += delta * 0.55
	# Up out of the hood, then rolling along to its place.
	var way := smoothstep(0.0, 1.0, minf(one.along, 1.0))
	var at := (MOUTH - Vector3(0, 0.12, 0.1)).lerp(Vector3(to.x, 0.645, MOUTH.z), minf(way * 4.0, 1.0))
	at.z = lerpf(at.z, to.z, way)
	var node := one.node as Node3D
	var rolled := at.z - node.position.z
	node.position = at
	node.rotate_x(rolled / BowlingPlay.BALL)
	if one.along >= 1.0:
		node.queue_free()
		_coming.erase(one)
		_set_ball(one.to, one.pounds)
		sound("bowling_clack", to, -6.0, randf_range(0.9, 1.05))
		if _coming.is_empty():
			_rumble.stop()


## Only when the player is near enough to hear it and is looking elsewhere.
func _haunt() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var way := global_position - camera.global_position
	if way.length() < 3.0 or way.length() > 22.0 or (-camera.global_basis.z).dot(way.normalized()) > 0.2 or not _coming.is_empty():
		_haunt_in = 2.0
		return
	_haunt_in = randf_range(900.0, 1800.0)
	if balls.find(0) < 0:
		_set_ball(7, 0)
	deliver(11, 1.6)
