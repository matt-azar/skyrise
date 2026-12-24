class_name RomeCaesarSupper
extends Prop
## The dish in the middle of the table, for sharing: bread, figs, olives and one large fish.

const SAID: Dictionary[String, Array] = {
	"bread": ["Bread, scored in eight. Somebody has counted the guests.", "Still warm.", "One piece is left. Everyone looks at it. Nobody takes it."],
	"figs": ["A fig from Tusculum.", "Another. They are very good.", "There were eight figs."],
	"olives": ["An olive. The stones go in the little dish.", "An olive. You keep the stone, like evidence.", "An olive."],
}

var eaten: Dictionary[String, int] = {"bread": 0, "figs": 0, "olives": 0}

var _pieces: Dictionary[String, Array] = {"bread": [], "figs": [], "olives": []}


func _ready() -> void:
	for i: int in 8: # A round loaf in wedges.
		var a := TAU * i / 8.0
		var wedge := pivot(Vector3(-0.21, 0.725, 0.12))
		wedge.rotation.y = a
		var slice := part(Shapes.prism(PackedVector2Array([Vector2(0.008, 0), Vector2(0.108, -0.04), Vector2(0.118, 0), Vector2(0.108, 0.04)]), 0.05, Blocks.material("#a9713a r0.95")), Vector3(0, 0.025, 0), wedge)
		slice.rotation.x = -PI / 2.0
		_pieces.bread.append(wedge)
	for i: int in 8:
		var a := TAU * i / 8.0
		var fig := pivot(Vector3(0.2 + cos(a) * 0.055, 0.745 + (0.03 if i % 4 == 0 else 0.0), 0.16 + sin(a) * 0.055))
		part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.018, 0.004), Vector2(0.024, 0.018), Vector2(0.016, 0.034), Vector2(0.004, 0.046), Vector2(0, 0.05)]), Blocks.material("#4a2740 r0.6"), 12), Vector3.ZERO, fig)
		_pieces.figs.append(fig)
	for i: int in 14:
		var olive := pivot(Vector3(0.02 + cos(i * 2.4) * 0.011 * sqrt(i), 0.752, 0.31 + sin(i * 2.4) * 0.011 * sqrt(i)))
		part(Shapes.sphere(Vector3(0.018, 0.014, 0.014), Blocks.material("#4d5a26 r0.35" if i % 3 else "#2b2030 r0.35"), 8), Vector3.ZERO, olive)
		_pieces.olives.append(olive)
	handle("Tear off some bread", Vector3(0.26, 0.12, 0.26), Vector3(-0.21, 0.77, 0.12), func(_player: Player) -> void: eat("bread"))
	handle("Eat a fig", Vector3(0.2, 0.14, 0.2), Vector3(0.21, 0.77, 0.16), func(_player: Player) -> void: eat("figs"))
	handle("Try an olive", Vector3(0.14, 0.1, 0.12), Vector3(0.02, 0.77, 0.32), func(_player: Player) -> void: eat("olives"))
	remember()
	_show()


func eat(what: String) -> void:
	var left := _pieces[what].size() - eaten[what]
	if left <= (1 if what == "bread" else 0):
		eaten[what] = 0
		Captions.say(self, SAID.bread[2] if what == "bread" else "The dish is full again. You were looking at the ceiling.", 3.6)
		_refill()
		return
	eaten[what] += 1
	sound("rome_caesar_bite", Vector3(0, 0.8, 0.1), -10.0, randf_range(0.9, 1.1))
	var lines: Array = SAID[what]
	if eaten[what] <= 2:
		Captions.say(self, lines[eaten[what] - 1], 3.0)
	elif eaten[what] == 8 and what == "figs":
		Captions.say(self, lines[2], 3.0)
	_show()


func _refill() -> void:
	var rome := Rome.of(self)
	if rome != null:
		rome.when_unseen(self, Vector3(0, 0.8, 0.15), _show)
	else:
		_show()


func _show() -> void:
	for what: String in _pieces:
		for i: int in _pieces[what].size():
			(_pieces[what][i] as Node3D).visible = i >= eaten[what]


func capture() -> Dictionary:
	return {"eaten": eaten}


func restore(state: Dictionary) -> void:
	var old: Dictionary = state.get("eaten", {})
	for what: String in eaten:
		eaten[what] = clampi(int(old.get(what, 0)), 0, _pieces[what].size())
	_show()
