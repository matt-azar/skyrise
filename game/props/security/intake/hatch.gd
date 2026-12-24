extends Prop
## Lost property. Ring, and the shutter goes up. Nobody is behind it.

const OPEN := 0.1 # How much of the shutter still shows.
const TOP := 2.18

var is_open := false
var things: SecurityShelf

var _shutter: Node3D
var _pull: Interactable
var _rings := 0


func _ready() -> void:
	remember()
	_shutter = pivot(Vector3(0, TOP, 0.13))
	var slats := Office80Weld.new()
	for i: int in 16:
		slats.box(Vector3(2.18, 0.06, 0.018), Vector3(0, -0.035 - i * 0.0695, 0), "#7d8d84 r0.4 m0.5", Vector3.ZERO, 0.006)
	slats.box(Vector3(2.18, 0.03, 0.03), Vector3(0, -1.12, 0), "security_iron")
	part(slats.done(), Vector3.ZERO, _shutter)
	var list: Dictionary = SecurityThings.file("intake").shelves.lost
	things = SecurityShelf.add(self, list.things, false)
	_pull = handle("", Vector3(2.1, 0.2, 0.06), Vector3.ZERO, func(_player: Player) -> void: move(not is_open))
	_pull.name = "Shutter"
	handle("Ring the bell", Vector3(0.14, 0.12, 0.14), Vector3(0.85, 1.09, 0.36), func(_player: Player) -> void: ring()).name = "Bell"
	lathe([Vector2(0.05, 0), Vector2(0.05, 0.01), Vector2(0.044, 0.014), Vector2(0.036, 0.036), Vector2(0.012, 0.046), Vector2(0.007, 0.05), Vector2(0.007, 0.06), Vector2(0, 0.061)], Vector3(0.85, 1.04, 0.36), "brass")
	move(false, true)


func capture() -> Variant:
	return {"open": is_open, "here": things.here}


func restore(state: Variant) -> void:
	things.put_state(state.get("here", []))
	move(bool(state.get("open", false)), true)


func ring() -> void:
	sound("desk_bell", Vector3(0.85, 1.06, 0.36), -4.0)
	_rings += 1
	await get_tree().create_timer(1.4, false).timeout
	if is_open:
		if _rings % 3 == 0:
			Captions.say(self, "It is self-service. It has always been self-service.")
	else:
		move(true)


func move(now: bool, instant := false) -> void:
	is_open = now
	things.set_open(now)
	_pull.prompt = "Pull the shutter down" if now else "Push the shutter up"
	_pull.position = Vector3(0, TOP - 0.03 if now else 1.12, 0.17)
	var tall := OPEN if now else 1.0
	if instant:
		_shutter.scale.y = tall
		return
	sound("security_intake_shutter", Vector3(0, 1.6, 0.13), -4.0, 1.0 if now else 1.08)
	create_tween().tween_property(_shutter, "scale:y", tall, 0.9).set_trans(Tween.TRANS_SINE)
