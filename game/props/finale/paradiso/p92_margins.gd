class_name P92Margins
extends Prop
## What can be found in the margins of 92: five words that light when touched and send lights up, the
## eagle's eye with the six souls that make it, and a snail.

const WORDS: Array[Vector3] = [Vector3(35.6, -0.1, 17.0), Vector3(35.6, 0.18, 8.4), Vector3(35.6, 0.04, -0.2), Vector3(35.6, -0.16, -8.8), Vector3(35.6, 0.01, -17.4)]
const PITCHES: Array[float] = [1.0, 1.1225, 1.26, 1.4983, 1.6818]
const PUPIL := Vector3(-24.5, -0.05, 15.0)
## From the beak outward, as the eagle names them.
const BROW: Array[Vector3] = [Vector3(-27.63, 0.17, 13.53), Vector3(-26.33, 0.16, 12.23), Vector3(-24.5, 0.07, 11.75), Vector3(-22.67, -0.03, 12.23), Vector3(-21.37, -0.04, 13.53)]
const NAMES: Array[String] = [
	"“He who is shining in the midst as pupil\nWas once the singer of the Holy Spirit.”",
	"“He that approacheth nearest to my beak\nDid the poor widow for her son console.”",
	"“Did death postpone by penitence sincere.”",
	"“With the laws and me,\nBecame a Greek by ceding to the pastor.”",
	"“Guglielmo was, whom the same land deplores\nThat weepeth Charles and Frederick yet alive.”",
	"“Who would believe, down in the errant world,\nThat e’er the Trojan Ripheus in this round\nCould be the fifth one of the holy lights?”",
]
const SPARKS := 22

var lit: Array[bool] = [false, false, false, false, false]

var _gold: ShaderMaterial
var _glows: Array[float] = [0, 0, 0, 0, 0]
var _eye: FinaleSouls
var _flare: Array[float] = [0, 0, 0, 0, 0, 0]
var _sparks: FinaleSouls
var _spark_time := -1.0
var _spark_from := Vector3.ZERO


func _ready() -> void:
	remember()
	_gold = FinaleGround.of(self).material_of("p92_gold")
	for i: int in WORDS.size():
		handle("Touch the word", Vector3(5.4, 0.7, 5.4), WORDS[i] + Vector3.UP * 0.2, touch_word.bind(i))
	_stones()
	var places: Array[Vector3] = []
	for i: int in SPARKS:
		places.append(Vector3.DOWN * 50.0)
	_sparks = FinaleSouls.crowd(places, Color("#ffe0a0"), 0.5, 7)
	add_child(_sparks)
	_sparks.roam(Vector3(35, 10, 0), 60.0)
	_sparks.visible = false
	_shine()


func _stones() -> void:
	var glass := P92Book.of(self).metal(Color("#f7ead0"))
	var red := P92Book.of(self).metal(Color("#c4243a"))
	var places: Array[Vector3] = [PUPIL + Vector3.UP * 0.32]
	for at: Vector3 in BROW:
		places.append(at + Vector3.UP * 0.30)
	for i: int in places.size():
		var wide := 0.62 if i == 0 else 0.46
		var stone := part(Shapes.sphere(Vector3(wide * 2.0, wide * 1.1, wide * 2.0), Blocks.material("stone")), places[i] - Vector3.UP * 0.26)
		stone.material_override = glass if i == 0 else red # "A little ruby each."
		stone.visibility_range_end = 0.0
		handle("Touch the light", Vector3(1.1, 0.9, 1.1), places[i], touch_soul.bind(i))
	_eye = FinaleSouls.crowd(places, Color("#ffe6b4"), 0.75)
	_eye.value(&"drift", 0.02)
	add_child(_eye)
	_eye.put(0, places[0], 1.15)


func touch_word(_player: Player, which: int) -> void:
	lit[which] = true
	_glows[which] = 1.0
	sound("finale_p92_bell", WORDS[which] + Vector3.UP, -5.0, PITCHES[which])
	if lit.count(false) == 0: # The whole sentence answers.
		for i: int in lit.size():
			get_tree().create_timer(0.55 + i * 0.28).timeout.connect(func() -> void:
				_glows[i] = 1.0
				sound("finale_p92_bell", WORDS[i] + Vector3.UP, -9.0, PITCHES[i]))
	_spark_from = WORDS[which]
	_spark_time = 0.0
	_sparks.visible = true


func touch_soul(_player: Player, which: int) -> void:
	Captions.say(self, NAMES[which], 6.5)
	sound("finale_p92_bell", BROW[maxi(which - 1, 0)], -7.0, [0.5, 0.75, 0.841, 0.944, 1.0, 1.122][which])
	_answer(which)
	if which in [1, 5]: # Trajan and Ripheus move together, "even as the winking of the eyes concords".
		_answer(6 - which)


func _answer(which: int) -> void:
	_flare[which] = 1.0
	var act := FinaleAct.here(self) as P92Speech
	if act != null:
		act.flare(which)


func _process(delta: float) -> void:
	var moving := false
	for i: int in _glows.size():
		if _glows[i] > 0.0:
			_glows[i] = maxf(_glows[i] - delta * 0.35, 0.0)
			moving = true
	if moving:
		_shine()
	for i: int in _flare.size():
		if _flare[i] > 0.0:
			_flare[i] = maxf(_flare[i] - delta * 0.18, 0.0)
			var up := smoothstep(0.0, 0.5, _flare[i]) * (0.8 + 0.2 * sin(_flare[i] * 70.0))
			_eye.put(i, _eye.places[i], (1.15 if i == 0 else 0.75) * (1.0 + 1.6 * up))
	if _spark_time >= 0.0:
		_spark_time += delta
		for i: int in SPARKS:
			var t := clampf(_spark_time * 0.24 - i * 0.012, 0.0, 1.0)
			var a := i * 2.4 + t * 5.0
			var wide := lerpf(2.3, 0.4, t) + sin(t * PI) * 1.8
			_sparks.put(i, _spark_from + Vector3(cos(a) * wide, 0.2 + t * t * 34.0, sin(a) * wide - t * t * 16.0))
			_sparks.tint(i, Color("#ffe0a0"), sin(PI * clampf(t * 1.02, 0.0, 1.0)))
		if _spark_time > 6.0:
			_spark_time = -1.0
			_sparks.visible = false


func _shine() -> void:
	var values: Array[Vector4] = []
	for i: int in WORDS.size():
		var at := to_global(WORDS[i])
		values.append(Vector4(at.x, at.y, at.z, (0.55 if lit[i] else 0.0) + _glows[i] * 1.1))
	_gold.set_shader_parameter(&"words", values)


func capture() -> Variant:
	return lit.duplicate()


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), lit.size()):
		lit[i] = bool(state[i])
	_shine()
