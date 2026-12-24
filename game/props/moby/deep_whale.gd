class_name MobyDeepWhale
extends Prop
## Moby Dick, at rest over the bed. He breathes and sways and nobody ever sees
## him go anywhere, but when no part of him has been in view he may be somewhere
## else, facing another way, nearer, or not there. The origin is the plan's.
##
## His places are in POSES. Each keeps clear of the elevator, the stairs and
## the ways between rooms, and where one runs into a wall the dark has the rest.

const SIZE := 0.78 # He is 24 m long as sculpted.
const HANGS := 2.6 # Puts his eye level with the player's
## Where the middle of him is, the way he faces (0 is north, 90 west) and how he bends.
const POSES: Dictionary[String, Dictionary] = {
	"west": {"at": Vector3(1.2, HANGS, 12.7), "yaw": 90.0, "bend": -0.012, "arch": 0.0},
	"east": {"at": Vector3(-0.6, HANGS, 12.6), "yaw": -90.0, "bend": 0.012, "arch": 0.0},
	"near": {"at": Vector3(2.2, HANGS + 0.05, 11.7), "yaw": 81.0, "bend": -0.03, "arch": 0.006},
	"facing": {"at": Vector3(3.0, HANGS, 18.0), "yaw": 0.0, "bend": 0.0, "arch": 0.0},
	"aside": {"at": Vector3(-7.2, HANGS + 0.1, 17.4), "yaw": -14.0, "bend": 0.0, "arch": 0.0},
	"leaving": {"at": Vector3(-1.6, HANGS + 0.5, 21.6), "yaw": 180.0, "bend": 0.0, "arch": -0.01},
	"gone": {},
}
## Boxes that are solid: size and middle, in his own measure.
const SOLID: Array[Array] = [
	[Vector3(3.0, 3.9, 7.2), Vector3(0, 0.2, -6.4)], [Vector3(4.2, 4.6, 7.6), Vector3(0, 0, 1.0)], [Vector3(2.0, 3.2, 3.8), Vector3(0, 0.2, 6.6)],
]
const FIRST := "west"
const STAYS := Vector2(28.0, 70.0)
const CLEAR := 1.6 # Metres he keeps from the player's body when he comes
const NOTICES := 4.6 # How near his eye anyone must stand
const TOO_SMALL := 0.02

var pose := FIRST
var met := false # He has looked at the player.
var touched := false

var him: Node3D
var whale: MobyChaseWhale

var _body: StaticBody3D
var _palms: Array[Interactable] = []
var _age := 0.0
var _wait := STAYS.x
var _next := "" # Where he would like to be
var _lid := 0.85
var _gaze := Vector2.ZERO
var _voice: AudioStreamPlayer3D
var _rumbling := false
var _hush := 0.0


func _ready() -> void:
	him = pivot(Vector3.ZERO)
	him.name = "Him"
	whale = MobyChaseWhale.make()
	whale.scale = Vector3.ONE * SIZE
	him.add_child(whale)
	whale.body.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	whale.body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	MobyDeep.take(whale.skin, "whale")
	whale.beat_size = 0.32
	whale.jaw = 0.05
	_body = StaticBody3D.new()
	him.add_child(_body)
	for box_: Array in SOLID:
		Blocks.add_shape(_body, "Solid", (box_[0] as Vector3) * SIZE, (box_[1] as Vector3) * SIZE)
	for side: float in [-1.0, 1.0]:
		_palms.append(handle("Lay a hand on him", Vector3(0.3, 2.0, 2.2), Vector3(side * 1.85, -0.9, -4.2) * SIZE, _touch, him))
	_voice = loop("loop_moby_deep_whale", Vector3(0, 0, -3) * SIZE, -80.0, 16.0, him)
	_voice.volume_linear = 0.0
	_go(FIRST)
	remember()
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var ship := Pequod.of(self)
	if ship != null:
		ship.news.connect(_hear)


func _hear(what: StringName, about: Dictionary) -> void:
	match what:
		&"line_hauled": # He comes to see who it is.
			want("facing" if int(about.get("times", 1)) % 2 == 1 else "near")
		&"rang":
			if about.get("bell") == "deep":
				_answer.call_deferred()
		&"lowered": # He is wanted elsewhere.
			want("gone")
		&"returned":
			want(["west", "east"].pick_random())


## Asks him to be somewhere the next time nobody looks.
func want(where: String) -> void:
	_next = where
	_wait = minf(_wait, 1.0)


## He hears the bell, and after a while says so.
func _answer() -> void:
	await get_tree().create_timer(3.2).timeout
	if is_inside_tree() and is_here():
		sound("moby_deep_clicks", him.position, -3.0)


func is_here() -> bool:
	return pose != "gone"


## Points on the outside of him in a pose, for asking who can see them.
func outline(which: String) -> Array[Vector3]:
	var points: Array[Vector3] = []
	if which == "gone":
		return points
	var place := _place(which)
	for z: float in [-9.6, -6.0, -2.4, 1.5, 5.0, 8.5, 12.4]:
		var wide := 1.7 if z < 3.0 else (1.0 if z < 9.0 else 2.6)
		for side: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var tall := 2.0 if z < 6.0 else 0.6
			var point := place * (Vector3(side.x * wide, side.y * tall, z) * SIZE)
			if absf(point.x) < 19.5 and point.z < 14.6:
				points.append(to_global(point))
	return points


func _place(which: String) -> Transform3D:
	var plan := POSES[which]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(plan.yaw)), plan.at)


