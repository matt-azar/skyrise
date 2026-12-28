class_name RomeCaesarBeast
extends Prop
## A clay ox that opens, for teaching the reading of entrails. Everything is in it but the heart,
## which is in Caesar's strongbox. It can be put back.

const PARTS: Array[String] = ["The liver", "The lungs", "The stomach", "The gut"]
const SAID: Array[String] = [
	"The liver is smooth, which is a good sign.",
	"The lungs are clear, which is a good sign.",
	"The stomach is full of hay.",
	"The gut has no knots in it.",
]
const PLACES: Array[Vector3] = [Vector3(-0.045, 0.94, 0.174), Vector3(-0.145, 0.99, 0.174), Vector3(0.075, 0.96, 0.174), Vector3(0.02, 0.885, 0.174)]
const HOLLOW := Vector3(-0.055, 1.015, 0.172)

var open := false
var taken: Array[bool] = [false, false, false, false]
var whole := false

var _station: PropStation
var _lid: Node3D
var _organs: Array[Node3D] = []
var _heart: Node3D
var _choice := 0
var _looked := false
var _voice: Voice


func _ready() -> void:
	_station = station("Open the clay ox", "", Vector3(0.8, 0.6, 0.42), Vector3(0, 1.0, 0), Vector3(0.0, 1.22, 0.72), Vector3(0.0, 0.93, 0.08))
	_station.field_of_view = 52.0
	_station.pressed.connect(_press)
	_station.began.connect(_start)
	_station.finished.connect(_close)
	_lid = pivot(Vector3(0, 0.845, 0.206))
	# The piece cut from the flank, swelling a little like the belly it came from.
	for layer: Array in [[1.0, 0.0], [0.86, 0.008], [0.62, 0.014]]:
		var points := PackedVector2Array()
		for i: int in 28:
			points.append(Vector2(cos(TAU * i / 28.0) * 0.176, sin(TAU * i / 28.0) * 0.11) * float(layer[0]))
		part(Shapes.prism(points, 0.012, Blocks.material("#a5613c r0.85")), Vector3(0, 0.115, layer[1]), _lid)
	tube([Vector3(-0.03, 0.17, 0.018), Vector3(-0.02, 0.17, 0.038), Vector3(0.02, 0.17, 0.038), Vector3(0.03, 0.17, 0.018)] as Array[Vector3], 0.005, "#6b3a20 r0.8", _lid)
	for i: int in PARTS.size():
		var organ := pivot(PLACES[i])
		_shape(i, organ)
		_organs.append(organ)
	_heart = pivot(HOLLOW)
	_heart_shape(_heart, 0.92)
	_voice = Voice.add_to(self, Vector3(0, 1.5, 0.3))
	remember()
	_show()


static func _heart_shape(to: Node3D, size: float) -> void:
	for spec: Array in [[Vector3(0.05, 0.062, 0.04), Vector3(0, 0, 0)], [Vector3(0.034, 0.036, 0.034), Vector3(-0.012, 0.024, 0)], [Vector3(0.034, 0.036, 0.034), Vector3(0.012, 0.024, 0)], [Vector3(0.026, 0.034, 0.026), Vector3(0.004, -0.026, 0)]]:
		var lump := MeshInstance3D.new()
		lump.mesh = Shapes.sphere((spec[0] as Vector3) * size, Blocks.material("#8f3224 r0.6"), 14)
		lump.position = (spec[1] as Vector3) * size
		to.add_child(lump)
	var pipe := MeshInstance3D.new()
	pipe.mesh = Shapes.tube(PackedVector3Array([Vector3(0, 0.03, 0) * size, Vector3(0.002, 0.052, 0) * size, Vector3(0.018, 0.058, 0) * size]), 0.007 * size, Blocks.material("#8f3224 r0.6"))
	to.add_child(pipe)


