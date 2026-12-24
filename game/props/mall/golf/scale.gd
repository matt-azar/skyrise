extends Prop
## Tells you what you would weigh somewhere else.

const PLACES: Array[Array] = [["THE MOON", 28], ["MARS", 64], ["JUPITER", 401], ["PLUTO", 10], ["THE SUN", 4594], ["HERE", 0]]
const Painter := preload("res://game/props/mall/golf/painter.gd")

var _which := -1
var _busy := false
var _needle: Node3D
var _place: Label3D
var _pounds: Label3D


func _ready() -> void:
	var p := Painter.new()
	p.rounded(Vector3(0.6, 0.09, 0.6), 0.03, Vector3(0, 0.045, 0.1), "#8a4ae0", 0.8)
	p.rounded(Vector3(0.5, 0.012, 0.44), 0.005, Vector3(0, 0.094, 0.14), "#120c2c")
	p.rounded(Vector3(0.16, 1.3, 0.1), 0.03, Vector3(0, 0.7, -0.17), "#2c2060")
	p.rod(0.3, 0.1, Vector3(0, 1.52, -0.17), "#ff4fa8", 0.9, Vector3(90, 0, 0), 36)
	p.rod(0.27, 0.02, Vector3(0, 1.52, -0.115), "#fff0d8", 0.85, Vector3(90, 0, 0), 36)
	for i: int in 13:
		var a := deg_to_rad(-120.0 + i * 20.0)
		p.box(Vector3(0.008, 0.04, 0.004), Vector3(sin(a) * 0.235, 1.52 + cos(a) * 0.235, -0.104), "#2c2060", 1.0, Vector3(0, 0, -120.0 * -1.0 - i * 20.0))
	part(p.commit(Painter.material()), Vector3.ZERO)
	_needle = pivot(Vector3(0, 1.52, -0.098))
	box(Vector3(0.01, 0.2, 0.004), Vector3(0, 0.08, 0), "#c01840 g0.8", _needle)
	_needle.rotation.z = deg_to_rad(120)
	_place = words("STEP UP", 0.05, Vector3(0, 1.43, -0.1), Color("2c2060"), "bold")
	_pounds = words("", 0.075, Vector3(0, 1.35, -0.1), Color("c01840"), "bold")
	words("YOUR WEIGHT ON", 0.055, Vector3(0, 1.9, -0.13), Color("ffd890"), "round")
	handle("Weigh yourself", Vector3(0.6, 1.3, 0.3), Vector3(0, 1.1, -0.1), _weigh)


func _weigh(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	_which = (_which + 1) % PLACES.size()
	var pounds: int = PLACES[_which][1]
	_place.text = PLACES[_which][0]
	_pounds.text = ""
	sound("mall_golf_scale", Vector3(0, 1.4, 0), -5.0)
	var tween := create_tween()
	tween.tween_property(_needle, "rotation:z", deg_to_rad(120.0 - 240.0 * minf(pounds / 420.0, 1.0)), 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished
	_pounds.text = "%d LB" % pounds
	_busy = false
	if PLACES[_which][0] == "HERE":
		Captions.say(self, "Here: nothing. It must need a new spring.")
	elif pounds > 420:
		Captions.say(self, "The needle has gone as far as it goes.")