## Moves him if nobody can see him go or come, and he would not land on anyone.
func slip(to: String) -> bool:
	var ship := Pequod.of(self)
	var player := MobyDeep.player_near(self)
	if to == pose:
		return true
	if ship != null and (ship.is_any_watched(outline(pose)) or ship.is_any_watched(outline(to))):
		return false
	if player != null and to != "gone" and not _is_clear(to, to_local(player.global_position)):
		return false
	_go(to)
	if ship != null:
		ship.tell(&"whale_moved", {"to": to, "at": him.global_position} if to != "gone" else {"to": to})
	return true


func _is_clear(which: String, at: Vector3) -> bool:
	if at.y > 5.0:
		return true
	var near := _place(which).affine_inverse() * at
	for box_: Array in SOLID:
		var half := (box_[0] as Vector3) * SIZE / 2.0
		var off := (near - (box_[1] as Vector3) * SIZE).abs() - half
		if maxf(off.x, 0.0) < CLEAR and maxf(off.z, 0.0) < CLEAR:
			return false
	return true


func _go(to: String) -> void:
	pose = to
	him.visible = is_here()
	for palm: Interactable in _palms:
		palm.enabled = is_here()
	for shape: Node in _body.get_children():
		(shape as CollisionShape3D).disabled = not is_here()
	if is_here():
		him.transform = _place(to)
		whale.bend = POSES[to].bend
		whale.arch = POSES[to].arch
	_lid = 0.85


func _touch(_player: Player) -> void:
	sound("moby_deep_breath", him.position, 0.0)
	_hush = 5.0
	if not touched:
		touched = true
		Captions.say(self, "He is warm.", 3.5)
	_wait = minf(_wait, 6.0) # And that is as much as he will have.
	_next = "leaving"


func _process(delta: float) -> void:
	var player := MobyDeep.player_near(self)
	if player == null:
		return
	var at := to_local(player.global_position)
	var near := at.y < 5.0
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.5
		_try_to_leave()
	if not near or not is_here():
		_mutter(delta, player, 0.0)
		return
	_age += delta
	whale.swim(delta, 0.055)
	whale.skin.set_shader_parameter(&"breath", 0.5 + 0.5 * sin(_age * 0.62) * (0.2 if _hush > 0.0 else 1.0))
	_hush = maxf(_hush - delta, 0.0)
	var plan := _place(pose)
	him.position = plan.origin + Vector3(sin(_age * 0.19) * 0.05, sin(_age * 0.31) * 0.06, 0)
	him.basis = plan.basis * Basis.from_euler(Vector3(sin(_age * 0.23) * 0.006, sin(_age * 0.17) * 0.008, sin(_age * 0.27) * 0.012))
	_watch(delta, player)


func _try_to_leave() -> void:
	var to := _next
	if to.is_empty():
		var others := POSES.keys().filter(func(one: String) -> bool: return one != pose)
		to = others.pick_random()
	if slip(to):
		_next = ""
		_wait = randf_range(STAYS.x, STAYS.y) * (0.5 if to == "gone" else 1.0)


## His near eye opens on whoever stands by it, and follows them.
func _watch(delta: float, player: Player) -> void:
	var head := player.global_position + Vector3.UP * 1.6
	var side := 1.0 if (him.global_transform.affine_inverse() * head).x > 0.0 else -1.0
	var eye := him.to_global(MobyChaseWhale.EYE * Vector3(side, 1, 1) * SIZE)
	var to := him.global_basis.inverse() * (head - eye)
	var out := to.x * side
	var away := to.length()
	var sees := away < NOTICES and out > 0.12 * away
	_lid = move_toward(_lid, 0.08 if sees else 0.85, delta * (0.45 if sees else 0.2))
	if fmod(_age, 7.3) < 0.28 and _lid < 0.5: # A slow blink
		whale.skin.set_shader_parameter(&"lid", 0.9)
	else:
		whale.skin.set_shader_parameter(&"lid", _lid)
	var way := to / maxf(away, 0.01)
	_gaze = _gaze.lerp(Vector2(-way.z, way.y).limit_length(0.8) if sees else Vector2.ZERO, 1.0 - exp(-delta * 2.2))
	whale.skin.set_shader_parameter(&"gaze", _gaze)
	if sees and _lid < 0.3 and not met:
		met = true
		Pequod.enter(self, "deep")
	_mutter(delta, player, clampf(1.6 - away / NOTICES, 0.0, 1.0) if away < NOTICES * 1.6 else 0.0)


## A sound felt more than heard.
func _mutter(delta: float, player: Player, loud: float) -> void:
	var now := move_toward(_voice.volume_linear, loud, delta * 0.35)
	if now > 0.0 and not _voice.playing:
		_voice.play()
	elif now <= 0.0 and _voice.playing:
		_voice.stop()
	_voice.volume_linear = now
	if now > TOO_SMALL:
		player.rumble = now * 0.0016
		_rumbling = true
	elif _rumbling:
		player.rumble = 0.0
		_rumbling = false


func is_awake() -> bool:
	return _lid < 0.4


func capture() -> Dictionary:
	return {"pose": pose, "met": met, "touched": touched}


func restore(state: Dictionary) -> void:
	met = bool(state.get("met", false))
	touched = bool(state.get("touched", false))
	var was := String(state.get("pose", FIRST))
	_go(was if POSES.has(was) else FIRST)


func _exit_tree() -> void:
	if _rumbling:
		var player := MobyDeep.player_near(self) if is_inside_tree() else null
		if player != null:
			player.rumble = 0.0
