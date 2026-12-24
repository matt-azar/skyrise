extends Prop
## The compost bin. It takes flowers, plants and anything else that rots, and
## gives back dark compost that makes plants grow half as fast again.

const GIVES_AFTER := 3
const LID := Vector3(0, 0.8, -0.32)
const TAKES: Array[String] = ["greenhouse_flower", "greenhouse_plant", "greenhouse_seed", "greenhouse_lunch"]

## How much has gone in and not come out again.
var ripe := 0
var total := 0

var _lid: Node3D
var _heap: MeshInstance3D
var _spot: Interactable
var _open := false


func _ready() -> void:
	remember()
	words("COMPOST", 0.032, Vector3(0, 0.418, 0.3375), Color("ece6d2"), "serif_bold").shaded = true
	words("FLOWERS WELCOME", 0.0125, Vector3(0, 0.382, 0.3375), Color("d8c48c"), "serif").shaded = true
	_heap = ball(0.5, Vector3(0, 0.34, 0), "#2a1d14 r0.98")
	_lid = pivot(LID)
	for i: int in 5:
		rounded(Vector3(0.157, 0.026, 0.68), 0.006, Vector3((i - 2) * 0.16, 0.013, 0.32), "#7a5a3c r0.8", _lid)
	for z: float in [0.12, 0.52]:
		box(Vector3(0.78, 0.018, 0.05), Vector3(0, 0.034, z), "#4a3120 r0.6", _lid)
	tube([Vector3(-0.07, 0.03, 0.6), Vector3(-0.07, 0.06, 0.6), Vector3(0.07, 0.06, 0.6), Vector3(0.07, 0.03, 0.6)], 0.007, "#22382f r0.5 m0.4", _lid)
	_spot = handle("", Vector3(0.82, 0.34, 0.74), Vector3(0, 0.86, 0), _use)
	_show()


func capture() -> Variant:
	return {"ripe": ripe, "total": total}


func restore(state: Variant) -> void:
	if state is Dictionary:
		ripe = int(state.get("ripe", 0))
		total = int(state.get("total", 0))
	_show()


func _use(player: Player) -> void:
	var held := Hands.carried(self)
	if held != null and _rots(held):
		Hands.of(player).discard()
		ripe += 1
		total += 1
		_breathe("It sinks in and is gone." if total % 3 else "Warm air comes up, sweet as bread.")
	elif _fills(held):
		ripe -= GIVES_AFTER
		GreenhouseScoop.fill(held, GreenhouseScoop.HOLDS, true)
		Hands.of(player).describe()
		_breathe("Black compost, still warm.")
		sound("greenhouse_soil", LID, -6.0)
	elif total == 0:
		_breathe("Leaves, mostly. It is as warm as a sleeping dog.")
	else:
		_breathe("It smells of rain and bread. It is already breaking down." if ripe < GIVES_AFTER else "Dark and ready. A scoop would lift it out.")
	_show()


func _rots(held: Held) -> bool:
	return String(held.id).get_slice(":", 0) in TAKES


func _fills(held: Held) -> bool:
	return held != null and held.id == &"greenhouse_scoop" and int(held.data.soil) == 0 and ripe >= GIVES_AFTER


func _breathe(words: String) -> void:
	Captions.say(self, words)
	sound("greenhouse_lid", LID, -8.0)
	if _open:
		return
	_open = true
	var move := create_tween()
	move.tween_property(_lid, "rotation:x", -1.25, 0.45).set_trans(Tween.TRANS_SINE)
	move.tween_interval(2.2)
	move.tween_property(_lid, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	move.tween_callback(func() -> void:
		_open = false
		sound("greenhouse_lid", LID, -10.0, 0.8))


func _show() -> void:
	_heap.scale = Vector3(0.68, 0.36 + 0.03 * mini(ripe, 8), 0.58)


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	if held != null and _rots(held):
		_spot.prompt = "Compost the " + held.title.to_lower()
	elif _fills(held):
		_spot.prompt = "Scoop out some compost"
	else:
		_spot.prompt = "Lift the lid"
