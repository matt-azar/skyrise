extends Prop
## The contest board. The number of callers goes up by one now and then,
## though nothing rings.

const WINNER := 1
const TALLEST := 99999

var callers := 4107

var _digits: Array[Label3D] = []
var _bulbs: Array[StandardMaterial3D] = []
var _since := 0.0
var _wait := 25.0
var _tries := 0


func _ready() -> void:
	remember()
	for i: int in 5:
		_digits.append(words("0", 0.27, Vector3(-0.56 + i * 0.28, 0.44, 0.079), Color("f4e8cc"), "bold"))
	words("HOLD THE DIAL", 0.15, Vector3(0, 0.82, 0.075), Color("ffe2b0"), "round")
	words("CALLERS SO FAR", 0.07, Vector3(-0.0, 0.185, 0.075), Color("f0d0a0"), "sign")
	words("CALL", 0.045, Vector3(0.82, 0.29, 0.075), Color("f4e8cc"), "sign")
	for i: int in 2:
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color("ffdca0")
		glow.emission_enabled = true
		glow.emission = Color("ffb858")
		_bulbs.append(glow)
	for i: int in 22: # A row above and a row below.
		var bulb := ball(0.019, Vector3(-1.0 + (i % 11) * 0.2, 0.985 if i < 11 else 0.075, 0.075), "chrome")
		bulb.material_override = _bulbs[i % 2]
	handle("Enter the contest", Vector3(0.24, 0.24, 0.16), Vector3(0.82, 0.42, 0.12), _enter)
	_show()


func capture() -> Variant:
	return callers


func restore(state: Variant) -> void:
	callers = int(state)
	_show()


func _process(delta: float) -> void:
	_since += delta
	var step := int(_since * 1.6) % 2
	if (int((_since - delta) * 1.6) % 2) != step or _since == delta:
		_bulbs[step].emission_energy_multiplier = 1.8
		_bulbs[1 - step].emission_energy_multiplier = 0.25
	if _since > _wait:
		_since = 0.0
		_wait = randf_range(28.0, 75.0)
		count_up()


func count_up() -> void:
	callers = (callers + 1) % TALLEST
	sound("radio_tote", Vector3(0, 0.44, 0.1), -11.0)
	_show()
	for digit: Label3D in _digits:
		digit.scale.y = 0.15
		create_tween().tween_property(digit, "scale:y", 1.0, 0.22)


func _enter(_player: Player) -> void:
	sound("button", Vector3(0.82, 0.42, 0.12), -8.0)
	count_up()
	_tries += 1
	var here := _with_comma(callers)
	var next := _with_comma(callers + 1)
	if _tries == 4:
		Captions.say(self, "You are caller %s. Caller %s was Ivy." % [here, next], 5.0)
		await get_tree().create_timer(1.2, false).timeout
		count_up()
	else:
		Captions.say(self, "You are caller %s. We are looking for caller %s." % [here, next], 5.0)


static func _with_comma(number: int) -> String:
	return "%d,%03d" % [number / 1000, number % 1000]


func _show() -> void:
	var text := "%05d" % callers
	for i: int in 5:
		_digits[i].text = text[i]
