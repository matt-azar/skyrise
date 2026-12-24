extends Prop
## A postage machine. Set the price with the two levers, put a parcel on the bed
## and pull the handle. Without a parcel it prints on air, and still counts.

var cents := 10
var printed := 41_126

var _spot: FreightSpot
var _price: Label3D
var _count: Label3D
var _crank: Node3D


func _ready() -> void:
	remember()
	_spot = FreightSpot.add(self, Vector3(0.27, 0.075, 0.03), Vector3(0.46, 0.36, 0.4), "Put %s on the bed")
	_spot.accepts = func(held: Held) -> bool: return held.id == FreightGoods.PARCEL
	_price = words("", 0.036, Vector3(-0.14, 0.292, 0.156), Color("f0e6c8"), "typed")
	_count = words("", 0.016, Vector3(-0.14, 0.24, 0.156), Color("f0e6c8"), "typed")
	_crank = pivot(Vector3(-0.34, 0.24, 0.02))
	cylinder(0.01, 0.06, Vector3(-0.02, 0, 0), "#a9abad r0.3 m0.8", _crank).rotation.z = PI / 2.0
	box(Vector3(0.014, 0.2, 0.022), Vector3(-0.05, 0.09, 0), "#a9abad r0.3 m0.8", _crank)
	cylinder(0.016, 0.08, Vector3(-0.09, 0.18, 0), "#1e1c1b r0.4", _crank).rotation.z = PI / 2.0
	handle("Pull the handle", Vector3(0.2, 0.36, 0.22), Vector3(-0.41, 0.32, 0.02), _print)
	for i: int in 2:
		var x := -0.19 + i * 0.1
		box(Vector3(0.02, 0.02, 0.05), Vector3(x, 0.165, 0.17), "#c9c3a6 r0.4")
		words(["+5¢", "+25¢"][i], 0.014, Vector3(x, 0.19, 0.156), Color("f0e6c8"), "sign")
		handle(["Add 5 cents", "Add 25 cents"][i], Vector3(0.09, 0.09, 0.1), Vector3(x, 0.165, 0.19), func(_player: Player) -> void:
			cents = (cents + [5, 25][i]) % 500
			sound("freight_key", Vector3(x, 0.17, 0.16), -10.0)
			_show())
	_show()


func capture() -> Variant:
	return [cents, printed, _spot.capture()]


func restore(state: Variant) -> void:
	cents = int(state[0])
	printed = int(state[1])
	_spot.restore(state[2])
	_show()


func spot() -> FreightSpot:
	return _spot


func _print(_player: Player) -> void:
	sound("freight_frank", Vector3(0, 0.2, 0), -5.0)
	var pull := create_tween()
	pull.tween_property(_crank, "rotation:x", 1.5, 0.18)
	pull.tween_property(_crank, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK)
	printed += 1
	_show()
	if _spot.item == null:
		Captions.say(self, "It prints on nothing. The count goes up.")
		return
	var now := Time.get_datetime_dict_from_system()
	_spot.item.data["postage"] = "U.S. POSTAGE $%d.%02d\nLEVEL B3  %s %d %d" % [cents / 100, cents % 100, FreightFinds.MONTHS[int(now.month) - 1].left(3).to_upper(), now.day, now.year]
	FreightGoods.dress(_spot.item)
	Blocks.light_from_probes(_spot.item)
	var due := (load("res://game/props/basement/freight/parcel_scale.gd") as GDScript).call(&"rate", FreightGoods.pounds(_spot.item)) as float
	if cents < roundi(due * 100.0):
		Captions.say(self, "Postage due: %d cents." % (roundi(due * 100.0) - cents))


func _show() -> void:
	_price.text = "%d.%02d" % [cents / 100, cents % 100]
	_count.text = "%06d" % printed
