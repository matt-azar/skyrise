extends Prop
## The watchman's desk. The middle drawer is locked, and its key is in the cabinet.

const SHUT := 0.335

var unlocked := false
var is_open := false

var _drawer: Node3D
var _pull: Interactable
var _letter: Document


func _ready() -> void:
	remember()
	_drawer = pivot(Vector3(-0.33, 0.672, SHUT))
	rounded(Vector3(0.84, 0.088, 0.018), 0.005, Vector3.ZERO, "office80_oak", _drawer)
	rounded(Vector3(0.16, 0.014, 0.022), 0.005, Vector3(0, -0.012, 0.018), "#b08d57 r0.3 m0.9", _drawer)
	cylinder(0.009, 0.004, Vector3(0, 0.022, 0.01), "#b08d57 r0.3 m0.9", _drawer).rotation.x = PI / 2.0
	box(Vector3(0.78, 0.008, 0.5), Vector3(0, -0.036, -0.26), "#a87c4f r0.7", _drawer)
	_pull = handle("Open the drawer", Vector3(0.84, 0.1, 0.06), Vector3(0, 0, 0.01), _use, _drawer)
	_pull.name = "Pull"
	for i: int in 2:
		handle("Open the drawer", Vector3(0.4, 0.25, 0.05), Vector3(0.54, 0.175 + i * 0.27, 0.335), func(_player: Player) -> void:
			sound("drawer_open", Vector3(0.54, 0.3, 0.3), -9.0)
			Captions.say(self, ["Spare paper discs, still in their wrapper. Each one has a small gap printed in it.", "Eleven flashlight batteries. Ten are dead. They look the same."][i])).name = "Side%d" % i


func _use(_player: Player) -> void:
	if not unlocked:
		if not Hands.has(self, "desk_key"):
			sound("security_watch_lock", _drawer.position, -8.0, 0.8)
			Captions.say(self, "Locked. The key cabinet has a hook for the desk.")
			return
		unlocked = true
		sound("security_watch_lock", _drawer.position, -4.0)
	_slide(not is_open)


func _slide(out: bool, instant := false) -> void:
	is_open = out
	_pull.prompt = "Close the drawer" if out else "Open the drawer"
	if out and _letter == null:
		_letter = Document.new()
		_letter.text = "security_watch/drawer"
		_letter.name = "Letter"
		_letter.position = Vector3(-0.1, -0.028, -0.16)
		_letter.rotation.y = 0.15
		_drawer.add_child(_letter)
		box(Vector3(0.07, 0.02, 0.11), Vector3(0.2, -0.022, -0.15), "#7a2a22 r0.6", _drawer).rotation.y = -0.3
		Blocks.light_from_probes(_drawer)
	if _letter != null:
		_letter.enabled = out
	var z := SHUT + (0.32 if out else 0.0)
	if instant:
		_drawer.position.z = z
		return
	sound("drawer_open" if out else "drawer_close", _drawer.position, -8.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_drawer, "position:z", z, 0.35)


func capture() -> Dictionary:
	return {"unlocked": unlocked, "open": is_open}


func restore(state: Dictionary) -> void:
	unlocked = bool(state.get("unlocked", false))
	_slide(unlocked and bool(state.get("open", false)), true)
