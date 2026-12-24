class_name FreightTube
extends Prop
## A pneumatic tube station on a wall, facing +Z. Dial another station, put
## something small in the carrier and pull the lever. There is a sixth number on
## the dial, which nobody has a name for. It answers.

const GROUP := &"freight_tubes"
const NAMES: Array[String] = ["", "Mail room", "Lost and found", "Warehouse", "Loading dock", "Supervisor", "6"]
const FLIGHT := 5.0
const REST := 1.1

@export var number := 1
@export var ceiling := 4.4

var dial := 2
var inbox: Array[Held] = []

var _carrier: Node3D
var _spot: FreightSpot
var _pointer: Node3D
var _lever: Node3D
var _lamp: MeshInstance3D
var _busy := false

static var _asked := 0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	if dial == number:
		dial = 1
	_carrier = pivot(Vector3(0, REST, 0.16))
	var m := FreightMesh.new()
	m.look(0.2, 0.4).cyl(0.052, 0.035, Vector3(0, 0, 0), "#26282a", Vector3.ZERO, 14).cyl(0.052, 0.035, Vector3(0, 0.215, 0), "#26282a", Vector3.ZERO, 14)
	m.look(0.85, 0.35).cyl(0.045, 0.19, Vector3(0, 0.03, 0), "#b08a3c", Vector3.ZERO, 14)
	part(m.mesh(), Vector3.ZERO, _carrier)
	_spot = FreightSpot.add(self, Vector3(0.24, REST - 0.16, 0.15), Vector3(0.36, 0.44, 0.26), "Put %s in the carrier")
	_spot.accepts = func(held: Held) -> bool: return held.size.x < 0.32 and held.size.y < 0.32 and held.size.z < 0.32
	_pointer = pivot(Vector3(-0.27, 1.42, 0.075))
	box(Vector3(0.012, 0.075, 0.012), Vector3(0, 0.035, 0.004), "#8f2f22 r0.4", _pointer)
	cylinder(0.02, 0.03, Vector3.ZERO, "#1e1c1b r0.4", _pointer).rotation.x = PI / 2.0
	for i: int in range(1, 7):
		var angle := _angle(i)
		words(str(i), 0.03, Vector3(-0.27 - sin(angle) * 0.1, 1.42 + cos(angle) * 0.1, 0.076), Color("2a2622"), "typed")
	for i: int in range(1, 6):
		words("%d  %s" % [i, NAMES[i]], 0.02, Vector3(-0.27, 1.275 - i * 0.028, 0.076), Color("2a2622"), "sign")
	words("6", 0.02, Vector3(-0.355, 1.275 - 6 * 0.028, 0.076), Color("8a806a"), "sign")
	FreightHandle.add(self, Vector3(0.32, 0.5, 0.14), Vector3(-0.27, 1.34, 0.12), func(_player: Player) -> String:
		return "" if _busy else "Turn the dial (now: %s)" % NAMES[dial], func(_player: Player) -> void:
		dial = dial % 6 + 1
		if dial == number:
			dial = dial % 6 + 1
		sound("freight_dial", _pointer.position, -8.0)
		_show(false))
	_lever = pivot(Vector3(0.0, 0.86, 0.12))
	box(Vector3(0.02, 0.02, 0.14), Vector3(0, 0, 0.07), "#a9abad r0.3 m0.8", _lever)
	ball(0.025, Vector3(0, 0, 0.15), "#1e1c1b r0.3", _lever)
	FreightHandle.add(self, Vector3(0.2, 0.2, 0.26), Vector3(0.0, 0.84, 0.18), func(_player: Player) -> String:
		return "" if _busy else "Send to " + NAMES[dial].to_lower(), func(_player: Player) -> void: send())
	_lamp = ball(0.02, Vector3(0, 1.62, 0.08), "#4a2a20 r0.3")
	_show(true)


func capture() -> Variant:
	return {"dial": dial, "spot": _spot.capture()}


func restore(state: Variant) -> void:
	dial = int(state.dial)
	_spot.restore(state.spot)
	_show(true)


func spot() -> FreightSpot:
	return _spot


func send() -> void:
	if _busy:
		return
	if not Basement.of(self).power():
		Captions.say(self, "No air. The blower is off.")
		return
	_busy = true
	_spot.locked = true
	var item := _spot.take()
	sound("freight_tube", Vector3(0, 1.3, 0.2), -3.0)
	var steps := create_tween()
	steps.tween_property(_lever, "rotation:x", 0.7, 0.15)
	steps.tween_property(_carrier, "position:y", ceiling + 0.3, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	steps.tween_property(_lever, "rotation:x", 0.0, 0.3)
	steps.tween_callback(func() -> void:
		_carrier.visible = false
		_fly(item, dial))
	steps.tween_interval(1.4)
	steps.tween_callback(_another)


## The next carrier drops into place.
func _another() -> void:
	_carrier.visible = true
	_carrier.position.y = ceiling
	var fall := create_tween()
	fall.tween_property(_carrier, "position:y", REST, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		sound("freight_carrier", Vector3(0, REST, 0.2), -6.0)
		_busy = false
		_spot.locked = false
		_empty_inbox())


func _fly(item: Held, to: int) -> void:
	var wait := create_tween()
	wait.tween_interval(FLIGHT)
	if to == 6:
		wait.tween_callback(func() -> void:
			if item != null:
				item.queue_free()
			var replies: Array = Building.read_json("res://data/basement_freight/mail.json").six
			var reply: String = replies[_asked % replies.size()]
			_asked += 1
			receive(FreightGoods.slip(reply, "Note from 6")))
		return
	if to == 2 and item != null and item.id == FreightGoods.FIND:
		wait.tween_callback(func() -> void:
			receive(FreightGoods.slip("Received with thanks.\nAlready had one.\n\n- 2", "Receipt"))
			item.queue_free())
		return
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if (node as FreightTube).number == to:
			wait.tween_callback((node as FreightTube).receive.bind(item))
			return


## Something arrives. An empty carrier only rings.
func receive(item: Held) -> void:
	sound("freight_tube_in", Vector3(0, 1.6, 0.2), -3.0)
	if item != null:
		inbox.append(item)
	if not _busy:
		_busy = true
		_spot.locked = true
		_another()


func _empty_inbox() -> void:
	if inbox.is_empty():
		return
	sound("freight_ping", Vector3(0, 1.6, 0.1), -6.0)
	if _spot.item == null:
		_spot.put(inbox.pop_front())
	_lamp.material_override = Blocks.material("#ff9a50 r0.3 g2.5")
	create_tween().tween_callback(func() -> void: _lamp.material_override = null).set_delay(9.0)


func _angle(i: int) -> float:
	return deg_to_rad(125.0 - (i - 1) * 50.0)


func _show(instant: bool) -> void:
	if instant:
		_pointer.rotation.z = _angle(dial)
	else:
		create_tween().tween_property(_pointer, "rotation:z", _angle(dial), 0.2)


func _exit_tree() -> void:
	for item: Held in inbox:
		if is_instance_valid(item) and not item.is_inside_tree():
			item.queue_free()
