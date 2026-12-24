extends HauntedProp
## A packed bag with its lid up. Shut it and look away, and it is a little nearer
## the door. Open it and it goes back to being in no hurry.

## Where it waits, in the floor's plan, and how high.
const WAITS: Array[Vector3] = [Vector3(19.4, 0.43, -11.1), Vector3(18.3, 0, -9.6), Vector3(17.35, 0, -8.15)]

var is_open := true
var stage := 0

var _lid: Node3D
var _handle: Interactable
var _ground := 0.0


func _ready() -> void:
	remember()
	_ground = position.y - WAITS[0].y
	_lid = pivot(Vector3(0, 0.15, -0.178))
	rounded(Vector3(0.5, 0.05, 0.36), 0.012, Vector3(0, 0.022, 0.178), "#5a3a22 r0.6", _lid)
	box(Vector3(0.47, 0.002, 0.33), Vector3(0, -0.004, 0.178), "#c8b48a r0.9", _lid)
	for x: float in [-0.16, 0.16]:
		rounded(Vector3(0.035, 0.054, 0.365), 0.004, Vector3(x, 0.022, 0.18), "#3a2414 r0.5", _lid)
	words("I.", 0.05, Vector3(0, 0.048, 0.2), Color("#c8a24a"), "deco", _lid).rotation.x = -PI / 2.0
	_handle = handle("", Vector3(0.52, 0.14, 0.4), Vector3(0, 0.2, 0), func(_player: Player) -> void: shut(is_open))
	handle("Look at the ticket", Vector3(0.12, 0.08, 0.14), Vector3(0.16, 0.08, 0.07), func(_player: Player) -> void: Captions.say(self, "One way, second class. Where to has been left for later."))
	handle("Look at the cards", Vector3(0.18, 0.08, 0.14), Vector3(0.12, 0.07, -0.08), func(_player: Player) -> void: Captions.say(self, "A pack of cards, worn soft. Fifty-three. One of the queens is spare."))
	shut(false, true)
	HauntedHouse.behind_back(self, 8.0, Vector3(0, 0.2, 0), func() -> void:
		if not is_open and stage < WAITS.size() - 1 and _is_clear(stage + 1):
			_wait_at(stage + 1))


func capture() -> Variant:
	return {"open": is_open, "stage": stage}


func restore(state: Variant) -> void:
	shut(not state.open, true)
	_wait_at(int(state.stage))


func shut(now: bool, instant := false) -> void:
	is_open = not now
	_handle.prompt = "Open the bag" if now else "Close the bag"
	_handle.position = Vector3(0, 0.17, 0.0) if now else Vector3(0, 0.34, -0.2)
	var angle := 0.0 if now else -1.85
	if instant:
		_lid.rotation.x = angle
		return
	sound("hotel_case", Vector3(0, 0.15, 0), -8.0)
	create_tween().tween_property(_lid, "rotation:x", angle, 0.5).set_trans(Tween.TRANS_SINE)


func _wait_at(new_stage: int) -> void:
	stage = new_stage
	position = WAITS[stage] + Vector3.UP * _ground
	rotation.y = -PI / 2.0 if stage == 0 else -2.6


func _is_clear(next: int) -> bool:
	var there := get_parent_node_3d().to_global(WAITS[next] + Vector3.UP * _ground)
	var house := HauntedHouse.of(self)
	return house.distance(there) > 1.6 and not house.is_watched(there + Vector3.UP * 0.2)
