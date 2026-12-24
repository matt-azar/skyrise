extends Prop
## A penny scale. It gives a weight and a printed fortune, and now and then the
## weight is that of two people.

const FORTUNES: Array[String] = ["You will be on time for once.", "Someone has saved you a seat. Do not sit in it.", "The next car is the one you want.", "You left the lamp on. It is still on.",
	"A long journey, most of it standing.", "Your other glove misses you.", "You are heavier than your footsteps.", "Do not count the stops.", "You will be remembered by your umbrella.",
	"The person behind you is also waiting.", "Good news will come by the last car.", "You have been here before and enjoyed it."]
const DIAL := Vector3(0, 1.42, 0.065)

var visits := 0

var _station: PropStation
var _needle: Node3D
var _weight := 0.0
var _shown := 0.0
var _speed := 0.0
var _basis_weight := 148.0


func _ready() -> void:
	remember()
	var face := cylinder(0.19, 0.008, DIAL, "#efe6cc r0.4")
	face.rotation.x = PI / 2.0
	for i: int in 13:
		var a := _angle(i * 25.0)
		words(str(i * 25) if i % 2 == 0 else "|", 0.032 if i % 2 == 0 else 0.018, DIAL + Vector3(-sin(a), cos(a), 0) * 0.15 + Vector3(0, 0, 0.006), Color("231d18"), "bold")
	words("HONEST WEIGHT", 0.03, DIAL + Vector3(0, -0.07, 0.006), Color("7a2018"), "serif_bold")
	words("YOUR WEIGHT & FORTUNE", 0.04, Vector3(0, 1.72, 0.085), Color("d9b45e"), "serif_bold")
	words("1¢", 0.09, Vector3(0, 1.02, 0.125), Color("d9b45e"), "serif_bold")
	_needle = pivot(DIAL + Vector3(0, 0, 0.012))
	box(Vector3(0.008, 0.15, 0.003), Vector3(0, 0.06, 0), "#7a2018 r0.4", _needle)
	cylinder(0.014, 0.008, Vector3.ZERO, "brass", _needle).rotation.x = PI / 2.0
	_needle.rotation.z = _angle(0)
	_station = station("Step on the scale", "[Esc]  Step off", Vector3(0.42, 1.7, 0.3), Vector3(0, 0.95, 0.16), Vector3(0, 1.6, 0.62), Vector3(0, 1.42, 0.05))
	_station.began.connect(_step_on)
	_station.finished.connect(func() -> void:
		_weight = 0.0
		sound("subway_scale", Vector3(0, 0.3, 0.2), -12.0, 1.2))
	set_process(false)


func capture() -> Variant:
	return visits


func restore(state: Variant) -> void:
	visits = int(state)


func _angle(pounds: float) -> float:
	return deg_to_rad(150.0 - pounds)


func _step_on() -> void:
	visits += 1
	set_process(true)
	var held := Hands.carried(self)
	_weight = _basis_weight + (held.mass * 2.2 if held != null else 0.0)
	var two := visits % 4 == 0
	if two:
		_weight += 121.0
	sound("subway_coin", Vector3(0, 1.0, 0.1), -10.0)
	sound("subway_scale", Vector3(0, 0.3, 0.2), -5.0)
	await get_tree().create_timer(2.4).timeout
	if _station.in_use():
		sound("subway_plunger", Vector3(0, 1.0, 0.1), -10.0)
		var pounds := roundi(_weight)
		Captions.say(self, ("%d pounds, the two of you. " % pounds if two else "%d pounds. " % pounds) + "The card says: \"%s\"" % FORTUNES[(visits * 5) % FORTUNES.size()], 8.0)


func _process(delta: float) -> void:
	_speed += ((_weight - _shown) * 60.0 - _speed * 5.0) * delta
	_shown += _speed * delta
	_needle.rotation.z = _angle(clampf(_shown, -4.0, 302.0))
	if not _station.in_use() and absf(_shown) < 0.3 and absf(_speed) < 0.5:
		set_process(false)
