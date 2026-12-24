extends Prop
## A plain white cake and a bag of icing that writes a word on it.

const WORDS: Array[String] = ["Merci", "Bravo", "Encore", "For you", "Nobody", "Sorry"]
const CAKE := Vector3(0, 0.02, 0)
const TALL := 0.09
const BAG := Vector3(0.24, 0.035, 0.12)
const PER_LETTER := 0.22

## The word on the cake, or empty.
var written := ""
var next := 0

var _label: Label3D
var _bag: Node3D
var _cake: Interactable
var _writing := false


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.16, 0), Vector2(0.165, 0.008), Vector2(0.16, 0.018), Vector2(0, 0.018)], Vector3.ZERO, "#efeadd r0.22")
	lathe([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.133, 0.01), Vector2(0.132, TALL - 0.012), Vector2(0.122, TALL), Vector2(0, TALL)], CAKE, "#fbf7ee r0.55")
	for i: int in 22:
		var way := TAU * i / 22.0
		for y: float in [0.008, TALL]:
			ball(0.011, CAKE + Vector3(cos(way) * 0.125, y, sin(way) * 0.125), "#a9d0c6 r0.5")
	_label = words("", 0.062, CAKE + Vector3(0, TALL + 0.0025, 0), Color("1f6468"), "script")
	_label.rotation.x = -PI / 2.0
	_bag = pivot(BAG)
	lathe([Vector2(0, 0), Vector2(0.003, 0), Vector2(0.007, 0.03), Vector2(0.03, 0.12), Vector2(0.032, 0.15), Vector2(0.012, 0.165), Vector2(0.02, 0.19), Vector2(0, 0.19)], Vector3.ZERO, "#e8dcc4 r0.9", _bag)
	lathe([Vector2(0.0025, -0.012), Vector2(0.008, 0.028), Vector2(0, 0.028)], Vector3.ZERO, "#c9c8c2 r0.25 m0.9", _bag)
	handle("Write on the cake", Vector3(0.24, 0.1, 0.12), BAG + Vector3(0.04, 0.0, 0), func(_player: Player) -> void: write())
	_cake = handle("", Vector3(0.3, 0.15, 0.24), CAKE + Vector3(-0.02, 0.05, -0.02), func(_player: Player) -> void:
		if _writing:
			return
		if written.is_empty():
			Captions.say(self, "Smooth and white. It is waiting for a word.")
			return
		written = ""
		sound("restaurant_pastry_fold", CAKE, -14.0, 1.2)
		_show())
	Blocks.light_from_probes(self)
	_show()
	_rest()


func capture() -> Variant:
	return {"written": written, "next": next}


func restore(state: Variant) -> void:
	var was := state as Dictionary
	written = String(was.get("written", ""))
	next = int(was.get("next", 0)) % WORDS.size()
	_show()


func write() -> void:
	if _writing:
		return
	_writing = true
	written = WORDS[next]
	next = (next + 1) % WORDS.size()
	var word := written
	var wide := _label.font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, _label.font_size).x * _label.pixel_size
	_label.text = ""
	_bag.rotation = Vector3(0.35, 0, -0.35)
	sound("restaurant_pastry_pipe", CAKE, -10.0)
	var line := create_tween()
	line.tween_property(_bag, "position", CAKE + Vector3(-wide / 2.0, TALL + 0.02, 0), 0.35).set_trans(Tween.TRANS_SINE)
	line.tween_method(func(t: float) -> void:
		var letters := int(t * word.length())
		_label.text = word.left(letters)
		# The words stay centered, so begin where the whole word will begin.
		var so_far := _label.font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _label.font_size).x * _label.pixel_size
		_label.position.x = CAKE.x - (wide - so_far) / 2.0
		_bag.position = CAKE + Vector3(-wide / 2.0 + wide * t, TALL + 0.02, sin(t * word.length() * TAU) * 0.014), 0.0, 1.0, PER_LETTER * word.length())
	line.tween_callback(func() -> void:
		_writing = false
		_show()
		_rest()
		if word == "Nobody":
			Captions.say(self, "It wrote itself, more or less."))


func _rest() -> void:
	_bag.transform = Transform3D(Basis.from_euler(Vector3(0, 0.3, -PI / 2.0)), BAG)


func _show() -> void:
	_label.text = written
	_label.position.x = CAKE.x
	_cake.prompt = "Smooth the icing" if not written.is_empty() else "A plain white cake"
