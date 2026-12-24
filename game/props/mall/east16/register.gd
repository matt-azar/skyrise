extends Prop
## A cash register. It rings up whatever the player is carrying.

## Said in turn when there is nothing to ring up.
@export var remarks: Array = ["No sale."]
@export var display := Vector3(0, 0.36, 0.04)

var sales := 0

var _drawer: Node3D
var _price: Label3D
var _busy := false


func _ready() -> void:
	remember()
	_price = words("0.00", 0.05, display, Color("58ffd0"), "terminal")
	_drawer = pivot(Vector3(0, 0.055, 0.02))
	rounded(Vector3(0.36, 0.08, 0.3), 0.008, Vector3.ZERO, "#3a3438 r0.5", _drawer)
	rounded(Vector3(0.1, 0.016, 0.02), 0.006, Vector3(0, 0, 0.158), "chrome", _drawer)
	for i: int in 4:
		box(Vector3(0.074, 0.006, 0.24), Vector3(-0.126 + i * 0.084, 0.042, 0), ["#6f8f6a r0.9", "#7f9a74 r0.9", "#1d1f24 r0.9", "#8aa080 r0.9"][i], _drawer)
	handle("Ring it up", Vector3(0.42, 0.42, 0.36), Vector3(0, 0.2, 0.02), _ring)


func capture() -> int:
	return sales


func restore(state: Variant) -> void:
	sales = int(state)


func _ring(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	var held := Hands.carried(self)
	sales += 1
	sound("mall_till", Vector3(0, 0.2, 0), -4.0)
	get_tree().call_group(&"mall_parrot", &"heard", "mall_till")
	if held == null:
		_price.text = "NO SALE"
		Captions.say(self, remarks[sales % remarks.size()])
	else:
		var price := 0.57 + String(held.title).length() % 9 + (String(held.id).length() % 4) * 0.25
		_price.text = "%.2f" % price
		Captions.say(self, "%s, $%.2f. The drawer opens. It seems to trust you." % [held.title, price])
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_drawer, "position:z", 0.22, 0.25)
	tween.tween_interval(2.0)
	tween.tween_property(_drawer, "position:z", 0.02, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		sound("mall_latch", Vector3(0, 0.05, 0.1), -12.0, 0.7)
		_price.text = "0.00"
		_busy = false)