func _shape(i: int, to: Node3D) -> void:
	var clay: String = ["#7d3b26 r0.6", "#c08468 r0.7", "#b5794c r0.7", "#c9996a r0.7"][i]
	match i:
		0:
			for spec: Array in [[Vector3(0.085, 0.045, 0.04), Vector3(0, -0.01, 0)], [Vector3(0.05, 0.035, 0.036), Vector3(-0.032, -0.022, 0.004)]]:
				part(Shapes.sphere(spec[0], Blocks.material(clay), 14), spec[1], to)
		1:
			for side: float in [-1.0, 1.0]:
				part(Shapes.sphere(Vector3(0.042, 0.095, 0.04), Blocks.material(clay), 14), Vector3(side * 0.02, 0, 0), to)
		2:
			part(Shapes.sphere(Vector3(0.1, 0.075, 0.05), Blocks.material(clay), 16), Vector3.ZERO, to)
			tube([Vector3(0.04, 0.02, 0), Vector3(0.06, 0.045, 0), Vector3(0.075, 0.05, 0)] as Array[Vector3], 0.008, clay, to)
		3:
			var path: Array[Vector3] = []
			for k: int in 46:
				var t := k / 45.0
				path.append(Vector3(lerpf(-0.13, 0.13, t), 0.018 * sin(t * TAU * 6.0), 0.01 * cos(t * TAU * 3.0)))
			tube(path, 0.0095, clay, to)


func _start() -> void:
	open = true
	_looked = false
	sound("rome_caesar_clay", Vector3(0, 0.95, 0.1), -6.0)
	create_tween().set_trans(Tween.TRANS_BACK).tween_property(_lid, "rotation:x", deg_to_rad(158), 0.6)
	if Hands.has(self, "clay_heart"):
		_station.say_hint("[E]  Put the heart back      [Esc]  Leave")
		return
	_choice = maxi(taken.find(false), 0)
	_describe()


func _close() -> void:
	open = false
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_lid, "rotation:x", 0.0, 0.4)
	taken = [false, false, false, false]
	_show()


func _describe() -> void:
	if taken.has(false):
		_station.say_hint("[A] [D]  %s      [E]  Lift it out      [Esc]  Leave" % PARTS[_choice])
	else:
		_station.say_hint("[E]  Look for the heart      [Esc]  Leave")
	for i: int in _organs.size():
		_organs[i].scale = Vector3.ONE * (1.12 if i == _choice and not taken[i] else 1.0)


func _press(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0 and taken.has(false):
		_choice = posmod(_choice + step, 4)
		while taken[_choice]:
			_choice = posmod(_choice + step, 4)
		_describe()
	elif event.is_action_pressed(&"fire"):
		if Hands.has(self, "clay_heart"):
			_return_heart()
		elif taken.has(false):
			taken[_choice] = true
			Captions.say(self, SAID[_choice], 2.6)
			sound("rome_caesar_clay", Vector3(0, 0.95, 0.1), -12.0, 1.3)
			_show(true)
			if taken.has(false):
				_choice = taken.find(false)
			_describe()
		else:
			_look()


func _look() -> void:
	if whole:
		Captions.say(self, "The heart is in its place.", 3.4)
	elif not _looked:
		_looked = true
		Captions.say(self, "There is a hollow for the heart, but the heart is missing.", 3.0)
		RomeCaesarHouse.omen(self, "heart", "No heart in it.")
		await get_tree().create_timer(3.2, false).timeout
		if is_inside_tree() and not _voice.is_speaking() and _station.in_use():
			_voice.speak("rome_caesar/no_heart")


func _return_heart() -> void:
	Hands.carried(self) # It is in the hand of whoever is here.
	Hands.of(_station.player).discard()
	whole = true
	RomeCaesarHouse.memory(self)["heart"] = true
	RomeCaesarHouse.omen(self, "heart", "The heart is found.")
	sound("rome_caesar_clay", Vector3(0, 0.95, 0.1), -10.0, 1.3)
	Captions.say(self, "The heart fits. The chickens have started to eat.", 4.0)
	fact("rome_heart_returned")
	_choice = maxi(taken.find(false), 0)
	_describe()
	_show()


## Organs that have been lifted out lie in the dish in front.
func _show(smoothly := false) -> void:
	for i: int in _organs.size():
		var to := Vector3(-0.105 + i * 0.07, 0.855, 0.35) if taken[i] else PLACES[i]
		if smoothly:
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_organs[i], "position", to, 0.35)
		else:
			_organs[i].position = to
	_heart.visible = whole


func capture() -> Dictionary:
	return {"whole": whole}


func restore(state: Dictionary) -> void:
	whole = bool(state.get("whole", false))
	_show()
