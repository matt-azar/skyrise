extends Prop
## The trophy case. It is not locked, and one of them comes out.

const DOOR := Vector2(1.7, 1.2)
const AWARDS: Array[Array] = [ # Middle of its handle, and what is engraved.
	[Vector3(-0.6, 1.62, 0.02), "GOLDEN EAR.  Best use of silence, nine years running."],
	[Vector3(0.0, 1.62, 0.02), "THE TALL MAST.  For reaching a ship that had not been built yet."],
	[Vector3(0.6, 1.62, 0.02), "SECOND PLACE, WEATHER.  Sunny. (It was predicted.)"],
	[Vector3(-0.6, 1.04, 0.02), "BOWLING, INTERSTATION LEAGUE.  Halflight 1, Everybody Else 0."],
	[Vector3(0.6, 1.04, 0.02), "MOST LISTENERS, UNEXPLAINED.  Awarded annually, by nobody we could find."],
]
const PLACE := Vector3(0, 0.862, 0.0)

var is_open := false
var taken := false

var _hinge: Node3D
var _handle: Interactable
var _inside: Array[Interactable] = []
var _statue: Node3D
var _slot: Interactable


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(-DOOR.x / 2.0, 1.42, 0.2))
	var middle := Vector3(DOOR.x / 2.0, 0, 0)
	box(Vector3(DOOR.x - 0.1, DOOR.y - 0.1, 0.006), middle, "#a8c0bc r0.05 a0.05", _hinge)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(DOOR.x, 0.055, 0.024), 0.005, middle + Vector3(0, side * (DOOR.y / 2.0 - 0.027), 0), "#4a2a18 r0.4", _hinge)
		rounded(Vector3(0.055, DOOR.y, 0.024), 0.005, middle + Vector3(side * (DOOR.x / 2.0 - 0.027), 0, 0), "#4a2a18 r0.4", _hinge)
	rounded(Vector3(0.014, 0.12, 0.02), 0.005, Vector3(DOOR.x - 0.03, 0, 0.022), "#c9a45a r0.3 m0.85", _hinge)
	_handle = handle("", Vector3(DOOR.x, DOOR.y, 0.04), middle, func(_player: Player) -> void: _swing(not is_open), _hinge)
	for award: Array in AWARDS:
		_inside.append(handle("Read the engraving", Vector3(0.3, 0.38, 0.24), award[0], func(_player: Player) -> void: Captions.say(self, award[1], 5.0)))
	_statue = _make_statue(self)
	_statue.position = PLACE
	_slot = handle("Take the award", Vector3(0.24, 0.36, 0.24), PLACE + Vector3(0, 0.14, 0), _take)
	_inside.append(_slot)
	_swing(false, true)


func capture() -> Variant:
	return {"open": is_open, "taken": taken}


func restore(state: Variant) -> void:
	_swing(bool(state.open), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the case" if now else "Open the case"
	for inner: Interactable in _inside:
		inner.enabled = now
	var goal := deg_to_rad(-112.0) if now else 0.0
	if instant:
		_hinge.rotation.y = goal
	else:
		sound("door_open" if now else "door_close", Vector3(0, 1.4, 0.2), -14.0, 1.4)
		create_tween().tween_property(_hinge, "rotation:y", goal, 0.6).set_trans(Tween.TRANS_SINE)


func _take(player: Player) -> void:
	if taken:
		if Hands.has(self, "award"):
			Hands.of(player).discard()
			_put_back()
		else:
			Captions.say(self, "A clean square in the dust.")
		return
	taken = true
	_statue.hide()
	_slot.prompt = "Put it back"
	sound("click", PLACE, -12.0, 0.8)
	var award := Held.new(&"award", "Award", Vector3(0.1, 0.27, 0.1))
	_make_statue(award)
	award.pose = Transform3D(Basis(Vector3.UP, -0.3), Vector3(0.2, -0.36, -0.52))
	award.mass = 1.0
	award.verb = "Read"
	award.on_use = func(_by: Player) -> void:
		Captions.say(self, "LISTENER OF THE YEAR.  The name has been left blank, and polished.", 5.0)
	Hands.of(player).take(award)


func _put_back() -> void:
	taken = false
	_statue.show()
	_slot.prompt = "Take the award"
	sound("click", PLACE, -10.0, 0.7)


## An ear on a plinth, more or less.
func _make_statue(parent: Node3D) -> Node3D:
	var root := pivot(Vector3.ZERO, parent)
	rounded(Vector3(0.09, 0.05, 0.09), 0.006, Vector3(0, 0.025, 0), "#1c1512 r0.25", root)
	box(Vector3(0.06, 0.02, 0.002), Vector3(0, 0.026, 0.0455), "#d8b868 r0.25 m0.9", root)
	lathe([Vector2(0.024, 0.05), Vector2(0.012, 0.066), Vector2(0.008, 0.1), Vector2(0.014, 0.12), Vector2(0, 0.125)], Vector3.ZERO, "#d8b868 r0.22 m0.9", root)
	for ring: Array in [[0.062, 0.0085], [0.038, 0.007], [0.016, 0.006]]:
		var path: Array[Vector3] = []
		for i: int in 19:
			var angle := -PI * 0.45 + PI * 1.62 * i / 18.0
			path.append(Vector3(cos(angle) * float(ring[0]) * 0.8, 0.19 + sin(angle) * float(ring[0]), 0))
		tube(path, ring[1], "#d8b868 r0.22 m0.9", root)
	return root
