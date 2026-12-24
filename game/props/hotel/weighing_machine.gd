class_name HotelWeighingMachine
extends Prop
## Tells the player's weight and prints a fortune. It weighs what they carry
## too, and now and then somebody else.

const FORTUNES: Array[String] = [
	"A room is being kept for you.",
	"You will take the stairs and be glad of it.",
	"Someone admires how quietly you close doors.",
	"The next bell is not for you. The one after is.",
	"Good news is on its way up in the elevator.",
	"You left a light on. It was kind of you.",
	"Try the soup.",
	"An old friend has your room number.",
	"You will find what you were not looking for. Return it.",
	"Do not lend your key to anyone with your face.",
	"A long stay is coming to no end.",
	"Tonight you will sleep like the others.",
]
const DOTS := 0.0042 # Radians for each pound, over a face of 0 to 400.

var weighed := 0

var _needle: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_needle = pivot(Vector3(0, 1.5, 0.142))
	box(Vector3(0.007, 0.15, 0.003), Vector3(0, 0.055, 0), "#8a1c1c r0.4", _needle)
	cylinder(0.013, 0.006, Vector3.ZERO, "hotel_gold", _needle).rotation.x = PI / 2.0
	for i: int in 9:
		var turn := _angle(i * 50)
		words(str(i * 50), 0.024, Vector3(-sin(turn) * 0.128, 1.5 + cos(turn) * 0.128, 0.139), Color("2a2018"), "deco")
	words("HONEST WEIGHT", 0.03, Vector3(0, 1.15, 0.062), Color("e0c080"), "deco")
	words("and your fortune", 0.03, Vector3(0, 1.1, 0.062), Color("e0c080"), "script")
	_needle.rotation.z = _angle(0)
	handle("Weigh yourself", Vector3(0.46, 1.0, 0.1), Vector3(0, 1.25, 0.2), _weigh)


func capture() -> Variant:
	return weighed


func restore(state: Variant) -> void:
	weighed = int(state)


func _angle(pounds: float) -> float:
	return (200.0 - pounds) * DOTS * 2.9


func _weigh(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var hands := Hands.of(player)
	var pounds := 154.0 + (roundf(hands.item.mass * 2.2) if hands.item != null else 0.0)
	var crowd := weighed % 4 == 2
	if crowd:
		pounds = 311.0
	sound("hotel_scale", Vector3(0, 1.2, 0), -5.0)
	var tween := create_tween()
	tween.tween_property(_needle, "rotation:z", _angle(pounds + 22.0), 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_needle, "rotation:z", _angle(pounds), 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.5, false).timeout
	var line := FORTUNES[weighed % FORTUNES.size()]
	weighed += 1
	hands.take(_card("%d lb" % pounds, "One at a time, please." if crowd else line))
	tween = create_tween()
	tween.tween_interval(1.5)
	tween.tween_property(_needle, "rotation:z", _angle(0), 0.7).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _busy = false)


func _card(weight: String, line: String) -> Held:
	var card := Held.new(&"weight_card", "Weight card", Vector3(0.09, 0.004, 0.055))
	box(Vector3(0.13, 0.0008, 0.08), Vector3.ZERO, "#efe3c4 r0.9", card)
	box(Vector3(0.12, 0.0009, 0.0012), Vector3(0, 0.0001, -0.012), "#8a1c1c r0.8", card)
	for part_: Array in [[weight, 0.016, -0.025, "deco"], [line, 0.0095, 0.012, "typed"]]:
		var label := words(part_[0], part_[1], Vector3(0, 0.001, part_[2]), Color("402018"), part_[3], card)
		label.rotation.x = -PI / 2.0
		label.width = 0.12 / label.pixel_size
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.line_spacing = -8.0
	card.pose = Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0, -0.075, -0.22))
	return card
