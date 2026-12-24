extends Prop
## The splicing bench: two floors' trims go in, one reel comes out. It plays as if
## one were next door to the other.

const BLOCK := Vector3(-0.34, 0.83, 0.08)

var left := 0
var right := 1

var _floors: Array[Dictionary] = []
var _station: PropStation
var _ends: Array[Label3D] = []
var _strips: Array[Node3D] = []
var _busy := false


func _ready() -> void:
	remember()
	_floors = SecurityTapes.floors(self)
	_station = station("Splice two tapes", "", Vector3(1.0, 0.3, 0.6), Vector3(-0.3, 0.93, 0.02), BLOCK + Vector3(0, 0.5, 0.36), BLOCK + Vector3(0, 0, -0.03))
	_station.pressed.connect(_on_key)
	_station.began.connect(_tell)
	for side: int in 2:
		var strip := pivot(BLOCK + Vector3(-0.15 + side * 0.3, -0.004, 0))
		box(Vector3(0.292, 0.002, 0.03), Vector3.ZERO, "#3a2a20 r0.35", strip)
		box(Vector3(0.17, 0.0015, 0.024), Vector3(0, 0.0018, 0), "#e8e2cc r0.8", strip)
		var label := words("", 0.016, Vector3(0, 0.003, 0), Color("26241f"), "typed", strip)
		label.rotation.x = -PI / 2.0
		_strips.append(strip)
		_ends.append(label)
	handle("Look at the trims", Vector3(0.36, 0.3, 0.3), Vector3(0.55, 0.96, -0.17), func(_player: Player) -> void:
		sound("security_tapes_slide", Vector3(0.55, 1, 0), -14.0, 1.4)
		Captions.say(self, String((SecurityTapes.data().trims as Array).pick_random()))).name = "Trims"
	_show()


func _tell() -> void:
	_station.say_hint("[A] [D]  Left end: %s     [W] [S]  Right end: %s     [Space]  Splice" % [_floors[left].number, _floors[right].number])


func _show() -> void:
	for side: int in 2:
		var entry := _floors[[left, right][side]]
		_ends[side].text = "%s %s" % [entry.number, String(entry.name).left(16)]


func _on_key(event: InputEvent) -> void:
	if _busy:
		return
	var a := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	var b := int(event.is_action_pressed(&"forward")) - int(event.is_action_pressed(&"back"))
	if a != 0 or b != 0:
		left = posmod(left + a, _floors.size())
		right = posmod(right + b, _floors.size())
		sound("security_tapes_slide", BLOCK, -16.0, 1.6)
		_show()
		_tell()
	elif event.is_action_pressed(&"fire") and not event.is_echo() and _station.is_held():
		if left == right:
			_station.say_hint("Both ends are the same floor. It would only go around.")
		else:
			splice(_station.player)


func splice(player: Player) -> void:
	_busy = true
	sound("security_tapes_snip", BLOCK, -4.0)
	var join := create_tween().set_trans(Tween.TRANS_SINE).set_parallel()
	for side: int in 2:
		join.tween_property(_strips[side], "position:x", BLOCK.x + (-0.17 if side == 0 else 0.17), 0.15)
		join.tween_property(_strips[side], "position:x", BLOCK.x + (-0.147 if side == 0 else 0.147), 0.25).set_delay(0.35)
	join.chain().tween_callback(sound.bind("security_tapes_punch", BLOCK, -10.0, 1.4))
	await join.finished
	_busy = false
	if not is_instance_valid(player):
		return
	_station.leave()
	Hands.of(player).take(SecurityTapes.held(self, "splice:%s+%s" % [_floors[left].id, _floors[right].id]))
	Captions.say(self, "You can't see the join. A playback desk will show you what it did.")


func capture() -> Dictionary:
	return {"left": left, "right": right}


func restore(state: Dictionary) -> void:
	left = clampi(int(state.get("left", 0)), 0, _floors.size() - 1)
	right = clampi(int(state.get("right", 1)), 0, _floors.size() - 1)
	_show()
