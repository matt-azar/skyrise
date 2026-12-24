class_name FreightCounter
extends Prop
## The window of the lost and found. Hand in a claim ticket, or anything else,
## and ring. The shutter comes down, there is some rummaging, and it goes up
## again on the answer. Nobody is ever there.
##
## The origin is on the floor under the window, facing whoever waits.

const WIDE := 2.3
const SILL := 1.02
const HIGH := 1.15

var stored: Dictionary = {} # Handed in, by ticket number.

var _shutter: Node3D
var _spot: FreightSpot
var _busy := false
var _next := 5001
var _asked := 0
var _kept: Dictionary[String, Held] = {} # Things that can't be written down, only kept.


func _ready() -> void:
	remember()
	_shutter = pivot(Vector3(0, SILL + HIGH, -0.02))
	var slats := FreightMesh.new()
	slats.look(0.5, 0.5)
	for i: int in 13:
		slats.box(Vector3(WIDE, 0.082, 0.02), Vector3(0, i * 0.09, 0), "#6f7a6a", Vector3(8, 0, 0))
	slats.box(Vector3(WIDE, 0.05, 0.045), Vector3(0, -0.03, 0), "#4c5449")
	part(slats.mesh(), Vector3.ZERO, _shutter)
	_spot = FreightSpot.add(self, Vector3(0.15, SILL + 0.045, 0.2), Vector3(0.7, 0.4, 0.4), "Put %s on the counter")
	var bell := FreightMesh.new()
	bell.look(0.0, 0.5).cyl(0.05, 0.012, Vector3.ZERO, "#1e1c1b").look(0.95, 0.25).lathe([[0.047, 0.012], [0.042, 0.03], [0.02, 0.046], [0.0, 0.05]], Vector3.ZERO, "#b08a3c", Vector3.ZERO, 14).cyl(0.007, 0.015, Vector3(0, 0.05, 0), "#a9abad")
	part(bell.mesh(), Vector3(-0.62, SILL + 0.045, 0.22))
	FreightHandle.add(self, Vector3(0.24, 0.26, 0.26), Vector3(-0.62, SILL + 0.12, 0.22), _ask, func(_player: Player) -> void: ring())


func capture() -> Variant:
	return {"stored": stored, "next": _next, "asked": _asked, "spot": _spot.capture()}


func restore(state: Variant) -> void:
	stored = state.stored
	_next = int(state.next)
	_asked = int(state.asked)
	_spot.restore(state.spot)


func is_busy() -> bool:
	return _busy


func spot() -> FreightSpot:
	return _spot


func _ask(player: Player) -> String:
	if _busy:
		return ""
	var item := _spot.item if _spot.item != null else Hands.of(player).item
	if item == null:
		return "Ring for service"
	return "Hand in the ticket and ring" if item.id == FreightClaim.ID else "Hand in %s and ring" % FreightGoods.called(item)


func ring() -> void:
	if _busy:
		return
	_busy = true
	sound("desk_bell", Vector3(-0.62, SILL + 0.1, 0.22), -4.0)
	if _spot.item == null:
		var hands := Hands.of(get_tree().get_first_node_in_group(&"player") as Player)
		if hands.item != null:
			_spot.put(hands.give())
	_spot.locked = true
	var steps := create_tween()
	steps.tween_interval(0.9)
	steps.tween_callback(func() -> void: sound("freight_shutter", Vector3(0, SILL + HIGH, 0), -6.0))
	steps.tween_property(_shutter, "position:y", SILL + 0.075, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	steps.tween_callback(func() -> void: sound("freight_rummage", Vector3(0, 1.0, -1.6), -5.0))
	steps.tween_interval(2.6)
	steps.tween_callback(_serve)
	steps.tween_callback(func() -> void: sound("freight_shutter", Vector3(0, SILL + HIGH, 0), -8.0, 1.12))
	steps.tween_property(_shutter, "position:y", SILL + HIGH, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	steps.tween_callback(func() -> void:
		_busy = false
		_spot.locked = false)


func _serve() -> void:
	var item := _spot.take()
	if item == null:
		_asked += 1
		if _asked == 1:
			_spot.put(FreightClaim.held("0001"))
			Captions.say(self, "One ticket. You did not lose anything. Not yet.")
		else:
			Captions.say(self, "Nobody. The bell has been turned to face you.")
		return
	if item.id != FreightClaim.ID:
		var number := str(_next)
		_next += 1
		var written := FreightGoods.pack(item)
		if written.is_empty():
			_kept[number] = item
		else:
			stored[number] = written
			item.queue_free()
		_spot.put(FreightClaim.held(number))
		return
	var id := String(item.data.number)
	item.queue_free()
	if _kept.has(id):
		_spot.put(_kept[id])
		_kept.erase(id)
	elif stored.has(id):
		_spot.put(FreightGoods.unpack(stored[id]))
		stored.erase(id)
	elif FreightClaim.all().has(id):
		var claim: Dictionary = FreightClaim.all()[id]
		Facts.put("freight_claimed:" + id, true, ["freight"])
		_spot.put(FreightGoods.find({"kind": claim.kind, "tint": claim.tint, "tag": claim.tag}))
		if claim.has("say"):
			Captions.say(self, claim.say)
	else:
		Captions.say(self, "They kept the ticket.")


func _exit_tree() -> void:
	for item: Held in _kept.values():
		item.queue_free()
