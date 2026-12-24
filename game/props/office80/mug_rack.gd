extends Prop
## Eight mugs on pegs. Everybody has one. Ivy's is wet.

const IVY := 7

var _mugs: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in 8:
		var hook := pivot(_hook(i))
		var mug := Office80Cup.mug_body(self, i)
		hook.add_child(mug)
		# Hung by the handle, turned so the words can be read.
		mug.position = Vector3(-0.012, -0.058, 0.052)
		mug.rotation = Vector3(0.1, 0.03 + 0.08 * sin(i * 4.0), 0.0)
		mug.visibility_range_end = 25.0
		_mugs.append(hook)
		_handles.append(handle("", Vector3(0.12, 0.13, 0.12), _hook(i) + Vector3(0, -0.02, 0.06), _use.bind(i)))
		_describe(i)
	var drops: Array = []
	for i: int in 11:
		var a := i * 1.9
		drops.append([Shapes.sphere(Vector3(0.005, 0.008 + i % 3 * 0.003, 0.004), Blocks.material("#dcecf2 r0.02 a0.7"), 8),
			Office80Breaks.at(sin(a) * 0.041 - 0.012, -0.05 + fposmod(i * 0.031, 0.08), 0.052 + absf(cos(a)) * 0.041)])
	part(Office80Breaks.join(drops), Vector3.ZERO, _mugs[IVY]).visibility_range_end = 5.0


func _process(_delta: float) -> void:
	var cup := Hands.carried(self) as Office80Cup
	for i: int in 8:
		if not _mugs[i].visible:
			_handles[i].enabled = cup != null and cup.number == i


static func _hook(i: int) -> Vector3:
	return Vector3(-0.27 + (i % 4) * 0.18, 0.1 if i < 4 else -0.07, 0.02)


func _describe(i: int) -> void:
	_handles[i].prompt = ("Take " if _mugs[i].visible else "Hang up ") + String(Office80Cup.mugs()[i].title).to_lower().replace("ivy", "Ivy").replace("walt", "Walt").replace("gene", "Gene") \
			.replace("dolores", "Dolores").replace("ines", "Ines").replace("marjorie", "Marjorie").replace("brandt", "Brandt").replace("mr.", "Mr.")


func _use(player: Player, i: int) -> void:
	if not _mugs[i].visible and (Hands.of(player).item as Office80Cup).level > 0.0:
		Captions.say(self, "Finish it first.")
		return
	sound("office80_ceramic", _hook(i), -8.0, randf_range(0.95, 1.05))
	if _mugs[i].visible:
		_mugs[i].hide()
		Hands.of(player).take(Office80Cup.mug(self, i))
		if i == IVY:
			Captions.say(self, "It is wet. Someone just rinsed it.")
	else:
		Hands.of(player).discard()
		_mugs[i].show()
	_describe(i)
