class_name RestCellarLockers
extends Prop
## The staff's lockers, one each and one over. Every door opens on something of theirs.

const WIDE := 0.36
const OWNERS: Array[Array] = [
	["Anselme", "Nine identical waistcoats and a ruler in a velvet case."],
	["Odile", "A clean apron. Under it, a clean apron."],
	["Lucien", "A corkscrew, a spare corkscrew, and a photograph of a bottle."],
	["Bettine", "Whisks. A sign that says SHH. A smaller sign that says shh."],
	["Gaspard", "An oilskin, still wet. It hasn't rained in here."],
	["Rose", "Every button anybody lost, each in its own envelope."],
	["", "Empty. The hanger is swinging."],
]

var open: Array[bool] = []

var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _hanger: Node3D


func _ready() -> void:
	remember()
	for i: int in OWNERS.size():
		open.append(false)
		var x := (i - (OWNERS.size() - 1) / 2.0) * WIDE
		var door := pivot(Vector3(x - WIDE / 2.0 + 0.012, 0.96, 0.225))
		rounded(Vector3(WIDE - 0.024, 1.66, 0.02), 0.005, Vector3(WIDE / 2.0 - 0.012, 0, 0), "#1c5257 r0.5", door)
		for slot: int in 4:
			box(Vector3(0.17, 0.008, 0.003), Vector3(WIDE / 2.0 - 0.012, 0.62 - slot * 0.03, 0.0105), "#0c2426 r0.9", door)
		ball(0.013, Vector3(WIDE - 0.06, 0.0, 0.02), "#b08a45 r0.34 m0.85", door)
		if not String(OWNERS[i][0]).is_empty():
			rounded(Vector3(0.17, 0.045, 0.004), 0.002, Vector3(WIDE / 2.0 - 0.012, 0.42, 0.012), "#b08a45 r0.34 m0.85", door)
			words(OWNERS[i][0], 0.034, Vector3(WIDE / 2.0 - 0.012, 0.42, 0.0148), Color("1d1a18"), "serif", door).visibility_range_end = 9.0
		_doors.append(door)
		_handles.append(handle("", Vector3(WIDE - 0.03, 1.6, 0.05), Vector3(WIDE / 2.0 - 0.012, 0, 0.01), func(_player: Player) -> void: _swing(i, not open[i]), door))
		_fill(i, x)
		_swing(i, false, true)


func _fill(which: int, x: float) -> void:
	var hook := pivot(Vector3(x, 1.62, -0.02))
	tube([Vector3(0, 0.03, 0), Vector3(0.014, 0.018, 0), Vector3(0, 0, 0), Vector3(-0.12, -0.05, 0), Vector3(0.12, -0.05, 0), Vector3(0, 0, 0)] as Array[Vector3], 0.004, "#8a6a44 r0.7", hook)
	if which == OWNERS.size() - 1:
		_hanger = hook
		return
	var cloth: String = ["#1d1a18 r0.95", "#f3efe4 r0.95", "#2a2a3a r0.95", "#e8c9c4 r0.95", "#c08a2a r0.5", "#4b2440 r0.95"][which]
	var coat := RestCellarThings.turned(hook, [Vector2(0.1, -0.78), Vector2(0.105, -0.76), Vector2(0.095, -0.4), Vector2(0.1, -0.12), Vector2(0.06, -0.05), Vector2(0.015, -0.03), Vector2(0, -0.028)], cloth)
	coat.scale.z = 0.5
	var shelf := Vector3(x, 0.17, 0.0)
	match which:
		0:
			box(Vector3(0.26, 0.03, 0.06), shelf + Vector3(0, 0.015, 0.08), "#14565c r0.9")
		2:
			RestCellarThings.bottle(pivot(shelf))
		3:
			tube([shelf + Vector3(0.05, 0, 0.05), shelf + Vector3(0.05, 0.2, 0.02)] as Array[Vector3], 0.009, "#c9c8c2 r0.22 m0.95")
		4:
			for side: float in [-0.06, 0.06]:
				rounded(Vector3(0.09, 0.26, 0.12), 0.03, shelf + Vector3(side, 0.13, 0.0), "#20262a r0.35")
		5:
			box(Vector3(0.22, 0.12, 0.16), shelf + Vector3(0, 0.06, 0.03), "#d9ceb0 r0.9")


func _swing(which: int, now: bool, instant := false) -> void:
	open[which] = now
	var whose := String(OWNERS[which][0])
	_handles[which].prompt = ("Close " if now else "Open ") + ("%s's locker" % whose if not whose.is_empty() else "the locker with no name")
	var turn := -1.8 if now else 0.0
	if instant:
		_doors[which].rotation.y = turn
		return
	sound("school_locker_open" if now else "school_locker_close", _doors[which].position, -12.0)
	create_tween().tween_property(_doors[which], ^"rotation:y", turn, 0.4).set_trans(Tween.TRANS_SINE)
	if now:
		Captions.say(self, OWNERS[which][1])
		if whose.is_empty():
			var sway := create_tween().set_trans(Tween.TRANS_SINE)
			for i: int in 8:
				sway.tween_property(_hanger, ^"rotation:x", 0.35 * (1.0 if i % 2 == 0 else -1.0) * (1.0 - i / 8.0), 0.45)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), OWNERS.size()):
		_swing(i, bool((state as Array)[i]), true)
