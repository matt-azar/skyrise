extends Prop
## The cupboard behind the desk. Its fourth door is lost property, and has a
## lock. The key hangs on the rack beside it.

const X := 0.688
const KEY := "gym_key:1"

var unlocked := false
var is_open := false
var watch_gone := false

var _door: Node3D
var _handle: Interactable
var _watch: Node3D
var _things: Array[Interactable] = []


func _ready() -> void:
	remember()
	_door = pivot(Vector3(X - 0.335, 0.42, 0.2))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.67, 0.68, 0.018), 0.006, Vector3(0.335, 0, 0), GymClub.YELLOW)
	made.rounded(Vector3(0.02, 0.16, 0.02), 0.008, Vector3(0.605, 0.16, 0.018), GymReception.CHROME)
	made.cylinder(0.014, 0.008, Vector3(0.605, 0.03, 0.01), GymReception.CHROME, Vector3(90, 0, 0))
	made.box(Vector3(0.003, 0.011, 0.002), Vector3(0.605, 0.029, 0.0145), GymClub.INK)
	made.text("LOST PROPERTY", 0.045, Vector3(0.3, 0.27, 0.0095), GymClub.INK, "round")
	part(made.build(), Vector3.ZERO, _door)
	_handle = handle("Open lost property", Vector3(0.68, 0.7, 0.05), Vector3(0.335, 0, 0.0), _use, _door)
	var inside := BowlingAssembly.new()
	inside.box(Vector3(0.64, 0.012, 0.3), Vector3(X, 0.42, 0.02), GymClub.WHITE)
	inside.box(Vector3(0.3, 0.13, 0.24), Vector3(X - 0.13, 0.15, 0.03), "#c39a63 r0.95")
	for i: int in 11: # Left socks
		inside.rounded(Vector3(0.05, 0.03, 0.15), 0.014, Vector3(X - 0.235 + (i % 5) * 0.052, 0.225 + (i / 5) * 0.022, 0.03 + (i % 3) * 0.015), [GymClub.WHITE, GymClub.ORANGE, GymClub.SKY, GymClub.INK][i % 4], Vector3(0, i * 23.0, 0))
	inside.rounded(Vector3(0.1, 0.09, 0.26), 0.035, Vector3(X + 0.13, 0.125, 0.03), "#5e3a22 r0.5")
	inside.rounded(Vector3(0.1, 0.09, 0.26), 0.035, Vector3(X + 0.25, 0.125, 0.04), "#5e3a22 r0.5", Vector3(0, 9, 0))
	inside.ball(Vector3(0.2, 0.1, 0.2), Vector3(X + 0.17, 0.475, 0.02), GymClub.COBALT) # A swimming cap
	inside.ball(Vector3.ONE * 0.075, Vector3(X - 0.05, 0.464, -0.02), GymClub.YELLOW)
	part(inside.build(), Vector3.ZERO)
	_watch = pivot(Vector3(X - 0.2, 0.427, 0.08))
	part(_watch_mesh(), Vector3.ZERO, _watch)
	_things.append(handle("Look at the socks", Vector3(0.3, 0.2, 0.2), Vector3(X - 0.13, 0.19, 0.08), func(_player: Player) -> void: Captions.say(self, "There are eleven socks. None of them match.")))
	_things.append(handle("Look at the shoes", Vector3(0.26, 0.14, 0.2), Vector3(X + 0.18, 0.15, 0.08), func(_player: Player) -> void: Captions.say(self, "Brown shoes, size 9.")))
	_things.append(handle("Take the watch", Vector3(0.16, 0.09, 0.14), Vector3(X - 0.2, 0.45, 0.08), _take_watch))
	_things.append(handle("Look at the swimming cap", Vector3(0.22, 0.13, 0.2), Vector3(X + 0.17, 0.48, 0.05), func(_player: Player) -> void: Captions.say(self, "It is a white rubber cap.")))
	_set_open(false, true)


func capture() -> Variant:
	return [unlocked, is_open, watch_gone]


func restore(state: Variant) -> void:
	unlocked = bool(state[0])
	watch_gone = bool(state[2])
	_watch.visible = not watch_gone
	_set_open(bool(state[1]), true)


func _use(_player: Player) -> void:
	if not unlocked and not Hands.has(self, KEY):
		sound("mailbox_locked", _door.position, -8.0)
		Captions.say(self, "It is locked. The key is on the rack.")
		return
	if not unlocked:
		unlocked = true
		sound("gym_reception_keys", _door.position, -8.0)
	_set_open(not is_open)


func _set_open(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close lost property" if now else "Open lost property"
	for thing: Interactable in _things:
		thing.enabled = now
	_things[2].enabled = now and not watch_gone
	var turn := -1.9 if now else 0.0
	if instant:
		_door.rotation.y = turn
		return
	sound("cupboard_open" if now else "cupboard_close", _door.position, -8.0)
	create_tween().tween_property(_door, "rotation:y", turn, 0.45).set_trans(Tween.TRANS_SINE)


func _take_watch(player: Player) -> void:
	watch_gone = true
	_watch.hide()
	_things[2].enabled = false
	var watch := Held.new(&"gym_watch", "Gold watch", Vector3(0.05, 0.02, 0.1))
	watch.pose = Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.08, -0.1, -0.3))
	part(_watch_mesh(), Vector3.ZERO, watch)
	watch.verb = "Tell the time"
	watch.on_use = func(by: Player) -> void: Captions.say(by, "It says %s. It is a minute slow." % GymReception.clock(-1))
	Hands.of(player).take(watch)


func _watch_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.cylinder(0.018, 0.007, Vector3(0, 0.005, 0), "#c9a24a r0.25 m0.9")
	made.cylinder(0.0155, 0.0005, Vector3(0, 0.0088, 0), GymClub.WHITE)
	made.box(Vector3(0.0012, 0.0004, 0.009), Vector3(0.002, 0.0093, -0.003), GymClub.INK, Vector3(0, -35, 0))
	made.box(Vector3(0.0009, 0.0004, 0.013), Vector3(0, 0.0095, -0.006), GymClub.INK)
	for side: float in [-1.0, 1.0]:
		made.rounded(Vector3(0.017, 0.003, 0.05), 0.0013, Vector3(0, 0.003, side * 0.04), "#5e3a22 r0.6")
	return made.build()
