extends Prop
## The tip jar. It fills as the tables are served.

var _coins: Node3D


func _ready() -> void:
	var jar := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.056, 0.006), Vector2(0.058, 0.12), Vector2(0.047, 0.14), Vector2(0.05, 0.152), Vector2(0.0485, 0.152), Vector2(0.045, 0.139), Vector2(0.0555, 0.119), Vector2(0.0535, 0.008), Vector2(0, 0.006)]), null, 26), Vector3.ZERO)
	jar.material_override = BarGlass.clear_glass()
	var band := part(Shapes.lathe(PackedVector2Array([Vector2(0.0578, 0.045), Vector2(0.0586, 0.046), Vector2(0.059, 0.094), Vector2(0.0582, 0.095)]), Blocks.material("#e6dabd r0.8"), 26), Vector3.ZERO)
	band.name = "Label"
	words("TIPS", 0.024, Vector3(0, 0.077, 0.0605), Color("26304a"), "hand")
	words("(for lessons)", 0.0125, Vector3(0, 0.056, 0.0605), Color("26304a"), "hand")
	_coins = pivot(Vector3.ZERO)
	handle("Rattle the tip jar", Vector3(0.14, 0.17, 0.14), Vector3(0, 0.08, 0), func(_player: Player) -> void:
		sound("bowling_bar_coin", Vector3(0, 0.05, 0), -8.0)
		var cents := int(LullBarDrinks.memory(self).get("cents", 0))
		Captions.say(self, "One nickel, glued down for luck." if cents == 0 else "%s, and the lucky nickel." % LullBarService.money(cents)))
	var club := Lull.of(self)
	if club != null:
		club.restored.connect(_fill)
		club.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"tip":
				_fill())
	_fill()


func _fill() -> void:
	for old: Node in _coins.get_children():
		old.queue_free()
	var cents := int(LullBarDrinks.memory(self).get("cents", 0))
	var still := pivot(Vector3.ZERO, _coins)
	for i: int in clampi(1 + cents / 20, 1, 44):
		var coin := cylinder(0.0115, 0.002, Vector3(cos(i * 2.4) * 0.034 * sqrt((i % 9) / 8.0), 0.009 + (i / 6) * 0.0032 + 0.0008 * (i % 6), sin(i * 2.4) * 0.034 * sqrt((i % 9) / 8.0)), "#c9ccd0 r0.28 m1" if i % 3 > 0 else "#b8743c r0.3 m1", still)
		coin.rotation = Vector3(0.15 * sin(i * 1.7), 0, 0.15 * cos(i * 2.9))
	for i: int in clampi(cents / 200, 0, 4):
		var fold := box(Vector3(0.05, 0.03, 0.001), Vector3(0.008 * i - 0.01, 0.045 + i * 0.012, 0.006 * i), "#7f9070 r0.85", still)
		fold.rotation = Vector3(0.5, 0.9 * i, 0.3)
	BarMesh.merge(still)
	Blocks.light_from_probes(_coins)
