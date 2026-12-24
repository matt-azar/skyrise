class_name HauntedMeasure
extends HauntedProp
## A height gauge. The bar comes down to the top of whoever stands there.

const REST := 2.02
const FLOOR := 0.06 # The platform's height.

var inches := 0

var _bar: Node3D
var _slip: Label3D


func _ready() -> void:
	remember()
	_bar = pivot(Vector3(0, REST, 0))
	rounded(Vector3(0.09, 0.09, 0.06), 0.01, Vector3(0, 0.03, 0.1), "haunted_brass", _bar)
	rounded(Vector3(0.24, 0.022, 0.34), 0.008, Vector3(0, 0.0, 0.27), "haunted_wood", _bar)
	for foot: int in range(4, 7):
		words("%d ft" % foot, 0.045, Vector3(0.13, FLOOR + foot * 0.3048 + 0.004, 0.075), Color("241a1c"), "serif_bold")
	box(Vector3(0.24, 0.13, 0.004), Vector3(0, 0.95, 0.098), "#e8dfc8 r0.9")
	_slip = words("Stand straight.\nIt is only a number.", 0.02, Vector3(0, 0.95, 0.102), Color("3a2030"), "hand")
	handle("Be measured", Vector3(0.7, 1.9, 0.12), Vector3(0, 1.1, 0.06), func(by: Player) -> void: measure(by.camera.global_position.y + Player.EYE_BELOW_TOP - to_global(Vector3.ZERO).y))


## `tall` in meters.
func measure(tall: float) -> void:
	inches = roundi(tall / 0.0254)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_bar, ^"position:y", minf(FLOOR + tall, REST), 1.1)
	tween.tween_callback(_tell)
	tween.tween_interval(2.5)
	tween.tween_property(_bar, ^"position:y", REST, 1.2)
	sound("haunted_trade_slot", Vector3(0, 1.8, 0.2), -10.0, 0.6)


func _tell() -> void:
	sound("bowling_scale_spring", Vector3(0, 1.6, 0.2), -14.0)
	_write()
	var house := HauntedHouse.of(self)
	if house != null:
		house.memory["inches"] = inches
		house.tell(&"measured", {"inches": inches})
	Captions.say(self, "%s. %s" % [_feet(), "Kindly stop crouching. It is no use." if inches < 60 else "We have that in stock."])


func _feet() -> String:
	return "%d ft %d" % [inches / 12, inches % 12]


func _write() -> void:
	_slip.text = "You: %s\nPlus two, for shoes" % _feet()


func capture() -> Variant:
	return inches


func restore(state: Variant) -> void:
	inches = int(state)
	if inches > 0:
		_write()
