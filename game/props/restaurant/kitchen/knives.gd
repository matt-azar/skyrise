extends Prop
## The knives on the wall. Any of them can be taken down and looked at.

const KNIVES: Array[Array] = [["cleaver", "The cleaver cuts through bones."], ["chef's knife", "The chef's knife belongs to Odile."], ["slicer", "The slicer is long enough for a whole salmon."], ["boning knife", "The boning knife has a thin blade that bends."], ["bread knife", "The bread knife has teeth."], ["paring knife", "The paring knife is for peeling and trimming."]]


func _ready() -> void:
	for i: int in KNIVES.size():
		_add(i, Vector3(-0.45 + i * 0.18, 0.062, 0.05))
	Blocks.light_from_probes(self)


func _add(i: int, at: Vector3) -> void:
	var knife := pivot(at)
	var long: float = [0.24, 0.26, 0.32, 0.18, 0.28, 0.11][i]
	var wide: float = [0.1, 0.05, 0.028, 0.02, 0.036, 0.022][i]
	part(Shapes.prism(_blade(i, long, wide), 0.0024, Blocks.material(RestKitchen.STEEL)), Vector3.ZERO, knife)
	var x := -wide / 2 + 0.014 if i > 0 else -0.02
	var grip: float = 0.115 if i != 5 else 0.085
	# A bolster, a handle that swells under the hand, a cap, and the rivets through it.
	part(RestKitchen.turned([0, 0, 0.011, 0, 0.0135, 0.008, 0.011, 0.018, 0, 0.018], RestKitchen.STEEL, 10), Vector3(x, -0.006, 0), knife)
	part(RestKitchen.turned([0, 0, 0.0115, 0, 0.0105, grip * 0.22, 0.0125, grip * 0.55, 0.0145, grip * 0.82, 0.013, grip * 0.96, 0.008, grip, 0, grip], "#241812 r0.5", 10), Vector3(x, 0.01, 0), knife)
	for k: int in (3 if i != 5 else 2):
		part(RestKitchen.orb(Vector3(0.008, 0.008, 0.004), RestKitchen.BRASS, 8), Vector3(x, 0.01 + grip * (0.22 + 0.28 * k), 0.0125), knife)
	var use := handle("Try the " + String(KNIVES[i][0]), Vector3(0.14, 0.42, 0.08), at + Vector3(0, -0.06, 0.01), func(_player: Player) -> void: pass)
	use.used.connect(func(_player: Player) -> void:
		if knife.position != at:
			return
		sound("restaurant_kitchen_sharp", at, -8.0, [0.75, 0.95, 1.0, 1.15, 0.9, 1.3][i])
		Captions.say(self, KNIVES[i][1])
		var look := create_tween().set_trans(Tween.TRANS_SINE)
		look.tween_property(knife, "position", at + Vector3(0, 0.05, 0.16), 0.3)
		look.parallel().tween_property(knife, "rotation", Vector3(0.2, 0.9, 0.5), 0.35)
		look.tween_property(knife, "rotation", Vector3(0.2, -0.6, 0.5), 0.8)
		look.tween_property(knife, "position", at, 0.3)
		look.parallel().tween_property(knife, "rotation", Vector3.ZERO, 0.3)
		look.tween_callback(func() -> void: sound("hotel_clink", at, -18.0, 0.9)))


## Each knife's own outline: its spine on the left, its edge and point as such a knife has them.
func _blade(i: int, long: float, wide: float) -> PackedVector2Array:
	var l := -wide / 2.0
	var r := wide / 2.0
	var out := PackedVector2Array([Vector2(l, 0), Vector2(r, 0)])
	match i:
		0:
			out.append_array([Vector2(r + 0.006, -0.02), Vector2(r + 0.006, -long + 0.012), Vector2(r - 0.008, -long), Vector2(l + 0.02, -long + 0.004), Vector2(l, -long + 0.03)])
		4:
			out.append(Vector2(r, -0.03))
			for k: int in 14:
				var y := -0.03 - (long - 0.06) * k / 13.0
				out.append(Vector2(r + (0.004 if k % 2 else 0.0), y))
			out.append_array([Vector2(r - 0.008, -long), Vector2(l + 0.006, -long), Vector2(l, -long + 0.02)])
		_:
			for k: int in range(1, 7):
				var t := k / 7.0
				out.append(Vector2(r - (r - l - 0.002) * pow(t, 3.0 if i != 3 else 1.6), -long * t))
			out.append_array([Vector2(l + 0.001, -long), Vector2(l, -long * 0.8)])
	return out
