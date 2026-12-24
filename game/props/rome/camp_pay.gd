class_name RomeCampPay
extends Prop
## Pay day. Six cohorts were promised ten coins each, and there are thirty.
## "For I can raise no money by vile means."

const COHORTS := 6
const COINS := 30
const OWED := 10
const TOP := 0.812
const HINT := "[A] [D]  Choose a cohort      [W]  Pay a coin      [S]  Take one back      [Esc]  Leave it"
const DONE := "[Space]  Sweep it all back      [S]  Take one back      [Esc]  Let it stand"

var paid: Array[int] = []
var chosen := 2
var settled := false

var _station: PropStation
var _coins: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _counts: Array[Label3D] = []
var _voice: Voice
var _since := 0.0


func _ready() -> void:
	for i: int in COHORTS:
		paid.append(0)
		var x := _place(i)
		cylinder(0.058, 0.004, Vector3(x, TOP + 0.002, -0.1), "#4a2f1e r0.8")
		var name_ := words(["I", "II", "III", "IV", "V", "VI"][i], 0.045, Vector3(x, TOP + 0.002, 0.0), Color("d0bd90"), "serif_bold")
		name_.rotation.x = -PI / 2.0
		var many := words("", 0.026, Vector3(x, TOP + 0.002, 0.045), Color("b79a68"), "serif")
		many.rotation.x = -PI / 2.0
		_counts.append(many)
	for i: int in COINS:
		var coin := cylinder(0.0165, 0.0045, Vector3.ZERO, "#b0a68c r0.32 m0.85" if i % 5 else "#9a8a5c r0.35 m0.85")
		_coins.append(coin)
	_ring = part(Shapes.tube(PackedVector3Array(range(25).map(func(i: int) -> Vector3: return Vector3(sin(TAU * i / 24.0) * 0.066, 0, cos(TAU * i / 24.0) * 0.066))), 0.003, Blocks.material("#ffc25a r0.4 g1.2"), 5), Vector3.ZERO)
	_ring.visible = false
	_voice = Voice.add_to(self, Vector3(0, 1.5, 0.4))
	_station = station("Pay the army", HINT, Vector3(1.7, 0.26, 0.66), Vector3(0, 0.9, 0), Vector3(0, 1.5, 0.62), Vector3(0, TOP, 0.0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_ring.visible = true
		_show())
	_station.finished.connect(func() -> void:
		_ring.visible = false
		_station.hint = HINT)
	remember()
	_show()


func _place(i: int) -> float:
	return (i - (COHORTS - 1) / 2.0) * 0.235


func left() -> int:
	return COINS - paid.reduce(func(sum: int, many: int) -> int: return sum + many, 0) as int


func _process(delta: float) -> void:
	_since += delta


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		chosen = maxi(chosen - 1, 0)
	elif event.is_action_pressed(&"right"):
		chosen = mini(chosen + 1, COHORTS - 1)
	elif event.is_action_pressed(&"forward") or (RomeCampKit.fire(event) and left() > 0):
		_pay(1)
	elif event.is_action_pressed(&"back"):
		_pay(-1)
	elif RomeCampKit.fire(event) and left() == 0 and _since > 0.6:
		paid.fill(0)
		settled = false
		sound("rome_camp_coin", Vector3(0, TOP, 0), 0.0, 0.8)
		_station.say_hint(HINT)
	else:
		return
	_show()


func _pay(by: int) -> void:
	if by > 0 and left() <= 0:
		Captions.say(self, "There are no more. There were never more.")
		return
	if by < 0 and paid[chosen] <= 0:
		return
	if by > 0 and paid[chosen] >= OWED:
		Captions.say(self, "They have what they were promised. Somebody else hasn't.")
		return
	paid[chosen] += by
	_since = 0.0
	sound("rome_camp_coin", Vector3(_place(chosen), TOP, -0.1), -4.0, randf_range(0.94, 1.08))
	if left() == 0:
		settled = true
		_station.say_hint(DONE)
		Captions.say(self, verdict(), 6.0)
		_speak_later()
		var rome := Rome.of(self)
		if rome != null:
			rome.tell(&"paid", {"cohorts": paid})


func _speak_later() -> void:
	await get_tree().create_timer(5.0, false).timeout
	if _station.in_use():
		_voice.speak("rome_camp_guard/vile")


func verdict() -> String:
	var full := paid.filter(func(many: int) -> bool: return many == OWED).size()
	var none := paid.filter(func(many: int) -> bool: return many == 0).size()
	if paid.min() == paid.max():
		return "Five each. Perfectly fair. They were promised ten."
	if full == 3 and none == 3:
		return "Half the army is paid. The other half is watching."
	if none > 0:
		return "%d cohort%s will fight for nothing. That is called patriotism." % [none, "" if none == 1 else "s"]
	return "Everybody gets something, and everybody can count."


func _show() -> void:
	_ring.position = Vector3(_place(chosen), TOP + 0.005, -0.1)
	var number := 0
	for i: int in COHORTS:
		_counts[i].text = "%d of %d" % [paid[i], OWED]
		for k: int in paid[i]:
			_coins[number].position = Vector3(_place(i) + 0.0022 * sin(k * 2.7 + i), TOP + 0.0065 + k * 0.0047, -0.1 + 0.0022 * cos(k * 3.1))
			number += 1
	var rest := COINS - number
	for k: int in rest: # In a short row, near whoever is paying.
		_coins[number + k].position = Vector3(-0.1 + 0.04 * (k / 5), TOP + 0.003 + (k % 5) * 0.0047, 0.2)


func capture() -> Dictionary:
	return {"paid": paid, "settled": settled}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("paid", [])
	for i: int in mini(saved.size(), COHORTS):
		paid[i] = int(saved[i])
	settled = bool(state.get("settled", false))
	_show()
