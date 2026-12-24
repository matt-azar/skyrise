class_name RomeCaesarStrongbox
extends Prop
## The family strongbox. Five letter wheels. It opens for the word the last slip hints at.

const WORD := "HEART"
const TRIED: Dictionary[String, String] = {
	"ROMAN": "No. Everyone tries that.", "GAULS": "No. They were spent years ago.", "MONEY": "No. That is not what it lacks.", "CROWN": "No. Three times, no.",
	"BRAIN": "No, but fair.", "LIVER": "No. It has one of those.",
}

var dials: Array[int] = [2, 17, 14, 22, 13] # It was left at CROWN.
var open := false
var emptied := false

var _station: PropStation
var _wheels: Array[Node3D] = []
var _choice := 0
var _lid: Node3D
var _heart: Node3D
var _take: Interactable
var _mark: MeshInstance3D
var _beat := 0.0


func _ready() -> void:
	_station = station("Turn the letters on the strongbox", "[A] [D]  Choose a wheel      [W] [S]  Turn it      [Esc]  Leave", Vector3(0.8, 0.36, 0.12), Vector3(0, 0.45, 0.4), Vector3(0, 0.86, 1.05), Vector3(0, 0.45, 0.3))
	_station.field_of_view = 36.0
	_station.pressed.connect(_press)
	_station.began.connect(_place_mark)
	_station.finished.connect(func() -> void: _mark.visible = false)
	for i: int in 5:
		var wheel := pivot(Vector3((i - 2) * 0.115, 0.45, 0.32))
		var drum := cylinder(0.075, 0.09, Vector3.ZERO, "#b8923f r0.4 m0.5", wheel)
		drum.rotation.z = PI / 2.0
		for k: int in 26:
			var a := TAU * k / 26.0
			var letter := words(String.chr(65 + k), 0.021, Vector3(0, sin(a) * 0.0758, cos(a) * 0.0758), Color("2a1a10"), "serif_bold", wheel)
			letter.pixel_size = 0.032 / 64.0 if k == dials[i] else 0.018 / 64.0
			letter.rotation.x = -a
			letter.visibility_range_end = 5.0
			letter.name = "Letter%d" % k
		_wheels.append(wheel)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.66, 0.03, 0.02), Vector3(0, 0.45 + side * 0.048, 0.4), "#34322f r0.6 m0.6")
	_mark = box(Vector3(0.03, 0.012, 0.02), Vector3(0, 0.525, 0.4), "#a02a1e r0.4 g0.4")
	_mark.visible = false
	_lid = pivot(Vector3(0, 0.72, -0.3))
	rounded(Vector3(1.08, 0.09, 0.68), 0.02, Vector3(0, 0.045, 0.32), "rome_timber_moving", _lid)
	for x: float in [-0.4, 0.0, 0.4]:
		box(Vector3(0.07, 0.1, 0.7), Vector3(x, 0.045, 0.32), "#34322f r0.6 m0.6", _lid)
	var studs: Array[float] = [0.06, 0.32, 0.58]
	for z: float in studs:
		for x: float in [-0.4, 0.0, 0.4]:
			ball(0.017, Vector3(x, 0.094, z), "#7a5a30 r0.42 m0.85", _lid)
	_heart = pivot(Vector3(0, 0.757, 0.06))
	_heart.rotation = Vector3(-PI / 2.0, 0.3, 0)
	RomeCaesarBeast._heart_shape(_heart, 1.7)
	_take = handle("Take the clay heart", Vector3(0.7, 0.4, 0.5), Vector3(0, 0.78, 0.02), func(player: Player) -> void: take(player))
	remember()
	_show()


func letters() -> String:
	var made := ""
	for dial: int in dials:
		made += String.chr(65 + dial)
	return made


func _press(event: InputEvent) -> void:
	if open:
		return
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	var turn := int(event.is_action_pressed(&"back", true)) - int(event.is_action_pressed(&"forward", true))
	if step != 0:
		_choice = posmod(_choice + step, 5)
		_place_mark()
	elif turn != 0:
		dials[_choice] = posmod(dials[_choice] + turn, 26)
		sound("rome_caesar_click", Vector3(0, 0.45, 0.4), -8.0, 0.85)
		_turn_wheel(_choice, true)
		if letters() == WORD:
			_unlock()
		elif TRIED.has(letters()):
			Captions.say(self, TRIED[letters()], 3.0)


func _place_mark() -> void:
	_mark.visible = not open
	_mark.position.x = (_choice - 2) * 0.115


func _turn_wheel(i: int, smoothly := false) -> void:
	var to := TAU * dials[i] / 26.0
	for k: int in 26:
		(_wheels[i].get_node("Letter%d" % k) as Label3D).pixel_size = (0.034 if k == dials[i] else 0.018) / 64.0
	if smoothly:
		var now := _wheels[i].rotation.x
		while to - now > PI:
			to -= TAU
		while to - now < -PI:
			to += TAU
		create_tween().tween_property(_wheels[i], "rotation:x", to, 0.08)
	else:
		_wheels[i].rotation.x = to


func _unlock() -> void:
	open = true
	_station.leave()
	_station.enabled = false
	sound("rome_caesar_unlock", Vector3(0, 0.6, 0.3), -2.0)
	fact("rome_strongbox_open")
	Captions.say(self, "Caesar's strongbox. No gold. One heart, of clay.", 4.6)
	var lifting := create_tween().set_trans(Tween.TRANS_SINE)
	lifting.tween_property(_lid, "rotation:x", deg_to_rad(-98), 1.4)
	_show(false)


func take(player: Player) -> void:
	emptied = true
	Hands.of(player).take(make_heart())
	sound("rome_caesar_heartbeat", Vector3(0, 0.7, 0), -6.0)
	Captions.say(self, "It is warm. There is an ox in the kitchen court that could use it.", 4.6)
	_show(false)


static func make_heart() -> Held:
	var held := Held.new(&"clay_heart", "Clay heart", Vector3(0.09, 0.11, 0.07))
	var shape := Node3D.new()
	shape.position.y = 0.055
	held.add_child(shape)
	RomeCaesarBeast._heart_shape(shape, 1.4)
	held.verb = "Listen"
	held.on_use = func(player: Player) -> void:
		Sounds.play(player, "rome_caesar_heartbeat", Vector3(0, 1.4, -0.3), -4.0)
		Captions.say(player, "It is only clay. It is keeping very good time.", 3.4)
	return held


func _show(quickly := true) -> void:
	for i: int in 5:
		_turn_wheel(i)
	if quickly:
		_lid.rotation.x = deg_to_rad(-98) if open else 0.0
	_station.enabled = not open
	_heart.visible = open and not emptied
	_take.enabled = open and not emptied
	set_process(open and not emptied)


func _process(delta: float) -> void:
	_beat = fmod(_beat + delta, 1.1)
	_heart.scale = Vector3.ONE * (1.0 + 0.05 * exp(-_beat * 9.0) + 0.035 * exp(-absf(_beat - 0.28) * 16.0))


func capture() -> Dictionary:
	return {"dials": dials, "open": open, "emptied": emptied and RomeCaesarHouse.has_heart(self)}


## A heart that was carried off and never put back is found in the box again.
func restore(state: Dictionary) -> void:
	var old: Array = state.get("dials", dials)
	for i: int in 5:
		dials[i] = posmod(int(old[i]), 26)
	open = bool(state.get("open", false))
	emptied = bool(state.get("emptied", false))
	_show()
