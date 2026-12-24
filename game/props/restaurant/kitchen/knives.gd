extends Prop
## The knives on the wall. Any of them can be taken down and tried on a thumbnail.

const KNIVES: Array[Array] = [["cleaver", "The cleaver. It was made for arguments with bones."], ["chef's knife", "Odile's own. The handle has worn to the shape of her hand. Not yours."], ["slicer", "Long enough for a whole salmon. It hums."], ["boning knife", "Thin as a promise. Mind your thumb."], ["bread knife", "Teeth. It has never been sharpened, only forgiven."], ["paring knife", "The smallest. It does most of the work."]]


func _ready() -> void:
	for i: int in KNIVES.size():
		_add(i, Vector3(-0.45 + i * 0.18, 0.062, 0.05))
	Blocks.light_from_probes(self)


func _add(i: int, at: Vector3) -> void:
	var knife := pivot(at)
	var long: float = [0.24, 0.26, 0.32, 0.18, 0.28, 0.11][i]
	var wide: float = [0.1, 0.05, 0.028, 0.02, 0.036, 0.022][i]
	var blade := PackedVector2Array([Vector2(-wide / 2, 0), Vector2(wide / 2, 0), Vector2(wide / 2, -long * (1.0 if i == 0 else 0.55)), Vector2(-wide / 2 + (0.0 if i == 0 else 0.004), -long), Vector2(-wide / 2, -long)])
	part(Shapes.prism(blade, 0.002, Blocks.material(RestKitchen.STEEL)), Vector3.ZERO, knife)
	part(RestKitchen.block(Vector3(0.026, 0.115 if i != 5 else 0.085, 0.018), "#241812 r0.5", 0.008), Vector3(-wide / 2 + 0.013 if i > 0 else 0.0, 0.058 if i != 5 else 0.043, 0), knife)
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
