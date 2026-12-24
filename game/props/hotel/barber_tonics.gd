extends Prop
## Bottles of tonic to take down, splash on and put back.

const TONICS: Array[Array] = [
	["Merrow's Bay Water", "#2f6a58 r0.1 a0.85", "Salt, cloves, and a harbor early in the day."],
	["Dr. Pell's Restorative", "#8a4a1c r0.1 a0.88", "It stings. For a moment you remember a telephone number."],
	["Violet Hour", "#5a3a78 r0.1 a0.85", "Violets, and under them, cold stone."],
	["Old Lamplight", "#b8862c r0.1 a0.85", "Paraffin and oranges. The room seems a little warmer."],
	["Second Wind", "#a8c4c8 r0.1 a0.75", "Peppermint. Somewhere behind you, somebody else breathes in."],
	["Gentleman's Alibi", "#201c22 r0.12", "It smells of having been somewhere else all evening."],
]
const STEP := 0.105

var _bottles: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in TONICS.size():
		var at := Vector3((i - 2.5) * STEP, 0.02, 0)
		var bottle := pivot(at)
		_fill(bottle, i)
		_bottles.append(bottle)
		_handles.append(handle("Take " + String(TONICS[i][0]), Vector3(0.095, 0.26, 0.1), at + Vector3(0, 0.12, 0), func(player: Player) -> void: _use(i, player)))


func _use(i: int, player: Player) -> void:
	var held := Hands.carried(self)
	var is_mine := held != null and held.id == StringName("tonic:%d" % i)
	sound("hotel_lib_piece", _bottles[i].position, -8.0, 1.7)
	if is_mine:
		Hands.of(player).discard()
		_bottles[i].show()
		_handles[i].prompt = "Take " + String(TONICS[i][0])
	elif _bottles[i].visible:
		_bottles[i].hide()
		_handles[i].prompt = "Put it back"
		Hands.of(player).take(_make(i))
	else:
		_bottles[i].show() # Dropped somewhere. There is always another.
		_handles[i].prompt = "Take " + String(TONICS[i][0])


func _make(i: int) -> Held:
	var held := Held.new(StringName("tonic:%d" % i), TONICS[i][0], Vector3(0.08, 0.22, 0.08))
	_fill(held, i)
	held.verb = "Splash some on"
	held.on_use = func(player: Player) -> void:
		Sounds.play(held, "splat", Vector3.ZERO, -20.0, 1.7)
		Captions.say(player, TONICS[i][2])
		var tween := held.create_tween()
		tween.tween_property(held, "rotation:z", 1.0, 0.18)
		tween.tween_property(held, "rotation:z", 0.0, 0.3)
	return held


func _fill(bottle: Node3D, i: int) -> void:
	var wide := 0.036 + 0.004 * (i % 3)
	var tall := 0.13 + 0.02 * (i % 2)
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(wide, 0), Vector2(wide, tall * 0.8), Vector2(wide * 0.8, tall * 0.95), Vector2(0.013, tall), Vector2(0.012, tall + 0.05), Vector2(0.0, tall + 0.05)])
	Blocks.add_mesh(bottle, "Glass", Shapes.lathe(outline, Blocks.material(TONICS[i][1]), 16), Vector3.ZERO)
	Blocks.add_mesh(bottle, "Cap", Shapes.lathe(PackedVector2Array([Vector2(0.016, 0), Vector2(0.018, 0.02), Vector2(0.008, 0.035), Vector2(0, 0.036)]), Blocks.material("hotel_gold"), 12), Vector3(0, tall + 0.048, 0))
	Blocks.add_mesh(bottle, "Label", Shapes.lathe(PackedVector2Array([Vector2(wide + 0.0008, tall * 0.2), Vector2(wide + 0.0008, tall * 0.68)]), Blocks.material("#e9dcb8 r0.8"), 16), Vector3.ZERO)
	var label := Label3D.new()
	label.text = String(TONICS[i][0]).replace(" ", "\n")
	label.font = Lettering.font("deco")
	label.font_size = 40
	label.pixel_size = 0.00028
	label.outline_size = 0
	label.line_spacing = -8.0
	label.modulate = Color("4a1a1a")
	label.position = Vector3(0, tall * 0.44, wide + 0.002)
	label.visibility_range_end = 2.5
	bottle.add_child(label)
