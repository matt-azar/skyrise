class_name CasinoBackScale
extends Prop
## The count room's scale, with three bags of coin beside it. It weighs a bag and tells
## the sum in it. The red bag's weight is the second number of the vault.

const PAN := Vector3(0, 0.135, 0.06)
const FACE := Vector3(0, 0.62, -0.09)
const BAGS: Dictionary[String, Dictionary] = {
	"red": {"color": "#8e2b26 r0.7", "tag": "RED", "pounds": 59, "sum": 1000, "what": "silver dollars"},
	"green": {"color": "#3d6148 r0.7", "tag": "GREEN", "pounds": 28, "sum": 500, "what": "quarters"},
	"blue": {"color": "#2e4a72 r0.7", "tag": "BLUE", "pounds": 22, "sum": 100, "what": "nickels"},
}

var on := ""

var _pan: Node3D
var _needle: Node3D
var _drums: Label3D
var _shown := 0.0
var _slots: Dictionary[String, MeshInstance3D] = {}
var _slot_handles: Dictionary[String, Interactable] = {}
var _weighed: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_pan = pivot(PAN)
	lathe([Vector2(0.03, -0.03), Vector2(0.03, 0), Vector2(0.165, 0.004), Vector2(0.172, 0.016), Vector2(0.162, 0.012), Vector2(0, 0.01)], Vector3.ZERO, "chrome", _pan)
	var art := BowlingAssembly.new()
	art.cylinder(0.175, 0.05, FACE + Vector3(0, 0, -0.03), "#d9a441 r0.35 m0.6", Vector3(90, 0, 0), 28)
	art.cylinder(0.16, 0.006, FACE + Vector3(0, 0, -0.002), "#f1e6c9 r0.5", Vector3(90, 0, 0), 28)
	for i: int in 21: # Nought to a hundred pounds
		var turn := deg_to_rad(150.0 - i * 15.0)
		var way := Vector3(cos(turn + PI / 2.0), sin(turn + PI / 2.0), 0)
		art.box(Vector3(0.003, 0.02 if i % 2 == 0 else 0.011, 0.001), FACE + way * 0.143 + Vector3(0, 0, 0.002), "#2a211a r0.6", Vector3(0, 0, rad_to_deg(turn)))
		if i % 4 == 0:
			art.text(str(i * 5), 0.026, FACE + way * 0.113 + Vector3(0, 0, 0.002), "#2a211a r0.6", "sign")
	art.text("POUNDS", 0.014, FACE + Vector3(0, 0.045, 0.002), "#2a211a r0.6", "sign")
	art.rounded(Vector3(0.19, 0.05, 0.02), 0.004, FACE + Vector3(0, -0.085, 0.003), "#17130f r0.4")
	part(art.build(), Vector3.ZERO)
	_drums = words("$0", 0.036, FACE + Vector3(0, -0.085, 0.0145), Color("ffe2a4"), "typed")
	_needle = pivot(FACE + Vector3(0, 0, 0.006))
	box(Vector3(0.005, 0.13, 0.002), Vector3(0, 0.05, 0), "#c8362c r0.4", _needle)
	cylinder(0.011, 0.006, Vector3.ZERO, "pent_brass", _needle).rotation.x = PI / 2.0
	var i := 0
	for id: String in BAGS:
		var at := Vector3(0.42 + i * 0.29, 0, 0.04)
		_slots[id] = part(CasinoBackPaper.bag(BAGS[id].color, BAGS[id].tag), at)
		_slot_handles[id] = handle("", Vector3(0.24, 0.24, 0.26), at + Vector3(0, 0.11, 0), _use_slot.bind(id))
		i += 1
	_handle = handle("", Vector3(0.46, 0.78, 0.4), Vector3(0, 0.4, 0.04), _use_scale)
	_show()


func capture() -> Variant:
	return {"on": on}


func restore(state: Variant) -> void:
	on = String(state.get("on", ""))
	for id: String in _slots:
		_slots[id].visible = id != on
	_show()
	_settle(true)


