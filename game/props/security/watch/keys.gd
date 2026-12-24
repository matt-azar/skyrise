extends Prop
## The key cabinet. Every hook has a tag, one hook has only a tag, and one key
## fits the desk.

const TAGS: Array[String] = ["ROOF", "ROOF?", "YARD", "TAPES", "SWITCHES", "LOCKERS", "KITCHEN", "DESK", "CELL 41", "CELL 42", "ELEVATOR", "IVY",
		"WARDEN", "SPARE", "SPARE'S SPARE", "BASEMENT", "33", "13½", "MAIL", "GATE"]
const LOOKS := {"ROOF": "The roof key. It is warm.", "ROOF?": "Somebody was not sure either.", "ELEVATOR": "The elevator has no keyhole. The key is worn smooth.",
		"13½": "Half a key.", "33": "Heavy, and very clean.", "WARDEN": "Copied from a copy. The Warden has the copy.", "BASEMENT": "A tag, and a long, rusty key. It goes back on its hook.",
		"GATE": "It is stamped DO NOT DUPLICATE. So is the one behind it."}
const DESK := 7
const IVY := 11

var is_open := false

var _door: Node3D
var _handle: Interactable
var _hooks: Array[Interactable] = []
var _keys: Array[Node3D] = []


func _ready() -> void:
	remember()
	for i: int in TAGS.size():
		var at := Vector3(-0.3 + (i % 5) * 0.15, 1.72 - (i / 5) * 0.155, 0.03)
		cylinder(0.004, 0.03, at, "brass").rotation.x = PI / 2.0
		box(Vector3(0.11, 0.026, 0.002), at + Vector3(0, 0.032, -0.006), "#e8e2cc r0.8")
		words(TAGS[i], 0.015, at + Vector3(0, 0.032, -0.0045), Color("26241f"), "typed")
		var key := pivot(at + Vector3(0, 0, 0.008))
		_keys.append(key)
		if i != IVY:
			_draw_key(key, i)
		var hook := handle("Look at key: " + TAGS[i].capitalize(), Vector3(0.14, 0.14, 0.05), at + Vector3(0, -0.025, 0.02), _look.bind(i))
		hook.name = "Hook%d" % i
		_hooks.append(hook)
	_door = pivot(Vector3(-0.4, 1.47, 0.112))
	rounded(Vector3(0.8, 0.7, 0.016), 0.004, Vector3(0.4, 0, 0), "#4a5f57 r0.5", _door)
	words("KEYS", 0.07, Vector3(0.4, 0.2, 0.01), Color("e0a040"), "sign", _door)
	words("SIGN FOR IT. BRING IT BACK.", 0.022, Vector3(0.4, 0.12, 0.01), Color("d9d0b6"), "sign", _door)
	rounded(Vector3(0.02, 0.08, 0.025), 0.006, Vector3(0.74, 0, 0.018), "brass", _door)
	_handle = handle("", Vector3(0.8, 0.7, 0.05), Vector3(0.4, 0, 0.01), func(_player: Player) -> void: _swing(not is_open), _door)
	_handle.name = "Door"
	_swing(false, true)
	FloorManager.when_complete(_show_desk_key)


static func _draw_key(parent: Node3D, i: int) -> void:
	var metal := "brass" if i % 3 else "#8d968f r0.35 m0.8"
	var bow := TorusMesh.new()
	bow.inner_radius = 0.008
	bow.outer_radius = 0.014
	bow.rings = 14
	bow.ring_segments = 6
	bow.material = Blocks.material(metal)
	for piece: Array in [[bow, Vector3(0, -0.012, 0), PI / 2.0], [Blocks.box_mesh(Vector3(0.005, 0.045 + (i % 4) * 0.006, 0.004), metal), Vector3(0, -0.045, 0), 0.0],
			[Blocks.box_mesh(Vector3(0.013, 0.01, 0.003), metal), Vector3(0.007, -0.06, 0), 0.0]]:
		var node := MeshInstance3D.new()
		node.mesh = piece[0] as Mesh
		node.position = piece[1] as Vector3
		node.rotation.x = piece[2]
		node.visibility_range_end = 8.0
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		parent.add_child(node)


func _look(player: Player, i: int) -> void:
	sound("security_watch_hook", _hooks[i].position, -10.0, randf_range(1.0, 1.2))
	if i == DESK:
		if Hands.has(self, "desk_key"):
			Hands.of(player).discard()
		elif _keys[i].visible:
			var key := Held.new(&"desk_key", "Desk key", Vector3(0.05, 0.09, 0.02))
			var body := Node3D.new()
			body.position.y = 0.08
			key.add_child(body)
			_draw_key(body, i)
			key.pose = Transform3D(Basis.from_euler(Vector3(-0.3, 0.4, 0.3)), Vector3(0.14, -0.2, -0.32))
			Hands.of(player).take(key)
		else:
			Captions.say(self, "The desk key is out.")
		_show_desk_key()
	elif i == IVY:
		Captions.say(self, "No key. The hook is polished from use.")
	else:
		Captions.say(self, String(LOOKS.get(TAGS[i], "It fits something. It goes back on its hook.")))


func _show_desk_key() -> void:
	if is_inside_tree():
		_keys[DESK].visible = not Hands.has(self, "desk_key")
		_hooks[DESK].prompt = "Take the desk key" if _keys[DESK].visible else "Hang the desk key back"


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the key cabinet" if now else "Open the key cabinet"
	for hook: Interactable in _hooks:
		hook.enabled = now
		hook.collision_layer = Interactable.LAYER if now else 0
	var turn := -1.9 if now else 0.0
	if instant:
		_door.rotation.y = turn
		return
	sound("door_open" if now else "door_close", _door.position, -14.0, 1.5)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", turn, 0.45)


func capture() -> Dictionary:
	return {"open": is_open}


func restore(state: Dictionary) -> void:
	_swing(bool(state.get("open", false)), true)
