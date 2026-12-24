class_name CasinoNeonLetter
extends Prop
## A letter off some sign that is gone. Three of them are warm, though they aren't wired to
## anything. From the lawn chair they stand in a row.

const GROUP := &"casino_neon_letters"

@export var letter := "I"
@export var warm := false
@export var at := Vector3(0, 0.5, 0)
@export var tall := 0.5

var lit := false

var _glass := CasinoNeonLook.Glass.new()
var _next := false


func _ready() -> void:
	var known: Dictionary = CasinoNeonLook.data().letters[letter]
	for flat: Array in known.strokes:
		var line := PackedVector2Array()
		for point: Vector2 in CasinoNeonLook.line_of(flat):
			line.append(Vector2(at.x + (point.x - float(known.wide) / 2.0) * tall, at.y + point.y * tall))
		_glass.add(line, at.z + 0.05, Color("ffb45c"), 1048575, 0.0, 0.03, 0.01, 0.16)
	_glass.build(self)
	handle("Touch the letter", Vector3(tall * 0.8 + 0.1, tall + 0.08, 0.2), at + Vector3(0, tall / 2.0, 0.02), func(_player: Player) -> void:
		sound("casino_neon_tap", at)
		Captions.say(self, "Warm. It isn't wired to anything." if warm else "Cold tin, and a little rust on your fingers."))
	if warm:
		add_to_group(GROUP)
		set_process(false)
		FloorManager.when_complete(func() -> void:
			var chair := get_tree().get_first_node_in_group(&"casino_neon_chair")
			if chair != null:
				(chair as CasinoNeonChair).filled.connect(func(now: bool) -> void:
					_next = now
					set_process(true)))


## Lights, or goes out, only while nobody sees it.
func _process(_delta: float) -> void:
	var casino := Casino.of(self)
	if _next == lit:
		set_process(false)
	elif casino == null or not casino.is_watched(to_global(at + Vector3(0, tall / 2.0, 0.1))):
		show_lit(_next)
		set_process(false)


func show_lit(now: bool) -> void:
	lit = now
	_glass.power(0.55 if lit else 0.0)