## A bag in the hand.
static func held(id: String) -> Held:
	var item := Held.new(StringName("casino_bag:" + id), "The %s bag" % id, Vector3(0.21, 0.21, 0.21))
	var mesh := MeshInstance3D.new()
	mesh.mesh = CasinoBackPaper.bag(BAGS[id].color, BAGS[id].tag)
	item.add_child(mesh)
	item.pose.origin = Vector3(0.16, -0.36, -0.5)
	item.mass = 5.0
	return item


func weigh(id: String) -> void:
	on = id
	_show()
	sound("casino_back_bag", PAN, -4.0)
	_settle()
	await get_tree().create_timer(1.3, false).timeout
	if on == id:
		Captions.say(self, "%d pounds. $%s, in %s." % [BAGS[id].pounds, _comma(BAGS[id].sum), BAGS[id].what], 5.0)


func _use_slot(player: Player, id: String) -> void:
	var hands := Hands.of(player)
	if _slots[id].visible:
		hands.take(held(id))
		_slots[id].hide()
		sound("casino_back_coin", _slots[id].position, -10.0, 0.7)
	elif Hands.has(self, "casino_bag:" + id):
		hands.discard()
		_slots[id].show()
		sound("casino_back_bag", _slots[id].position, -6.0)
	else:
		Captions.say(self, "The %s bag goes here." % id)
	_show()


func _use_scale(player: Player) -> void:
	var item := Hands.carried(self)
	var carried := String(item.id).get_slice(":", 1) if item != null and String(item.id).begins_with("casino_bag:") else ""
	if not on.is_empty():
		var was := on
		on = ""
		Hands.of(player).take(held(was))
		sound("casino_back_coin", PAN, -10.0, 0.7)
		_show()
		_settle()
	elif not carried.is_empty():
		Hands.of(player).discard()
		weigh(carried)
	else: # The player's own chips
		var chips := Casino.chips(self)
		var ounces := chips / 5.0 * 0.4
		sound("hotel_chips", PAN, -8.0)
		_settle(false, ounces / 16.0, chips)
		Captions.say(self, "Your chips: %s, and worth %d. You put them back in your pocket." % ["%d ounces" % roundi(ounces) if ounces < 32.0 else "%.1f pounds" % (ounces / 16.0), chips], 5.0)
		await get_tree().create_timer(3.0, false).timeout
		if on.is_empty():
			_settle()


func _settle(instant := false, pounds := -1.0, sum := -1) -> void:
	if pounds < 0.0:
		pounds = float(BAGS[on].pounds) if not on.is_empty() else 0.0
		sum = int(BAGS[on].sum) if not on.is_empty() else 0
	var turn := deg_to_rad(150.0 - minf(pounds, 100.0) * 3.0)
	if instant:
		_needle.rotation.z = turn
		_count(sum)
		return
	sound("casino_back_scale", FACE, -8.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(_needle, "rotation:z", turn, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_pan, "position:y", PAN.y - minf(pounds, 60.0) * 0.0004, 0.2)
	tween.tween_method(_count, _shown, float(sum), 0.9)


func _count(sum: float) -> void:
	_shown = sum
	_drums.text = "$" + _comma(roundi(sum))


func _show() -> void:
	if _weighed != null:
		_weighed.queue_free()
		_weighed = null
	if not on.is_empty():
		_weighed = part(CasinoBackPaper.bag(BAGS[on].color, BAGS[on].tag), Vector3(0, 0.012, 0), _pan)
	else:
		_needle.rotation.z = deg_to_rad(150.0) if _shown == 0.0 else _needle.rotation.z
	_handle.prompt = "Weigh something" if on.is_empty() else "Take the %s bag" % on
	for id: String in _slots:
		_slot_handles[id].prompt = ("Take the %s bag" if _slots[id].visible else "Put the %s bag back") % id


func _comma(sum: int) -> String:
	return str(sum) if sum < 1000 else "%d,%03d" % [sum / 1000, sum % 1000]
